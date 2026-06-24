--RideMetrics — Ride-Share Operations & Revenue Analytics Engine
--01_setup.sql


IF DB_ID('RideMetrics') IS NULL
BEGIN
CREATE DATABASE RideMetrics;
END
GO

USE RideMetrics;
GO

-- Drop tables if re-running (children first, respecting FK order)
IF OBJECT_ID('dbo.trips', 'U')   IS NOT NULL DROP TABLE dbo.trips;
IF OBJECT_ID('dbo.drivers', 'U') IS NOT NULL DROP TABLE dbo.drivers;
IF OBJECT_ID('dbo.riders', 'U')  IS NOT NULL DROP TABLE dbo.riders;
IF OBJECT_ID('dbo.cities', 'U')  IS NOT NULL DROP TABLE dbo.cities;
GO

--CITIES

CREATE TABLE dbo.cities (
 city_id          INT             NOT NULL PRIMARY KEY,
 city_name        VARCHAR(50)     NOT NULL,
 state            VARCHAR(10)     NOT NULL,
 population_tier  VARCHAR(10)     NOT NULL);
GO

--DRIVERS

CREATE TABLE dbo.drivers (
 driver_id              INT            NOT NULL PRIMARY KEY,
 name                    VARCHAR(100)   NOT NULL,
 city_id                 INT            NOT NULL,
 signup_date              DATE           NOT NULL,
 referred_by_driver_id   INT            NULL,
 rating                   DECIMAL(3,2)   NOT NULL,
CONSTRAINT FK_drivers_city
FOREIGN KEY (city_id) REFERENCES dbo.cities(city_id),
CONSTRAINT FK_drivers_referrer
FOREIGN KEY (referred_by_driver_id) REFERENCES dbo.drivers(driver_id) );
GO

--RIDERS

CREATE TABLE dbo.riders (
 rider_id      INT            NOT NULL PRIMARY KEY,
 name           VARCHAR(100)   NOT NULL,
 city_id        INT            NOT NULL,
 signup_date     DATE           NOT NULL,
 rating          DECIMAL(3,2)   NOT NULL,
CONSTRAINT FK_riders_city
FOREIGN KEY (city_id) REFERENCES dbo.cities(city_id) );
GO

--TRIPS 

CREATE TABLE dbo.trips (
 trip_id             INT             NOT NULL PRIMARY KEY,
 rider_id            INT             NOT NULL,
 driver_id           INT             NULL,
 city_id             INT             NOT NULL,
 requested_at        DATETIME2       NOT NULL,
 accepted_at         DATETIME2       NULL,
 started_at          DATETIME2       NULL,
 completed_at        DATETIME2       NULL,
 cancelled_at        DATETIME2       NULL,
 fare_amount         DECIMAL(8,2)    NOT NULL,
 distance_miles      DECIMAL(6,2)    NOT NULL,
 surge_multiplier    DECIMAL(3,2)    NOT NULL,
 status              VARCHAR(20)     NOT NULL,  
CONSTRAINT FK_trips_rider
FOREIGN KEY (rider_id) REFERENCES dbo.riders(rider_id),
CONSTRAINT FK_trips_driver
FOREIGN KEY (driver_id) REFERENCES dbo.drivers(driver_id),
CONSTRAINT FK_trips_city
FOREIGN KEY (city_id) REFERENCES dbo.cities(city_id),
CONSTRAINT CHK_trips_status
CHECK (status IN ('completed','cancelled','no_driver_available')) );
GO
