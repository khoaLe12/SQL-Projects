
-- 1. A request can excute one statement or a batch containing multiple statements.
--	One request does not automatically mean one transaction.

-- 2. sql_handle identifies the SQL text of a batch or module. Use sys.dm_exec_sql_text(sql_handle) to retrieve that text.
--	Statement offsets identify an individual statement within it.

-- 3. plan_handle identifies a compiled batch or module plan.
--	It can contain plan information for multiple statements.
--	Use sys.dm_exec_query_plan(plan_handle) for the batch plan, or sys.dm_exec_text_query_plan with statement offsets for a particular statement.

-- 4. One sql_handle can correspond to multiple plan_handle values. Different cached-affecting settings can produce different compiled plans for the same text.

-- 4. A cachable plan can be cached after compilation, before execution finishes. 
--	Successful execution is not required.
--	Runtime errors, cancellation, ot timeouts can leave the compiled plan cached.

-- 5. sys.dm_exec_cached_plan shows current cache entries.
--	Match its plan_handle to check whether a particular plan is currently cached.
--	With "optimized for ad hoc workloads", an eligible first execution can leave only a compiled plan stub.

-- 6. sys.dm_exec_query_stats provides cummulative statement-level statistics associated with cached plans.
--	These include execution count, CPU time, elaspsed time, and reads.
--	Statistics update as executions complete.
--	CPU and elapsed times are reported in microseconds.

-- 7. sys.dm_exec_procedure_stats returns one row per cached stored-procedure plan.
--	The same procedure can have multiple rows if it has multiple cached plans.
--	Records procedure-level totals.
--	Use sys.dm_exec_query_stats for statistics of individual statements inside the procedure.
--	Updates statistics after a procedure execution completes. Use sys.dm_exec_requests to monitor an execution in progress.
--	Aggregates executions across all sessions using that cached plan.	

-- 8. Plan eviction removes its associated sys.dm_exec_procedure_stats and sys.dm_exec_query_stats rows.
--	A newly compiled plan starts accumulating fresh statistics.
--	Query Store can retain historical plans and runtime statistics independently of the plan cache when enabled and configured to capture them.








-- QUERY CURRENT EXECUTING REQUEST, RETRIEVE ITS SQL TEXT AND QUERY PLAN, AND COLLECT STATISTICS OF THE QUERY
-- EXECUTE THIS BATCH TO LIST ACCUMULATIVE STATISTICS OF ALL STATEMENTSz
SELECT
	-- REQUEST INFORMATIONS
	r.session_id,
	r.request_id,
	r.status,
	r.start_time,
	r.sql_handle,
	r.statement_start_offset,
	r.statement_end_offset,
	r.plan_handle,
	r.cpu_time,
	r.total_elapsed_time,
	r.reads,
	r.writes,
	r.logical_reads,
	r.statement_sql_handle,

	-- QUERY TEXT
	dest.text AS sql_text,
	(
		SELECT SUBSTRING(
			dest.text,
			(r.statement_start_offset / 2) + 1,
			(
				CASE r.statement_end_offset
					WHEN -1 THEN DATALENGTH(dest.text)
					ELSE r.statement_end_offset
				END - r.statement_start_offset
			) / 2 + 1
		)
	) AS [statement_text_v1],
	text_store.query_sql_text AS [statement_text_v2],

	-- QUERY PLAN
	CAST(IIF(decp.plan_handle IS NULL, 0, 1) AS Bit) AS is_plan_cached,
	deqp.query_plan,
	CAST(detqp.query_plan AS XML) AS [statement_plan],

	-- STATEMENT-LEVEL STATS
	CAST(
		CASE
			WHEN query_stats.[value] = JSON_QUERY('[]') OR query_stats.[value] IS NULL THEN 0
			ELSE 1
		END
	AS Bit) AS has_plan_statement_stats,
	query_stats.[value] AS query_stats,

	-- BLOCKING SESSION INFORMATION	
	bs.session_id AS blocking_session,
	bs.status AS blocking_session_status,
	bs.last_request_start_time AS blocking_session_last_request_start,
	bs.last_request_end_time AS blocking_session_last_request_end,
	br.request_id AS blocking_request,
	br.status AS blocking_request_status,
	JSON_QUERY(REPLACE(
		REPLACE(
			REPLACE(blocking_text.sql_text, NCHAR(13), N' '),
			NCHAR(10), N' '
		),
		NCHAR(9), N' '
	)) AS blocking_request_sql_text
