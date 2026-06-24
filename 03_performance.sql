/* =============================================================================
   RideMetrics — 03_performance.sql
   The performance-tuning showcase: proves the indexes from 01c_create_indexes.sql
   actually matter, using real execution stats, not just a claim in a README.

   HOW TO USE THIS FILE:
   Run each section's "BEFORE" block, note the stats, then the "AFTER" block,
   then compare. Turn on "Include Actual Execution Plan" (Ctrl+M) in SSMS
   before running if you want the visual plan alongside the numbers.
   ============================================================================= */

USE RideMetrics;
GO

--SCENARIO: "Get this driver's full trip history, most recent first."

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- STEP 1: BEFORE — drop the index temporarily to measure the unindexed cost

DROP INDEX IF EXISTS IX_trips_driver_requested ON dbo.trips;
GO

SELECT trip_id, requested_at, fare_amount, status
FROM dbo.trips
WHERE driver_id = 1187
ORDER BY requested_at DESC;
GO
-- Note the "logical reads" in the Messages tab — without the index, SQL Server
-- has to scan the entire trips table (750K rows) to find this driver's trips.

-- STEP 2: AFTER — recreate the index, run the identical query

CREATE NONCLUSTERED INDEX IX_trips_driver_requested
    ON dbo.trips(driver_id, requested_at);
GO

SELECT trip_id, requested_at, fare_amount, status
FROM dbo.trips
WHERE driver_id = 1187
ORDER BY requested_at DESC;
GO
-- Compare logical reads now vs. the BEFORE run. With the index, SQL Server
-- does an index seek straight to this driver's rows instead of scanning all 750K.

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

--SCENARIO 2: "How many cancelled trips happened in city 3 last month?"

SET STATISTICS IO ON;
GO

DROP INDEX IF EXISTS IX_trips_status ON dbo.trips;
GO

SELECT COUNT(*)
FROM dbo.trips
WHERE status = 'cancelled' AND city_id = 3;
GO

CREATE NONCLUSTERED INDEX IX_trips_status ON dbo.trips(status);
GO

SELECT COUNT(*)
FROM dbo.trips
WHERE status = 'cancelled' AND city_id = 3;
GO

SET STATISTICS IO OFF;
GO

--SCENARIO 3: Composite index column order matters


SET STATISTICS IO ON;
GO

SELECT trip_id, fare_amount, requested_at
FROM dbo.trips
WHERE city_id = 7
  AND requested_at >= '2025-09-01'
  AND requested_at < '2025-10-01'
ORDER BY requested_at;
GO

SET STATISTICS IO OFF;
GO
