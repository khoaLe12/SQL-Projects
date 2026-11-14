CREATE OR ALTER PROCEDURE [dbo].[asStatisticsIns]
	@pProcedureName Nvarchar(128),
	@pParams Nvarchar(500),
	@pCpuTime Int,
	@pMemoryUsage Int,
	@pTotalScheduledTime Int,
	@pTotalElapsedTime Int,
	@pReads Int,
	@pWrite Int,
	@pLogicalReads Int,
	@pWaitDescriptions Nvarchar(MAX),
	@pRet Int OUTPUT
AS
	INSERT INTO [dbo].[sysStatistics] (
		[procedure_name],
		params,
		cpu_time_ms,
		memory_usage_pages,
		total_scheduled_time_ms,
		total_elapsed_time_ms,
		reads,
		writes,
		logical_reads,
		wait_descriptions,
		time_stamp
	)
	VALUES (
		@pProcedureName,
		@pParams,
		@pCpuTime,
		@pMemoryUsage,
		@pTotalScheduledTime,
		@pTotalElapsedTime,
		@pReads,
		@pWrite,
		@pLogicalReads,
		@pWaitDescriptions,
		GETDATE()
	)

	SET @pRet = @@ERROR