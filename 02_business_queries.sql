--RideMetrics — 02_business_queries.sql

USE RideMetrics;
GO

--1. RECURSIVE CTE — Driver Referral Chain
--Business question: "Show the full referral downline starting from each
--seed driver (drivers who joined with no referrer), with how many levels
--deep each referred driver sits."

WITH referral_chain AS ( -- Anchor: seed drivers
SELECT
 driver_id,
 name,
 referred_by_driver_id,
 CAST(name AS VARCHAR(4000)) AS chain_path,
 0 AS referral_depth
FROM dbo.drivers
WHERE referred_by_driver_id IS NULL
UNION ALL

-- Recursive member: drivers referred by someone already in the chain
SELECT
 d.driver_id,
 d.name,
 d.referred_by_driver_id,
 CAST(rc.chain_path + ' -> ' + d.name AS VARCHAR(4000)),
 rc.referral_depth + 1
FROM dbo.drivers d
INNER JOIN referral_chain rc ON d.referred_by_driver_id = rc.driver_id )
SELECT
 driver_id,
 name,
 referral_depth,
 chain_path
FROM referral_chain
WHERE referral_depth > 0          -- exclude the seed drivers themselves from results
ORDER BY referral_depth DESC, driver_id
OFFSET 0 ROWS FETCH NEXT 25 ROWS ONLY;
GO

-- Companion query: which seed drivers generated the biggest referral networks?
WITH referral_chain AS (
SELECT driver_id, name, referred_by_driver_id, driver_id AS root_driver_id
FROM dbo.drivers
WHERE referred_by_driver_id IS NULL
UNION ALL

SELECT d.driver_id, d.name, d.referred_by_driver_id, rc.root_driver_id
FROM dbo.drivers d
INNER JOIN referral_chain rc ON d.referred_by_driver_id = rc.driver_id )

SELECT
 root_driver_id,
 (SELECT name FROM dbo.drivers WHERE driver_id = root_driver_id) AS seed_driver_name,
 COUNT(*) - 1 AS total_downline_size   -- minus 1 to exclude the seed itself
FROM referral_chain
GROUP BY root_driver_id
HAVING COUNT(*) - 1 > 0
ORDER BY total_downline_size DESC
OFFSET 0 ROWS FETCH NEXT 10 ROWS ONLY;
GO

--2. WINDOW FUNCTIONS — Driver Revenue Ranking (RANK / DENSE_RANK)
--Business question: "Rank drivers by total completed-trip revenue within
--their own city, so we can identify each city's top performers."

SELECT
 c.city_name,
 d.driver_id,
 d.name,
 SUM(t.fare_amount) AS total_revenue,
 COUNT(*) AS completed_trips,
 RANK()       OVER (PARTITION BY d.city_id ORDER BY SUM(t.fare_amount) DESC) AS city_rank,
 DENSE_RANK() OVER (PARTITION BY d.city_id ORDER BY SUM(t.fare_amount) DESC) AS city_dense_rank
FROM dbo.trips t
JOIN dbo.drivers d ON t.driver_id = d.driver_id
JOIN dbo.cities c  ON d.city_id = c.city_id
WHERE t.status = 'completed'
GROUP BY c.city_name, d.city_id, d.driver_id, d.name
HAVING SUM(t.fare_amount) > 0
ORDER BY c.city_name, city_rank
OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY;
GO

--3. WINDOW FUNCTIONS — Rolling 7-Day Revenue (running window frame)
--Business question: "What's the trailing 7-day revenue trend across the
--whole platform, day by day?"

WITH daily_revenue AS (
SELECT
 CAST(completed_at AS DATE) AS trip_date,
 SUM(fare_amount) AS daily_total
FROM dbo.trips
WHERE status = 'completed'
GROUP BY CAST(completed_at AS DATE) )

SELECT
 trip_date,
 daily_total,
 AVG(daily_total) OVER (
 ORDER BY trip_date
 ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
 ) AS rolling_7day_avg_revenue,
 SUM(daily_total) OVER (
 ORDER BY trip_date
 ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
 ) AS rolling_7day_total_revenue
FROM daily_revenue
ORDER BY trip_date;
GO

--4. WINDOW FUNCTIONS — LAG/LEAD — Time Between Consecutive Trips Per Driver
--Business question: "How long does each driver typically wait between
--dropping off one rider and picking up the next?" (driver idle time)

WITH driver_trip_sequence AS (
SELECT
 driver_id,
 trip_id,
 completed_at,
 requested_at,
 LEAD(requested_at) OVER (PARTITION BY driver_id ORDER BY completed_at) AS next_trip_requested_at
FROM dbo.trips
WHERE status = 'completed' )

SELECT
 driver_id,
 AVG(DATEDIFF(MINUTE, completed_at, next_trip_requested_at)) AS avg_idle_minutes_between_trips,
 COUNT(*) AS trip_gaps_measured
FROM driver_trip_sequence
WHERE next_trip_requested_at IS NOT NULL
AND DATEDIFF(MINUTE, completed_at, next_trip_requested_at) BETWEEN 0 AND 480
GROUP BY driver_id
HAVING COUNT(*) >= 20            
ORDER BY avg_idle_minutes_between_trips ASC
OFFSET 0 ROWS FETCH NEXT 25 ROWS ONLY;
GO

--5. PIVOT — Revenue by City x Month
--Business question: "Show monthly revenue per city in a matrix, the way
--a stakeholder would want it in a report."

