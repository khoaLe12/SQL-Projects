CREATE OR ALTER FUNCTION [dbo].[afCalculateStatisticsFactor]
(
    @pReads              INT,
    @pWrite              INT,
    @pMemory_usage_pages INT,
    @pCpu                INT
)
RETURNS INT
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @f1 INT = 3,
            @f2 INT = 3,
            @f3 INT = 2;

    DECLARE @reads  DECIMAL(19, 0) = ISNULL(@pReads, 0),
            @writes DECIMAL(19, 0) = ISNULL(@pWrite, 0),
            @pages  DECIMAL(19, 0) = ISNULL(@pMemory_usage_pages, 0),
            @cpu    DECIMAL(19, 0) = ISNULL(@pCpu, 0);

    RETURN ROUND(
          (@reads + @writes) * 8 / 1024 * @f1
        + @pages * 8 / 1024 * @f2
        + @cpu / 1000 * @f3,
        0
    );
END;
GO

IF OBJECT_ID('dbo.sysStatistics', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[sysStatistics] (
		id Int NOT NULL Identity(1,1) PRIMARY KEY,
		[procedure_name] Nvarchar(128) NOT NULL DEFAULT '', 
		params Nvarchar(500) NOT NULL DEFAULT '',
		cpu_time_ms Int NOT NULL DEFAULT 0,					-- cpu time in ms
		memory_usage_pages Int NOT NULL DEFAULT 0,			-- number of 8-KB pages used 
		total_scheduled_time_ms Int NOT NULL DEFAULT 0,		-- total scheduled time in ms
		total_elapsed_time_ms Int NOT NULL DEFAULT 0,		-- total time in ms
		reads Int NOT NULL DEFAULT 0,						-- number of physical read pages (disk I/O)
		writes Int NOT NULL DEFAULT 0,						-- number of physical write pages (disk I/O)
		logical_reads Int NOT NULL DEFAULT 0,				-- number of logical read pages (read from memory)
		wait_descriptions Nvarchar(MAX) NOT NULL DEFAULT '',-- descriptions of all wait types encountered
		time_stamp Smalldatetime NOT NULL DEFAULT '',
		factor AS [dbo].[afCalculateStatisticsFactor](reads, writes, memory_usage_pages, cpu_time_ms)
	)

	CREATE NONCLUSTERED INDEX Idx_sysStatistics_ProcedureName_TimeStamp_Factor 
		ON [dbo].[sysStatistics]([procedure_name], time_stamp, factor)

	CREATE NONCLUSTERED INDEX Idx_sysStatistics_TimeStamp_Factor 
		ON [dbo].[sysStatistics](time_stamp, factor)
END
GO

