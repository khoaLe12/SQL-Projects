
-- 1. sys.dm_exec_sessions provides information about authenticated sessions.
--	A session can exist without an active request (e.g., a sleeping session).
--	A session can have multiple active requests when MARS is enabled.
--	Use is_user_process = 1 to exclude internal system sessions.

-- 2. sys.dm_exec_requests provides information about currently executing requests.
--	Counters such as cpu_time, total_elapsed_time, reads, writes, and logical_reads
--	 describe the current request, which can execute multiple statements.
--	CPU and elapsed times are reported in milliseconds.
--	Use LEFT JOIN to retain sessions without active requests.

-- 3. Important request states:
--	running		→	Currently executing on a processor.
--	runnable	→	Waiting for a scheduler to provide CPU time.
--	suspended	→	Waiting for a resource or event.
--	pending		→	Waiting for a worker.
--	rollback	→	Rolling back a transaction.
--	A suspended request does not necessarily indicate lock contention.

-- 4. sys.dm_exec_sql_text(r.sql_handle) retrieves the batch or module text.
--	statement_start_offset and statement_end_offset identify the current statement.
--	Offsets are measured in bytes, so divide them by 2 when extracting Unicode text.
--	statement_end_offset = -1 indicate the end of the batch.

-- 5. sys.dm_exec_cached_plans identifies plans currently present in the plan cache.
--	Match plan_handle to determine whether the request's plan has a cache entry.
--	A cached plan can exist before its first execution finishes.

-- 6. sys.dm_exec_query_plan returns the compiled batch or module plan.
--	sys.dm_exec_text_query_plan uses plan_handle and statement offsets
--	 to retrieve the current statement's plan.
--	The statement plan is returned as NVARCHAR(MAX).
--	Converting deeply nested plans to XML can fail because of XML nesting limits.
--	Retrieve execution plans on demand when collecting frequent samples.

-- 7. sys.dm_exec_session_wait_stats provides accumulated session-level wait statistics.
--	Wait statistics include waits from previous requests within the same session
--	 since the statistics were initialized or last reset.
--	They do not present only currently executing request.
--	Calculate differences between consecutive samples to measure interval activity.

-- 8. Important session wait counters:
--	wait_type				→	Type of resource or event being waited for.
--	waiting_tasks_count		→	Number of waits recorded.
--	wait_time_ms			→	Total accumulated wait time, including signal wait time.
--	max_wait_time_ms		→	Maximum duration of an individual recorded wait.
--	signal_wait_time_ms		→	Time spent waiting for CPU after being signaled.
--	Resource wait time = wait_time_ms - signal_wait_time_ms.
--	Accumulated wait time can exceed elapsed time when multiple tasks wait concurrently.

-- 9. sys.dm_os_waiting_tasks provides information about tasks currently waiting.
--	A parallel request can have multiple tasks waiting for different resources.
--	Each task can have its own wait type, wait duration, and blocking session.
--	A waiting-task row disappears when the corresponding wait ends.

-- 10. Important waiting-task columns:
--	session_id				→	Session experiencing the wait.
--	exec_context_id			→	Execution context within the request.
--	wait_type				→	Reason the task is waiting.
--	wait_duration_ms		→	Duration of the current wait in milliseconds.
--	resource_address		→	Internal address of the waiting resource.
--	resource_description	→	Description of the resource being waited for.
--	blocking_session_id		→	Session preventing the task from proceeding, if known.
--	blocking_task_address	→	Internal address of the blocking task, if available.

-- 11. Join sys.dm_os_waiting_tasks to sys.dm_os_tasks using
--	waiting_task_address = task_address to identify the associated request.
--	Match BOTH session_id and request_id to retrieve request-specific waiting tasks.
--	Filtering by session_id alone retrieves waiting tasks from all requests
--	currently executing within that session.

