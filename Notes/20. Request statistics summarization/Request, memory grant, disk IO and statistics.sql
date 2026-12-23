

-- 1. sys.dm_exec_requests provides information about currently executing requests.
--	Counters such as cpu_time, total_elapsed_time, reads, writes, and logical_reads
--	describe the current request, which can execute multiple statements.
--	CPU and elapsed times are reported in milliseconds.

-- 2. sys.dm_exec_sql_text(r.sql_handle) retrieves the batch or module text.
--	statement_start_offset and statement_end_offset identify the current statement.
--	Offsets are measured in bytes, so divide them by 2 when extracting Unicode text.

-- 3. sys.dm_exec_cached_plans identifies plans currently present in the plan cache.
--	Match plan_handle to determine whether the request's plan has a cache entry.
--	A cached plan can exist before its first execution finishes.

-- 4. sys.dm_exec_query_plan returns the compiled batch or module plan.
--	sys.dm_exec_text_query_plan uses plan_handle and statement offsets
--	to retrieve the current statement's plan.
--	Retrieve plan XML on demand when collecting frequent samples.

-- 5. sys.dm_exec_query_memory_grant exposes requests waiting for or holding
--	an execution-memory grant, commonly used for sorting and hash operations.
--	Grant memory is only one component of a request's overall memory consumption.
--	Memory columns ending in _kb are reported in kilobytes.

-- 6. Memory-grant states:
--	No matching grant row			-> NO_GRANT_REQUEST.
--	Matching row, grant_time NULL	-> WAITING.
--	Matching row, grant_time set	-> GRANTED.
--	A request can retain its grant while suspended on a lock or another resource.
--	The row disappears when the grant is released.

-- 7. Important memory-grant counters:
--	required_memory_kb	-> Minimum execution memory required.
--	requested_memory_kb	-> Amount requested.
--	granted_memory_kb	-> Amount granted.
--	used_memory_kb		-> Amount currently used.
--	max_used_memory_kb	-> Peak amount used so far.
--	ideal_memory_kb		-> Estimated amount needed to fit the work in memory.
--	wait-time_ms		-> Time waiting for the grant.

-- 8. Join memory grants to request using BOTH session_id and request_id.
--	A session can have multiple active requests.
--	Requests waiting for execution memory commonly show RESOURCE_SEMAPHORE waits.

-- 9. sys.dm_exec_query_stats provides accumulated statement-level statistics.
--	for completed executions associated with cached plans.
--	Match plan_handle and sql_handle to retrieve all statements for that plan.
--	Add statement offsets only when filtering to a particular statement.
--	These statistics aggregate executions across sessions.
--	CPU and elapsed times are reported in microseconds.
--	Plan removal also removes the associated statistics.

-- 10. Return multiple statement-statistics rows using FOR JSON PATH.
--	An empty result is [].
--	WITHOUT_ARRAY_WRAPPER is appropriate only when a single object is expected.
--	Use JSON_QUERY when embedding the statistics array inside outer JSON.

-- 11. Additional historical memory and spill counters are available in
--	sys.dm_exec_query_stats, depending on the SQL Server version:
--	last_grant_kb, last_used_grant_kb, last_ideal_grant_kb,
--	total_spills, last_spills, min_spills, and max_spills.
--	Spill counters measure pages spilled to tempdb.

-- 12. tempdb.sys.dm_db_task_space_usage provides request/task allocation counters.
--	Aggregate by session_id and request_id to include parallel tasks.
--	User objects include temporary tables and table variables.
--	Internal objects include sort runs, hash work files, and spool worktables.
--	Net allocated KB = (allocated pages - deallocated pages) * 8.
--	These counters measure space allocation, rather than disk I/O volumne.

-- 13. Request I/O counters require care with parallel row-mode execution.
--	sys.dm_exec_requests exposes the coordinator, whose reads, writes,
--	and logical_reads counters are not updated for parallel worker activity.
--	sys.dm_os_waiting_tasks provides additional task-level wait information.
--	sys.dm_io_virtual_file_stats provides file-level I/O and stall counters.






