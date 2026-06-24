"""
RideMetrics synthetic data generator.
Produces cities.csv, drivers.csv, riders.csv, trips.csv for the SQL portfolio project.
Seeded for reproducibility.
"""

import csv
import random
from datetime import datetime, timedelta

random.seed(42)

# ---------------------------------------------------------------------------
# CONFIG
# ---------------------------------------------------------------------------
N_CITIES = 10
N_DRIVERS = 4000
N_RIDERS = 25000
N_TRIPS = 750_000

START_DATE = datetime(2025, 1, 1)
END_DATE = datetime(2026, 6, 1)
TOTAL_DAYS = (END_DATE - START_DATE).days

OUT_DIR = "data"

FIRST_NAMES = ["James","Mary","Robert","Patricia","John","Jennifer","Michael","Linda",
    "David","Elizabeth","William","Barbara","Richard","Susan","Joseph","Jessica",
    "Thomas","Sarah","Charles","Karen","Ahmed","Fatima","Hassan","Ayesha","Ali",
    "Sara","Omar","Layla","Yusuf","Zara","Noah","Emma","Liam","Olivia","Mason",
    "Sophia","Lucas","Isabella","Ethan","Mia"]
LAST_NAMES = ["Smith","Johnson","Williams","Brown","Jones","Garcia","Miller","Davis",
    "Rodriguez","Martinez","Khan","Malik","Hussain","Chaudhry","Sheikh","Anderson",
    "Taylor","Thomas","Moore","Jackson","Martin","Lee","Perez","Thompson","White"]

CITY_DEFS = [
    ("Austin",        "TX", "high"),
    ("Denver",         "CO", "high"),
    ("Portland",       "OR", "mid"),
    ("Nashville",      "TN", "high"),
    ("Columbus",       "OH", "mid"),
    ("Raleigh",        "NC", "mid"),
    ("Sacramento",     "CA", "mid"),
    ("Tucson",         "AZ", "low"),
    ("Boise",          "ID", "low"),
    ("Madison",        "WI", "low"),
]

STATUS_WEIGHTS = [("completed", 0.84), ("cancelled", 0.13), ("no_driver_available", 0.03)]


def rand_name():
    return f"{random.choice(FIRST_NAMES)} {random.choice(LAST_NAMES)}"


def rand_datetime_in_range(start, days_span):
    """Random timestamp biased toward business hours / evening peaks."""
    day_offset = random.randint(0, days_span - 1)
    # Bias hour distribution: peaks at 8-9am and 5-7pm
    hour_weights = [1,1,1,1,1,2,4,7,9,6,5,5,6,5,5,6,7,9,10,8,6,4,2,1]
    hour = random.choices(range(24), weights=hour_weights, k=1)[0]
    minute = random.randint(0, 59)
    second = random.randint(0, 59)
    return start + timedelta(days=day_offset, hours=hour, minutes=minute, seconds=second)


def weighted_status():
    r = random.random()
    cum = 0
    for status, w in STATUS_WEIGHTS:
        cum += w
        if r <= cum:
            return status
    return STATUS_WEIGHTS[-1][0]


# ---------------------------------------------------------------------------
# CITIES
# ---------------------------------------------------------------------------
cities = []
for i, (name, state, tier) in enumerate(CITY_DEFS, start=1):
    cities.append({"city_id": i, "city_name": name, "state": state, "population_tier": tier})

