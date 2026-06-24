# 🚖 RideMetrics — Ride-Share Operations & Revenue Analytics

**Dataset:** Synthetic Ride-Share Data (self-generated, 750K+ trips) | Multi-City US Operations
**Tool:** Microsoft SQL Server
**Skills:** DDL, Constraints & Foreign Keys, Recursive CTEs, Window Functions, PIVOT, Query Performance Tuning

---

## 📌 Project Overview

Simulated a ride-share platform's backend (drivers, riders, trips, cities) and answered real operational questions using advanced T-SQL — recursive CTEs for referral hierarchies, window functions for ranking and rolling trends, PIVOT for stakeholder reporting, and index tuning backed by actual execution statistics, not just claims.

---

## 🗂️ Database Schema

4 tables with primary & foreign key relationships, including a self-referencing hierarchy:

```
cities ← drivers (self-referencing referred_by_driver_id) ← trips → riders
```

- **cities** — city_id, city_name, state, population_tier
- **drivers** — driver_id, name, city_id, signup_date, referred_by_driver_id, rating
- **riders** — rider_id, name, city_id, signup_date, rating
- **trips** — trip_id, rider_id, driver_id, city_id, requested_at/accepted_at/started_at/completed_at/cancelled_at, fare_amount, distance_miles, surge_multiplier, status

**Scale:** 10 cities, 4,000 drivers, 25,000 riders, **750,000 trips**.

---

## ✅ Tasks Completed

| Task | Topic |
|------|-------|
| 1 | Database & Table Creation (with constraints) |
| 2 | Bulk Data Load (BULK INSERT) |
| 3 | Index Design & Creation |
| 4 | Recursive CTE — Driver Referral Hierarchy |
| 5 | Window Functions — RANK, Rolling Averages, LAG/LEAD |
| 6 | PIVOT — City × Month Revenue Reporting |
| 7 | Business Insight Queries — Churn, Surge, Wait Time |
| 8 | Query Performance Tuning (before/after execution stats) |

---

## 💡 Key Capabilities Demonstrated

| # | Technique | Where It's Used |
|---|-----------|------------------|
| 1 | Recursive CTE | Driver referral chains — a tree, not a sequential process, so this is the correct idiomatic tool |
| 2 | Window Functions (RANK/DENSE_RANK) | Ranking drivers by revenue within their own city |
| 3 | Rolling Window Frame | Trailing 7-day platform revenue trend |
| 4 | LAG / LEAD | Measuring driver idle time between consecutive trips |
| 5 | PIVOT | Turning monthly city revenue into a stakeholder-ready matrix |
| 6 | STATISTICS IO before/after | Proving indexes reduce logical reads — with real numbers, including one honest case where indexing barely helps |

---

## 📁 Files

> **Note:** Raw CSVs (`data/`) aren't included in this repo — `trips.csv` alone is ~88MB. Run `generate_data.py` locally to produce all 4 CSVs (seeded, so output is identical every run).

| File | Description |
|------|-------------|
| `generate_data.py` | Generates all 4 CSVs from scratch (seeded — same output every run) |
| `sql/01_setup.sql` | Database + table creation with PKs, FKs, CHECK constraint |
| `sql/01b_load_data.sql` | BULK INSERT load of all 4 CSVs |
| `sql/01c_create_indexes.sql` | Indexes created after data load (deliberate — see below) |
| `sql/02_business_queries.sql` | 10 business questions answered in T-SQL |
| `sql/03_performance.sql` | Before/after index performance comparison with STATISTICS IO |

---

## 🛠️ How to Run

1. Run `generate_data.py` (requires Python + pandas) to produce the 4 CSVs into a local `data/` folder
2. Open **SQL Server Management Studio (SSMS)**
3. Run `sql/01_setup.sql` — creates the `RideMetrics` database and tables
4. Run `sql/01b_load_data.sql` — update the file paths at the top to point to your local `data/` folder, then run to load the CSVs
5. Run `sql/01c_create_indexes.sql` — adds indexes now that data exists
6. Run `sql/02_business_queries.sql` and `sql/03_performance.sql` to explore

---

## 🧠 Design Notes

- **Indexes are created after the data load, not before** — maintaining indexes during a 750K-row bulk insert is slower; load first, index after is the standard pattern for large loads.
- **`driver_id` is nullable on `trips`** — ~3% of requests never get a driver assigned. Keeping those rows (instead of dropping them) preserves real signal about unmet demand.
- **Referral hierarchy uses a recursive CTE, not a loop** — referrals form a tree, and recursive CTEs are SQL Server's idiomatic tool for that shape of data.

---

## 👤 Author
**Rehan Ali** — Data Analyst
[GitHub](https://github.com/rehanalicreates)