-- 12. Common wait types:
--	LCK_M_S					→	Waiting to acquire a shared lock.
--	LCK_M_U					→	Waiting to acquire an update lock.
--	LCK_M_X					→	Waiting to acquire an exclusive lock.
--	LCK_M_SCH_M				→	Waiting to acquire a schema modification lock.
--	PAGEIOLATCH_SH			→	Waiting for a page I/O operation.
--	PAGELATCH_EX			→	Waiting for exclusive access to an in-memory page.
--	WRITELOG				→	Waiting for a transaction log flush.
--	RESOURCE_SEMAPHORE		→	Waiting for an execution-memory grant.
--	ASYNC_NETWORK_IO		→	Waiting for the client to consume query results.
--	CXPACKET				→	Synchronization between parallel execution workers.
--	Inrerpret waits together with their duration, workload, adn resource information.

-- 13. sys.dm_tran_locks provides information about active lock requests.
--	It includes granted locks, waiting locks, and locks undergoing conversion.
--	A session can simultaneously hold locks and wait for additional locks.
--	A session can retain transaction-owned locks after its request has completed.
--	Lock information represents the current state of the lock manager.

-- 14. Important lock columns:
--	request_session_id				→	Session requesting or holding the lock.
--	request_request_id				→	Request associated with the lock.
--	request_mode					→	Requested or granted lock mode.
--	request_status					→	Current status of the lock request.
--	request_owner_type				→	Type of owner associated with the lock.
--	request_owner_id				→	Identifier of the lock owner.
--	resource_type					→	Type of resource being locked.
--	resource_subtype				→	Subclassification of the resource.
--	resource_database_id			→	Database containing the resource.
--	resource_associated_entity_id	→	Identifier associated with the resource.
--	resource_description			→	Additional resource identification information.
--	resource_lock_partition			→	Internal lock manager partition.
--	lock_owner_address				→	Internal address used to correlate lock waits.

-- 15. Important lock request states:
--	GRANT					→	Lock has been granted.
--	WAIT					→	Waiting to acquire a lock.
--	CONVERT					→	Waiting to convert an existing lock to another mode.
--	LOW_PRIORITY_WAIT		→	Waiting to acquire a lock with low priority.
--	LOW_PRIORITY_CONVERT	→	Waiting to convert a lock with low priority.
--	A converting request can retain its previously granted lock while waiting.

-- 16. Common lock resource types:
--	DATABASE				→	Database.
--	FILE					→	Database file.
--	OBJECT					→	Database object, commonly a table.
--	HOBT					→	Heap or B-tree.
--	ALLOCATION_UNIT			→	Collection of allocated storage pages.
--	EXTENT					→	Group of eight consecutive pages.
--	PAGE					→	Individual 8 KB database page.
--	KEY						→	Index key or key-range resource.
--	RID						→	Individual row in a heap.
--	METADATA				→	Database metadata.
--	APPLICATION				→	Application-defined locking resource.
--	XACT					→	Transaction resource associated with optimized locking.

-- 17. The rowstore storage hierarchy can be presented as:
--	Database → Table → Heap/Index → Partition → Allocation Unit → Page → Record.
--	Each heap or rowstore index contains at least one partition.
--	Each rowstore partition has a corresponding heap or B-tree (HoBT).
--	A partition can contain multiple allocation units for different storage types.
--	The locking hierarchy does not require a seperate lock at every storage level.

-- 18. Resolve resource_associated_entity_id according to resource_type:
--	OBJECT					→	sys.objects.object_id.
--	KEY						→	sys.partitions.hobt_id.
--	HOBT					→	sys.partitions.hobt_id.
--	OIB						→	sys.partitions.hobt_id.
--	PAGE					→	sys.partitions.hobt_id, when available.
--	RID						→	sys.partitions.hobt_id, when available.
--	ALLOCATION_UNIT			→	sys.allocation_units.allocation_unit_id.
--	XACT					→	An underlying HoBT ID may be available for waiting requests.
--	A resource_associated_entity_id of 0 can indicate unavailable entity information.

-- 19. sys.partitions provides the relationship between HoBTs, indexes, and objects.
--	hobt_id					→	Identifier of the heap or B-tree.
--	partition_id			→	Identifier of the partition.
--	partition_number		→	Ordinal position of the partition within the heap or index.
--	object_id				→	Identifier of the owning object.
--	index_id				→	Identifier of the heap or index within the object.
--	Join sys.indexes using BOTH object_id and index_id to identify the affected index.
--	A KEY lock can belong to either a clustered index or a nonclustered index.