with open(f"{OUT_DIR}/cities.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=["city_id", "city_name", "state", "population_tier"])
    writer.writeheader()
    writer.writerows(cities)

print(f"cities.csv written: {len(cities)} rows")

# ---------------------------------------------------------------------------
# DRIVERS  (self-referencing referred_by_driver_id for recursive CTE story)
# ---------------------------------------------------------------------------
drivers = []
driver_ids_pool = []

for driver_id in range(1, N_DRIVERS + 1):
    city_id = random.randint(1, N_CITIES)
    signup_date = START_DATE + timedelta(days=random.randint(0, TOTAL_DAYS - 30))

    # First ~500 drivers are "seed" drivers with no referrer.
    # After that, ~55% chance of being referred by an earlier driver (creates real chains).
    referred_by = None
    if driver_id > 500 and random.random() < 0.55:
        referred_by = random.choice(driver_ids_pool)

    rating = round(random.uniform(3.5, 5.0), 2)

    drivers.append({
        "driver_id": driver_id,
        "name": rand_name(),
        "city_id": city_id,
        "signup_date": signup_date.strftime("%Y-%m-%d"),
        "referred_by_driver_id": referred_by if referred_by else "",
        "rating": rating,
    })
    driver_ids_pool.append(driver_id)

with open(f"{OUT_DIR}/drivers.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=["driver_id","name","city_id","signup_date","referred_by_driver_id","rating"])
    writer.writeheader()
    writer.writerows(drivers)

print(f"drivers.csv written: {len(drivers)} rows")

# ---------------------------------------------------------------------------
# RIDERS
# ---------------------------------------------------------------------------
riders = []
for rider_id in range(1, N_RIDERS + 1):
    city_id = random.randint(1, N_CITIES)
    signup_date = START_DATE + timedelta(days=random.randint(0, TOTAL_DAYS - 1))
    rating = round(random.uniform(3.0, 5.0), 2)
    riders.append({
        "rider_id": rider_id,
        "name": rand_name(),
        "city_id": city_id,
        "signup_date": signup_date.strftime("%Y-%m-%d"),
        "rating": rating,
    })

with open(f"{OUT_DIR}/riders.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=["rider_id","name","city_id","signup_date","rating"])
    writer.writeheader()
    writer.writerows(riders)

print(f"riders.csv written: {len(riders)} rows")

# ---------------------------------------------------------------------------
# TRIPS  (the heavy table — 750K rows, drives the whole performance story)
# ---------------------------------------------------------------------------
# Pre-bucket drivers/riders by city for realistic same-city matching
drivers_by_city = {c: [] for c in range(1, N_CITIES + 1)}
for d in drivers:
    drivers_by_city[d["city_id"]].append(d["driver_id"])

riders_by_city = {c: [] for c in range(1, N_CITIES + 1)}
for r in riders:
    riders_by_city[r["city_id"]].append(r["rider_id"])

city_base_fare = {1: 6.5, 2: 7.0, 3: 6.0, 4: 6.5, 5: 5.0, 6: 5.5, 7: 6.0, 8: 4.5, 9: 4.5, 10: 4.5}

with open(f"{OUT_DIR}/trips.csv", "w", newline="") as f:
    fieldnames = ["trip_id","rider_id","driver_id","city_id","requested_at","accepted_at",
                  "started_at","completed_at","cancelled_at","fare_amount","distance_miles",
                  "surge_multiplier","status"]
    writer = csv.DictWriter(f, fieldnames=fieldnames)
    writer.writeheader()

    buffer = []
    for trip_id in range(1, N_TRIPS + 1):
        city_id = random.randint(1, N_CITIES)
        rider_id = random.choice(riders_by_city[city_id])

        requested_at = rand_datetime_in_range(START_DATE, TOTAL_DAYS)
        hour = requested_at.hour
        is_peak = hour in (7, 8, 9, 17, 18, 19)
        surge = round(random.choice([1.0,1.0,1.0,1.0,1.2,1.5,1.8,2.0]) if is_peak
                       else random.choice([1.0,1.0,1.0,1.0,1.0,1.2]), 2)

        status = weighted_status()
        distance = round(random.uniform(0.8, 18.0), 2)
        base_fare = city_base_fare[city_id]
        fare = round((base_fare + distance * random.uniform(1.4, 2.2)) * surge, 2)

        driver_id = ""
        accepted_at = ""
        started_at = ""
        completed_at = ""
        cancelled_at = ""

        if status == "no_driver_available":
            # No driver ever assigned
            pass
        else:
            driver_id = random.choice(drivers_by_city[city_id])
            accept_lag = random.randint(15, 240)  # seconds
            accepted_at = requested_at + timedelta(seconds=accept_lag)

            if status == "cancelled":
                cancel_lag = random.randint(10, 600)
                cancelled_at = accepted_at + timedelta(seconds=cancel_lag)
                fare = 0.0
            else:  # completed
                pickup_lag = random.randint(60, 900)
                started_at = accepted_at + timedelta(seconds=pickup_lag)
                trip_minutes = max(3, distance * random.uniform(2.2, 3.8))
                completed_at = started_at + timedelta(minutes=trip_minutes)

        buffer.append({
            "trip_id": trip_id,
            "rider_id": rider_id,
            "driver_id": driver_id,
            "city_id": city_id,
            "requested_at": requested_at.strftime("%Y-%m-%d %H:%M:%S"),
            "accepted_at": accepted_at.strftime("%Y-%m-%d %H:%M:%S") if accepted_at else "",
            "started_at": started_at.strftime("%Y-%m-%d %H:%M:%S") if started_at else "",
            "completed_at": completed_at.strftime("%Y-%m-%d %H:%M:%S") if completed_at else "",
            "cancelled_at": cancelled_at.strftime("%Y-%m-%d %H:%M:%S") if cancelled_at else "",
            "fare_amount": fare if status == "completed" else 0.0,
            "distance_miles": distance,
            "surge_multiplier": surge,
            "status": status,
        })

        if len(buffer) >= 50_000:
            writer.writerows(buffer)
            buffer = []
            print(f"  ...{trip_id:,} trips generated")

    if buffer:
        writer.writerows(buffer)

print(f"trips.csv written: {N_TRIPS:,} rows")
print("DONE")