SELECT	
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
	r.parallel_worker_count,
	r.open_transaction_count,
	r.granted_query_memory * 8 AS request_granted_query_memory_kb,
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
	) AS [statement_text],

	-- QUERY PLAN
	CAST(IIF(decp.plan_handle IS NULL, 0, 1) AS Bit) AS is_plan_cached,
	deqp.query_plan,
	CAST(detqp.query_plan AS XML) AS [statement_plan],

	-- MEMORY GRANT INFORMATION
	CASE 
		WHEN demg.session_id IS NULL THEN N'NO_GRANT_REQUEST'
		WHEN demg.grant_time IS NULL THEN N'WAITING'
		ELSE N'GRANTED'
	END AS memory_grant_status,
	demg.request_time,
	demg.grant_time,
	demg.required_memory_kb,	-- Minimum memory required to start execution
	demg.requested_memory_kb,	-- Amount requested
	demg.granted_memory_kb,		-- Amount granted
	demg.used_memory_kb,		-- Amount currently used
	demg.max_used_memory_kb,	-- Peak amount used so far
	demg.ideal_memory_kb,		-- Estimated amount needed to fit the work entirely in memory
	demg.wait_time_ms,			-- 	Time waiting for a grant

	-- TEMPDB USAGE
	tempdb_usage.user_alloc_pages * 8 AS tempdb_user_allocated_kb,
	(tempdb_usage.user_alloc_pages - tempdb_usage.user_dealloc_pages) * 8 AS tempdb_user_net_kb,
	tempdb_usage.internal_alloc_pages * 8 AS tempdb_internal_allocated_kb,
	(tempdb_usage.internal_alloc_pages - tempdb_usage.internal_dealloc_pages) * 8 AS tempdb_internal_net_kb,

	-- STATEMENT-LEVEL STATS
	CAST(
		CASE
			WHEN query_stats.[value] = JSON_QUERY('[]') THEN 0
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
OUTER APPLY sys.dm_exec_query_plan(r.plan_handle) AS deqp
OUTER APPLY sys.dm_exec_text_query_plan(r.plan_handle, r.statement_start_offset, r.statement_end_offset) AS detqp
LEFT JOIN sys.dm_exec_cached_plans decp ON decp.plan_handle = r.plan_handle
LEFT JOIN sys.dm_exec_query_memory_grants demg ON demg.session_id = s.session_id AND demg.request_id = r.request_id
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
			deqs.statement_start_offset,
			deqs.statement_end_offset,
			deqs.creation_time,
			deqs.last_execution_time,
			deqs.execution_count,
			deqs.plan_generation_num,
			deqs.total_worker_time,
			deqs.last_worker_time,
			deqs.total_elapsed_time,
			deqs.last_elapsed_time,
			deqs.total_physical_reads,
			deqs.last_physical_reads,
			deqs.max_physical_reads,
			deqs.min_physical_reads,
			deqs.total_logical_reads,
			deqs.last_logical_reads,
			deqs.max_logical_reads,
			deqs.min_logical_reads,
			deqs.total_logical_writes,
			deqs.last_logical_writes,
			deqs.max_logical_writes,
			deqs.min_logical_writes,
			deqs.total_rows,
			deqs.last_rows,
			deqs.min_rows,
			deqs.max_rows,
			deqs.last_grant_kb,
			deqs.last_used_grant_kb,
			deqs.last_ideal_grant_kb,
			deqs.max_grant_kb,
			deqs.max_used_grant_kb,
			deqs.total_spills,		-- report pages spilled to tempdb
			deqs.last_spills,
			deqs.min_spills,
			deqs.max_spills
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
LEFT JOIN (
	SELECT 
		session_id,
		request_id,
		SUM(user_objects_alloc_page_count) AS user_alloc_pages,
		SUM(user_objects_dealloc_page_count) AS user_dealloc_pages,
		SUM(internal_objects_alloc_page_count) AS internal_alloc_pages,
		SUM(internal_objects_dealloc_page_count) AS internal_dealloc_pages
	FROM tempdb.sys.dm_db_task_space_usage
	GROUP BY session_id, request_id
) AS tempdb_usage ON tempdb_usage.session_id = r.session_id AND tempdb_usage.request_id = r.request_id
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
	--AND s.session_id = @@SPID
GO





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