IF OBJECT_ID('tempdb..#locks') IS NOT NULL 
    DROP TABLE #locks
IF OBJECT_ID('tempdb..#contention') IS NOT NULL 
    DROP TABLE #contention

SELECT *
INTO #locks
FROM sys.dm_tran_locks
WHERE request_type = N'LOCK' AND resource_database_id = DB_ID();

CREATE INDEX IX_locks_session
ON #locks(request_session_id)

CREATE INDEX IX_locks_resource
ON #locks
(
	resource_type,
	resource_subtype,
	resource_associated_entity_id
)

CREATE TABLE #contention (
	lock1 Nvarchar(8), 
	lock2 Nvarchar(8),

	PRIMARY KEY (lock1, lock2)
)

INSERT INTO #contention(lock1, lock2)
VALUES  ('S', 'X'),
        ('S', 'IX'),
        ('S', 'SIX'),
        ('S', 'SCH-M'),
        ('S','RangeX-X'),
        ('U', 'SIX'),
        ('U', 'IX'),
        ('U', 'X'),
        ('U', 'U'),
        ('U', 'SCH-M'),
        ('U','RangeS-U'),
        ('U','RangeX-X'),
        ('X', 'SIX'),
        ('X', 'IX'),
        ('X', 'IS'),
        ('X', 'X'),
        ('X', 'U'),
        ('X', 'S'),
        ('X', 'SCH-M'),
        ('X','RangeS-S'),
        ('X','RangeS-U'),
        ('X','RangeI-N'),
        ('X','RangeX-X'),
        ('IS', 'X'),
        ('IS', 'SCH-M'),
        ('IX', 'SIX'),
        ('IX', 'X'),
        ('IX', 'U'),
        ('IX', 'S'),
        ('IX', 'SCH-M'),
        ('SIX', 'SIX'),
        ('SIX', 'IX'),
        ('SIX', 'X'),
        ('SIX', 'U'),
        ('SIX', 'S'),
        ('SIX', 'SCH-M'),
        ('SCH-S', 'SCH-M'),
        ('SCH-M', 'S'),
        ('SCH-M', 'U'),
        ('SCH-M', 'X'),
        ('SCH-M', 'IS'),
        ('SCH-M', 'IX'),
        ('SCH-M', 'SIX'),
        ('SCH-M', 'SCH-S'),
        ('SCH-M', 'SCH-M'),
		('RangeS-S','RangeI-N'),
        ('RangeS-S','RangeX-X'),
        ('RangeS-S','X'),
        ('RangeS-U','RangeS-U'),
        ('RangeS-U','RangeX-X'),
        ('RangeS-U','U'),
        ('RangeS-U','X'),
        ('RangeI-N','RangeX-X'),
		('RangeI-N','RangeS-S'),
        ('RangeI-N','X'),
        ('RangeX-X','RangeS-S'),
        ('RangeX-X','RangeS-U'),
        ('RangeX-X','RangeI-N'),
        ('RangeX-X','RangeX-X'),
        ('RangeX-X','S'),
        ('RangeX-X','U'),
        ('RangeX-X','X');

