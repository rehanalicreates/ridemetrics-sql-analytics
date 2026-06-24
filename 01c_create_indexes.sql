
USE RideMetrics;
GO

CREATE NONCLUSTERED INDEX IX_trips_driver_requested
ON dbo.trips(driver_id, requested_at);
GO

CREATE NONCLUSTERED INDEX IX_trips_city_requested
ON dbo.trips(city_id, requested_at);
GO

CREATE NONCLUSTERED INDEX IX_trips_status
ON dbo.trips(status);
GO

CREATE NONCLUSTERED INDEX IX_drivers_referred_by
ON dbo.drivers(referred_by_driver_id);
GO

-- Confirm they exist
SELECT
i.name AS index_name,
t.name AS table_name
FROM sys.indexes i
JOIN sys.tables t ON i.object_id = t.object_id
WHERE i.name IS NOT NULL
AND t.name IN ('trips', 'drivers')
ORDER BY t.name, i.name;
GO