SELECT
 city_name,
 [1] AS Jan, [2] AS Feb, [3] AS Mar, [4] AS Apr, [5] AS May, [6] AS Jun,
 [7] AS Jul, [8] AS Aug, [9] AS Sep, [10] AS Oct, [11] AS Nov, [12] AS Dec
FROM (
SELECT
 c.city_name,
 MONTH(t.completed_at) AS trip_month,
 t.fare_amount
FROM dbo.trips t
JOIN dbo.cities c ON t.city_id = c.city_id
WHERE t.status = 'completed'
AND YEAR(t.completed_at) = 2025
) AS src
PIVOT (
 SUM(fare_amount)
 FOR trip_month IN ([1],[2],[3],[4],[5],[6],[7],[8],[9],[10],[11],[12])
) AS pvt
ORDER BY city_name;
GO

--6. Cancellation & No-Driver-Available Rate by City and Hour-of-Day
--Business question: "Where and when is rider demand failing to get served?"
--This is the kind of query that directly informs driver-incentive decisions.

SELECT
 c.city_name,
 DATEPART(HOUR, t.requested_at) AS request_hour,
 COUNT(*) AS total_requests,
 SUM(CASE WHEN t.status = 'completed' THEN 1 ELSE 0 END) AS completed,
 SUM(CASE WHEN t.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
 SUM(CASE WHEN t.status = 'no_driver_available' THEN 1 ELSE 0 END) AS no_driver,
 CAST(SUM(CASE WHEN t.status = 'no_driver_available' THEN 1 ELSE 0 END) AS DECIMAL(10,2))
 / COUNT(*) * 100 AS no_driver_pct
FROM dbo.trips t
JOIN dbo.cities c ON t.city_id = c.city_id
GROUP BY c.city_name, DATEPART(HOUR, t.requested_at)
ORDER BY no_driver_pct DESC
OFFSET 0 ROWS FETCH NEXT 20 ROWS ONLY;
GO

--7. Rider Churn — Riders With No Trips in the Last 60 Days (of data range)
--Business question: "Which previously active riders have gone quiet?"
--Uses a CTE + correlated logic rather than a window function, on purpose,
--to show judgment about when each tool is the right one.

WITH last_trip_per_rider AS (
SELECT
 rider_id,
 MAX(requested_at) AS last_trip_date,
 COUNT(*) AS lifetime_trips
FROM dbo.trips
GROUP BY rider_id ),

data_max_date AS (
SELECT MAX(requested_at) AS max_date FROM dbo.trips )
SELECT
 l.rider_id,
 r.name,
 l.lifetime_trips,
 l.last_trip_date,
 DATEDIFF(DAY, l.last_trip_date, d.max_date) AS days_since_last_trip
FROM last_trip_per_rider l
JOIN dbo.riders r ON l.rider_id = r.rider_id
CROSS JOIN data_max_date d
WHERE l.lifetime_trips >= 3                                    
AND DATEDIFF(DAY, l.last_trip_date, d.max_date) > 60          
ORDER BY l.lifetime_trips DESC, days_since_last_trip DESC
OFFSET 0 ROWS FETCH NEXT 25 ROWS ONLY;
GO

--8. Surge Pricing Revenue Contribution
--Business question: "How much of total revenue comes from surge pricing,
--and which cities lean on surge the most?"

SELECT
 c.city_name,
 SUM(CASE WHEN t.surge_multiplier > 1.0 THEN t.fare_amount ELSE 0 END) AS surge_revenue,
 SUM(t.fare_amount) AS total_revenue,
 CAST(SUM(CASE WHEN t.surge_multiplier > 1.0 THEN t.fare_amount ELSE 0 END) AS DECIMAL(12,2))
 / SUM(t.fare_amount) * 100 AS surge_revenue_pct
FROM dbo.trips t
JOIN dbo.cities c ON t.city_id = c.city_id
WHERE t.status = 'completed'
GROUP BY c.city_name
ORDER BY surge_revenue_pct DESC;
GO

--9. Top Drivers by Rating-Weighted Revenue (combining two business signals)
--Business question: "Who are the drivers generating strong revenue AND
--keeping riders happy?" — pure revenue ranking can reward drivers who
--just grind volume regardless of service quality.

SELECT
 d.driver_id,
 d.name,
 c.city_name,
 d.rating,
 SUM(t.fare_amount) AS total_revenue,
 SUM(t.fare_amount) * d.rating AS rating_weighted_revenue
FROM dbo.trips t
JOIN dbo.drivers d ON t.driver_id = d.driver_id
JOIN dbo.cities c ON d.city_id = c.city_id
WHERE t.status = 'completed'
GROUP BY d.driver_id, d.name, c.city_name, d.rating
ORDER BY rating_weighted_revenue DESC
OFFSET 0 ROWS FETCH NEXT 20 ROWS ONLY;
GO

--10. Average Wait Time (request -> driver accepted) by City
--Business question: "Where is rider wait time worst?" — direct input into
--where to focus driver-supply growth.

SELECT
 c.city_name,
 AVG(DATEDIFF(SECOND, t.requested_at, t.accepted_at)) AS avg_wait_seconds,
 COUNT(*) AS sample_size
FROM dbo.trips t
JOIN dbo.cities c ON t.city_id = c.city_id
WHERE t.accepted_at IS NOT NULL
GROUP BY c.city_name
ORDER BY avg_wait_seconds DESC;
GO
