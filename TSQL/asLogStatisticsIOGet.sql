CREATE OR ALTER PROCEDURE [dbo].[asLogStatisticsIOGet]
	@pProcedureName Nvarchar(128) = NULL,
	@pThreshold Int = 15, -- number of data pages reads/writes
	@pStartDate Smalldatetime = NULL,
	@pEndDate Smalldatetime = NULL
AS
	IF @pProcedureName IS NULL SET @pProcedureName = ''
	IF @pThreshold IS NULL SET @pThreshold = 0
	IF @pStartDate IS NULL SET @pStartDate = GETDATE()
	IF @pEndDate IS NULL SET @pEndDate = GETDATE()

	SET @pStartDate = DATEADD(DAY, 0, DATEDIFF(DAY, 0, @pStartDate))
	SET @pEndDate = DATEADD(MINUTE, -1, DATEADD(DAY, 1, DATEDIFF(DAY, 0, GETDATE())))

	IF OBJECT_ID('tempdb..#tempdb') IS NOT NULL
		DROP TABLE #tempdb

	CREATE TABLE #tempdb (wait_type Nvarchar(20))

	INSERT INTO #tempdb (wait_type)
	VALUES ('PAGEIOLATCH[_]%'),			-- wait for disk I/O to complete
			('WRITELOG%'),				-- a transaction log flush to complete
			('IO_COMPLETION%'),			-- 
			('ASYNC_IO_COMPLETION%'),	-- asynchronous non-data I/O to finish (bulk import, log shipping operations)
			('WRITE_COMPLETION%'),		-- a write operation in progress.
			('BACKUPIO'),				-- a backup task waiting for data or a buffer
			('IO_RETRY'),
			('IO_QUEUE_LIMIT')

	SELECT
		s.id,
		s.[procedure_name],
		s.params,
		s.total_scheduled_time_ms,
		s.total_elapsed_time_ms,
		s.reads,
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
		AND (@pThreshold = 0 OR (s.reads + s.writes) > @pThreshold)
	ORDER BY (s.reads + s.writes) DESC