SELECT
	-- REQUEST INFORMATIONS
	s.session_id,
	s.status AS session_status,
	r.request_id,
	r.status AS request_status,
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
	) AS [statement_text],

	-- QUERY PLAN
	CAST(IIF(decp.plan_handle IS NULL, 0, 1) AS Bit) AS is_plan_cached,
	deqp.query_plan,
	TRY_CONVERT(XML, detqp.query_plan) AS [statement_plan],

	-- WAITS STATS
	wait_stats.[value] AS session_wait_stats,
	waits.[value] AS current_waiting_waits,

	-- LOCK INFORMATIONS
	locks.[value] AS locks,
	lock_conflicts1.[value] AS lock_conflicts1,
	lock_conflicts2.[value] AS lock_conflicts2,

	-- BLOCKING SESSION INFORMATION	
	bs.session_id AS blocking_session,
	bs.status AS blocking_session_status,
	bs.last_request_start_time AS blocking_session_last_request_start,
	bs.last_request_end_time AS blocking_session_last_request_end,
	bs.open_transaction_count AS blocking_open_transactions,
	bs.host_name AS blocking_host_name,
	bs.program_name AS blocking_program_name,
	bs.login_name AS blocking_login_name,
	blocking_input.event_info AS blocking_last_input,
	br.blocking_session_id AS blocking_session_id,
	br.request_id AS blocking_request_id,
	br.status AS blocking_request_status,
	REPLACE(
		REPLACE(
			REPLACE(blocking_text.sql_text, NCHAR(13), N' '),
			NCHAR(10), N' '
		),
		NCHAR(9), N' '
	) AS blocking_request_sql_text
