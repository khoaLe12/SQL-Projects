CREATE OR ALTER PROCEDURE [dbo].[asLogStatisticsCPUGet]
	@pProcedureName Nvarchar(128) = NULL,
	@pThreshold Int = 5000, -- 5000 ms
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

	CREATE TABLE #tempdb (wait_type Nvarchar(25))

	INSERT INTO #tempdb (wait_type)
	VALUES ('SOS_SCHEDULER_YIELD%'),	-- a worker yielded and is waiting to run again
			('CXPACKET%'),				-- workers in a parallel query are coordinating or waiting for rows
			('CXCONSUMER%'),			-- workers in a parallel query are coordinating or waiting for rows
			('THREADPOOL%')				-- a task is waiting for an available worker

	SELECT
		s.id,
		s.[procedure_name],
		s.params,
		s.cpu_time_ms,
		s.total_scheduled_time_ms,
		s.total_elapsed_time_ms,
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
		AND (@pThreshold = 0 OR s.cpu_time_ms > @pThreshold)
	ORDER BY s.cpu_time_ms DESC
