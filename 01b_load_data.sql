USE RideMetrics;
GO

-- 1. CITIES

BULK INSERT dbo.cities
FROM 'D:\Document\AinGenX DATA ANALYST\SQL\assignments\ridemetrics-sql-analytics\cities.csv'
WITH (
 FIRSTROW = 2,            
 FIELDTERMINATOR = ',',
 ROWTERMINATOR = '0x0a',  
 CODEPAGE = '65001',      
 TABLOCK);
GO

-- 2. DRIVERS

BULK INSERT dbo.drivers
FROM 'D:\Document\AinGenX DATA ANALYST\SQL\assignments\ridemetrics-sql-analytics\drivers.csv'
WITH (
 FIRSTROW = 2,
 FIELDTERMINATOR = ',',
 ROWTERMINATOR = '0x0a',
 CODEPAGE = '65001',
 TABLOCK);
GO

-- 3. RIDERS

BULK INSERT dbo.riders
FROM 'D:\Document\AinGenX DATA ANALYST\SQL\assignments\ridemetrics-sql-analytics\riders.csv'
WITH (
 FIRSTROW = 2,
 FIELDTERMINATOR = ',',
 ROWTERMINATOR = '0x0a',
 CODEPAGE = '65001',
 TABLOCK);
GO

-- 4. TRIPS 

BULK INSERT dbo.trips
FROM 'D:\Document\AinGenX DATA ANALYST\SQL\assignments\ridemetrics-sql-analytics\trips.csv'
WITH (
 FIRSTROW = 2,
 FIELDTERMINATOR = ',',
 ROWTERMINATOR = '0x0a',
 CODEPAGE = '65001',
 TABLOCK);
GO

-- VERIFY ROW COUNTS

SELECT 'cities'  AS table_name, COUNT(*) AS row_count FROM dbo.cities
UNION ALL
SELECT 'drivers', COUNT(*) FROM dbo.drivers
UNION ALL
SELECT 'riders',  COUNT(*) FROM dbo.riders
UNION ALL
SELECT 'trips',   COUNT(*) FROM dbo.trips;
GO