FROM sys.dm_exec_sessions s
LEFT JOIN sys.dm_exec_requests r On r.session_id = s.session_id
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) AS dest
OUTER APPLY sys.dm_exec_query_plan(r.plan_handle) AS deqp
OUTER APPLY sys.dm_exec_text_query_plan(r.plan_handle, r.statement_start_offset, r.statement_end_offset) AS detqp
LEFT JOIN sys.dm_exec_cached_plans decp ON decp.plan_handle = r.plan_handle
OUTER APPLY (
	SELECT
	(
		SELECT 
			wait_type,
			waiting_tasks_count,
			wait_time_ms,
			max_wait_time_ms,
			signal_wait_time_ms
		FROM sys.dm_exec_session_wait_stats
		WHERE session_id = s.session_id
		FOR JSON PATH, INCLUDE_NULL_VALUES
	) AS [value]
) AS wait_stats
OUTER APPLY (
	SELECT 
	(
		SELECT
			wt.exec_context_id,
			wt.waiting_task_address,
			wt.blocking_exec_context_id,
			wt.blocking_task_address,
			wt.wait_type,
			wt.wait_duration_ms,
			wt.resource_address,
			wt.resource_description,
			wt.blocking_session_id
		FROM sys.dm_os_waiting_tasks wt
		JOIN sys.dm_os_tasks AS ot ON ot.task_address = wt.waiting_task_address
		WHERE ot.session_id = r.session_id AND ot.request_id = r.request_id
		FOR JSON PATH, INCLUDE_NULL_VALUES
	) AS [value]
) AS waits
OUTER APPLY (
	SELECT (
		SELECT 
			tl.request_mode,
			tl.request_status,
			tl.resource_type,
			tl.resource_subtype,
			tl.resource_description,
			tl.resource_database_id,
			tl.resource_associated_entity_id,
			tl.resource_lock_partition,
			o.object_id,
			p.index_id,
			i.name AS index_name,
			i.type_desc AS index_type,
			au.allocation_unit_id,
			ISNULL(DB_NAME(tl.resource_database_id), '') AS [database],
			ISNULL(SCHEMA_NAME(o.schema_id), '') AS [schema],
			ISNULL(OBJECT_NAME(o.object_id), '') AS [entity],
			ISNULL(p.partition_id, 0) AS [partition_id],
			ISNULL(p.partition_number, 0) AS [partition_number],
			ISNULL(p.hobt_id, 0) AS [hobt],
			ISNULL(au.type_desc, '') AS [allocation_unit]
		FROM #locks tl
		LEFT JOIN sys.allocation_units AS au ON tl.resource_type = N'ALLOCATION_UNIT' AND au.allocation_unit_id = tl.resource_associated_entity_id
		LEFT JOIN sys.partitions AS p ON
			(
				tl.resource_type IN (N'KEY', N'HOBT', N'OIB', N'PAGE', N'RID', N'XACT')
				AND tl.resource_associated_entity_id <> 0
				AND p.hobt_id = tl.resource_associated_entity_id
			)
			OR
			(
				tl.resource_type = N'ALLOCATION_UNIT'
				AND
				(
					(au.type IN (1, 3) AND p.hobt_id = au.container_id)
					OR
					(au.type = 2 AND p.partition_id = au.container_id)
				)
			)
		LEFT JOIN sys.objects AS o ON
			o.object_id =
				CASE
					WHEN tl.resource_type = N'OBJECT'
						THEN tl.resource_associated_entity_id
					ELSE p.object_id
				END
		LEFT JOIN sys.indexes i ON i.object_id = p.object_id AND i.index_id = p.index_id
		WHERE tl.request_session_id = s.session_id
		FOR JSON PATH, INCLUDE_NULL_VALUES
	) AS [value]
) AS locks
OUTER APPLY (
	SELECT (
		SELECT 
			tl.request_session_id AS conflicting_session_id,
			tl.request_request_id AS conflicting_request_id,
			tl.request_owner_type,
			tl.request_owner_id,
			tl.request_mode,
			tl.request_status,
			tl.resource_type,
			tl.resource_subtype,
			tl.resource_description,
			ISNULL(DB_NAME(tl.resource_database_id), '') AS [database],
			ISNULL(SCHEMA_NAME(o.schema_id), '') AS [schema],
			ISNULL(OBJECT_NAME(o.object_id), '') AS [entity],
			ISNULL(p.partition_id, 0) AS [partition_id],
			ISNULL(p.partition_number, 0) AS [partition_number],
			ISNULL(p.hobt_id, 0) AS [hobt],
			ISNULL(au.type_desc, '') AS [allocation_unit]
		FROM #locks lock
		INNER JOIN #locks tl ON tl.request_session_id <> s.session_id  
			AND tl.resource_type = lock.resource_type
			AND tl.resource_subtype = lock.resource_subtype
			AND tl.resource_associated_entity_id = lock.resource_associated_entity_id
			AND tl.resource_description = lock.resource_description
			AND tl.resource_lock_partition = lock.resource_lock_partition
			AND EXISTS (SELECT * FROM #contention WHERE lock1 = lock.request_mode AND lock2 = tl.request_mode)
		LEFT JOIN sys.allocation_units AS au ON tl.resource_type = N'ALLOCATION_UNIT' AND au.allocation_unit_id = tl.resource_associated_entity_id
		LEFT JOIN sys.partitions AS p ON
			(
				tl.resource_type IN (N'KEY', N'HOBT', N'OIB', N'PAGE', N'RID', N'XACT')
				AND tl.resource_associated_entity_id <> 0
				AND p.hobt_id = tl.resource_associated_entity_id
			)
			OR
			(
				tl.resource_type = N'ALLOCATION_UNIT'
				AND
				(
					(au.type IN (1, 3) AND p.hobt_id = au.container_id)
					OR
					(au.type = 2 AND p.partition_id = au.container_id)
				)
			)
		LEFT JOIN sys.objects AS o ON
			o.object_id =
				CASE
					WHEN tl.resource_type = N'OBJECT'
						THEN tl.resource_associated_entity_id
					ELSE p.object_id
				END
		WHERE lock.request_session_id = s.session_id 
		FOR JSON PATH, INCLUDE_NULL_VALUES
	) AS [value]
) AS lock_conflicts1
OUTER APPLY (
	SELECT (
		SELECT
			wt.session_id AS waiting_session_id,
			wt.blocking_session_id,
			wt.wait_type,
			wt.wait_duration_ms,
			wt.resource_description,
			tl.resource_type,
			tl.request_mode,
			tl.request_status,
			tl.resource_associated_entity_id
		FROM sys.dm_os_waiting_tasks AS wt
		LEFT JOIN sys.dm_tran_locks AS tl ON wt.resource_address = tl.lock_owner_address
		WHERE wt.wait_type LIKE N'LCK[_]%'
			AND wt.session_id = s.session_id
		FOR JSON PATH, INCLUDE_NULL_VALUES
	) AS [value]
) AS lock_conflicts2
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
OUTER APPLY sys.dm_exec_input_buffer(bs.session_id, NULL) AS blocking_input
WHERE s.is_user_process = 1
	AND s.session_id = 54-- @@SPID