FROM sys.dm_exec_requests r
LEFT JOIN sys.dm_exec_sessions s On r.session_id = s.session_id
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) AS dest
LEFT JOIN sys.query_store_query_text text_store ON text_store.statement_sql_handle = r.statement_sql_handle
OUTER APPLY sys.dm_exec_query_plan(r.plan_handle) AS deqp
OUTER APPLY sys.dm_exec_text_query_plan(r.plan_handle, r.statement_start_offset, r.statement_end_offset) AS detqp
LEFT JOIN sys.dm_exec_cached_plans decp ON decp.plan_handle = r.plan_handle
OUTER APPLY (
	SELECT (
		SELECT
			REPLACE(
				REPLACE(
					REPLACE(statement_text.[value], NCHAR(13), N' '),
					NCHAR(10), N' '
				),
				NCHAR(9), N' '
			)AS statement_text,
			deqs.statement_start_offset AS statement_start_offset,
			deqs.statement_end_offset AS statement_end_offset,
			deqs.creation_time AS statement_creation_time,
			deqs.last_execution_time AS statement_last_execution_time,
			deqs.execution_count AS statement_execution_count,
			deqs.total_worker_time / 1000.0 AS statement_total_cpu_time_ms,
			deqs.last_worker_time AS statement_last_worker_time_ms,
			deqs.total_physical_reads AS statement_total_physical_reads,
			deqs.last_physical_reads AS statement_last_physical_reads,
			deqs.total_logical_reads AS statement_total_logical_reads,
			deqs.last_logical_reads AS statement_last_logical_reads,
			deqs.total_logical_writes AS statement_total_logical_writes,
			deqs.last_logical_writes AS statement_last_logical_writes,
			deqs.total_elapsed_time AS statement_total_elapsed_time,
			deqs.last_elapsed_time AS statement_last_elapsed_time,
			deqs.total_dop AS statement_total_dop,
			deqs.last_dop AS statement_last_dop
		FROM sys.dm_exec_query_stats deqs
		OUTER APPLY (
			SELECT 
				SUBSTRING(
					dest.text,
					(deqs.statement_start_offset / 2) + 1,
					(
						CASE deqs.statement_end_offset
							WHEN -1 THEN DATALENGTH(dest.text)
							ELSE deqs.statement_end_offset
						END - deqs.statement_start_offset
					) / 2 + 1
				) AS [value]
			FROM sys.dm_exec_sql_text(deqs.sql_handle) AS dest
		) AS [statement_text]
		WHERE deqs.plan_handle = r.plan_handle AND deqs.sql_handle = r.sql_handle 
		FOR JSON PATH
	) AS [value]
) AS query_stats
LEFT JOIN sys.dm_exec_sessions bs ON bs.session_id = r.blocking_session_id
LEFT JOIN sys.dm_exec_requests br ON br.session_id = r.blocking_session_id
OUTER APPLY sys.dm_exec_sql_text(br.sql_handle) AS dest_br
OUTER APPLY (
	SELECT SUBSTRING(
		dest_br.text,
		(br.statement_start_offset / 2) + 1,
		(
			CASE br.statement_end_offset
				WHEN -1 THEN DATALENGTH(dest_br.text)
				ELSE br.statement_end_offset
			END - br.statement_start_offset
		) / 2 + 1
	) AS sql_text
) AS blocking_text
WHERE s.is_user_process = 1
	--AND r.session_id = @@SPID
GO













-- QUERY A CACHED STORED PROCEDURE STATS, RETRIEVE ITS SQL TEXT AND QUERY PLAN, AND COLLECT ITS STATEMENT-LEVEL STATISTICS
SELECT 
	-- PROCEDURE-LEVEL STATS
	deps.database_id,
	OBJECT_NAME(deps.object_id) AS object_name,
	deps.type,
	deps.sql_handle,
	deps.plan_handle,
	deps.cached_time,
	deps.last_execution_time,
	deps.execution_count,
	deps.total_worker_time / 1000.0 AS total_cpu_time_ms,
	deps.last_worker_time / 1000.0 AS last_worker_time_ms,
	deps.total_physical_reads AS total_physical_reads,
	deps.last_physical_reads AS last_physical_reads,
	deps.total_logical_reads AS total_logical_reads,
	deps.last_logical_reads AS last_logical_reads,
	deps.total_logical_writes AS total_logical_writes,
	deps.last_logical_writes AS last_logical_writes,
	deps.total_elapsed_time AS total_elapsed_time,
	deps.last_elapsed_time AS last_elapsed_time,

	-- STATEMENT-LEVEL STATS
	CAST(
		CASE
			WHEN query_stats.[value] = JSON_QUERY('[]') THEN 0
			ELSE 1
		END
	AS Bit) AS has_matching_statement_stats,
	JSON_QUERY(query_stats.[value]) AS query_stats
FROM sys.dm_exec_procedure_stats deps
OUTER APPLY (
	SELECT (
		SELECT
			REPLACE(
				REPLACE(
					REPLACE(statement_text.[value], NCHAR(13), N' '),
					NCHAR(10), N' '
				),
				NCHAR(9), N' '
			)AS statement_text,
			deqs.statement_start_offset AS statement_start_offset,
			deqs.statement_end_offset AS statement_end_offset,
			deqs.creation_time AS statement_creation_time,
			deqs.last_execution_time AS statement_last_execution_time,
			deqs.execution_count AS statement_execution_count,
			deqs.total_worker_time AS statement_total_cpu_time_ms,
			deqs.last_worker_time / 1000.0 AS statement_last_worker_time_ms,
			deqs.total_physical_reads AS statement_total_physical_reads,
			deqs.last_physical_reads AS statement_last_physical_reads,
			deqs.total_logical_reads AS statement_total_logical_reads,
			deqs.last_logical_reads AS statement_last_logical_reads,
			deqs.total_logical_writes AS statement_total_logical_writes,
			deqs.last_logical_writes AS statement_last_logical_writes,
			deqs.total_elapsed_time AS statement_total_elapsed_time,
			deqs.last_elapsed_time AS statement_last_elapsed_time,
			deqs.total_dop AS statement_total_dop,
			deqs.last_dop AS statement_last_dop
		FROM sys.dm_exec_query_stats deqs
		OUTER APPLY (
			SELECT 
				SUBSTRING(
					dest.text,
					(deqs.statement_start_offset / 2) + 1,
					(
						CASE deqs.statement_end_offset
							WHEN -1 THEN DATALENGTH(dest.text)
							ELSE deqs.statement_end_offset
						END - deqs.statement_start_offset
					) / 2 + 1
				) AS [value]
			FROM sys.dm_exec_sql_text(deqs.sql_handle) AS dest
		) AS [statement_text]
		WHERE deqs.plan_handle = deps.plan_handle AND deqs.sql_handle = deps.sql_handle 
		FOR JSON PATH
	) AS [value]
) AS query_stats
WHERE database_id = DB_ID() AND object_id = OBJECT_ID('[dbo].[testProc]', 'P')
GO
