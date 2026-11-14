CREATE OR ALTER PROCEDURE [dbo].[asLogStatisticsMemoryGet]
	@pProcedureName Nvarchar(128) = NULL,
	@pMemoryThreshold Int = 5, -- number of pages granted of query execution (used to performce operations such as calculating, sorting, ...)
	@pPagesThreshold Int = 15, -- number of cached data pages read or number of times that pages are being marked as dirty (usually occurs at row level)
	@pStartDate Smalldatetime = NULL,
	@pEndDate Smalldatetime = NULL
AS
	IF @pProcedureName IS NULL SET @pProcedureName = ''
	IF @pMemoryThreshold IS NULL SET @pMemoryThreshold = 0
	IF @pPagesThreshold IS NULL SET @pPagesThreshold = 0
	IF @pStartDate IS NULL SET @pStartDate = GETDATE()
	IF @pEndDate IS NULL SET @pEndDate = GETDATE()

	SET @pStartDate = DATEADD(DAY, 0, DATEDIFF(DAY, 0, @pStartDate))
	SET @pEndDate = DATEADD(MINUTE, -1, DATEADD(DAY, 1, DATEDIFF(DAY, 0, GETDATE())))

	IF OBJECT_ID('tempdb..#tempdb') IS NOT NULL
		DROP TABLE #tempdb

	CREATE TABLE #tempdb (wait_type Nvarchar(35))
	
	INSERT INTO #tempdb (wait_type)
	VALUES ('PAGELATCH[_]%'),						-- wait for latch caused by page contention
			('RESOURCE_SEMAPHORE%'),				-- a query execution memory grant (sorts, hash joins, ... use this workspace)
			('RESOURCE_SEMAPHORE_QUERY_COMPILE%'),	-- memory to compile a query plan
			('CMEMTHREAD%')							-- access to a shared internal memory object (indicate contention between threads)

	SELECT
		s.id,
		s.[procedure_name],
		s.params,
		s.total_scheduled_time_ms,
		s.total_elapsed_time_ms,
		s.memory_usage_pages,
		s.logical_reads,
		s.writes,
		s.time_stamp,
		CASE s.wait_descriptions
			WHEN '' THEN '[]'
			ELSE waits.[value]
		END AS waits
	FROM [dbo].[sysStatistics] s
	OUTER APPLY (
		SELECT (
			SELECT s5.[type], s5.[task_count], s5.waiting_time
			FROM string_split(s.wait_descriptions, ',') s1
			CROSS APPLY (
				SELECT piv.[type] AS [type], piv.[task_count], piv.[waiting_time]
				FROM (
					SELECT s3.*
						FROM (
						SELECT [value], [key] + 1 AS [key]
						FROM OPENJSON('["' + REPLACE(s1.[value], ':', '","') + '"]') -- alternative approach of string_split if it does not support enable_ordinal argument 
					) s2
					CROSS APPLY (	
						SELECT 
							s2.[value], 
							CASE s2.[key]
								WHEN 1 THEN 'type'
								WHEN 2 THEN 'task_count'
								WHEN 3 THEN 'waiting_time'
							END AS [name]
					) s3
				) s4
				PIVOT(
					MAX(s4.[value])
					FOR s4.[name] IN ([type], [task_count], [waiting_time])
				) AS piv
			) AS s5
			WHERE s1.[value] <> '' AND EXISTS(SELECT 1 FROM #tempdb WHERE s1.[value] LIKE wait_type)
			FOR JSON PATH 
		) AS [value]
	) AS waits
	WHERE (@pProcedureName = '' OR s.[procedure_name] = @pProcedureName)
		AND (s.time_stamp BETWEEN @pStartDate AND @pEndDate)
		AND (@pPagesThreshold = 0 OR (s.logical_reads + s.writes) > @pPagesThreshold)
		AND (@pMemoryThreshold = 0 OR s.memory_usage_pages > @pMemoryThreshold)
	ORDER BY s.memory_usage_pages DESC, (s.logical_reads + s.writes) DESC
