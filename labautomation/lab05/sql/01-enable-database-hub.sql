-- Lab 05, Azure SQL Database: turn on Database Hub performance monitoring for this database.
-- global-event-deploy.ps1 runs it in the user database (not master) as the Entra admin on every run.
-- Also requires the Microsoft.Sql resource provider to be registered in the subscription.
IF EXISTS (
    SELECT 1 FROM sys.extended_properties
    WHERE class = 0 AND name = N'MS_EnablePerformanceMonitoringPreview'
)
    EXEC sys.sp_updateextendedproperty
        @name = N'MS_EnablePerformanceMonitoringPreview', @value = N'true';
ELSE
    EXEC sys.sp_addextendedproperty
        @name = N'MS_EnablePerformanceMonitoringPreview', @value = N'true';
GO

SELECT name, value FROM sys.extended_properties
WHERE class = 0 AND name = N'MS_EnablePerformanceMonitoringPreview';

SELECT actual_state_desc AS query_store_state, query_capture_mode_desc
FROM sys.database_query_store_options;
