
-- PAGE AND EXTENT ARCHITECTURE

-- 1. Pages:
--	+ A page is the fundamental unit of data storage, each 8 KB in size.
--	+ Disk I/O operations against data files are performed at the page level.
--	+ A page consists of three parts:
--		- Header: 96-byte header containing metadata (object ID, index ID, etc.).
--		- Body: actual row data, stored contiguously from top to bottom.
--		- Slot array: at the end of the page, each slot (2 bytes) stores the offset byte of a row.
--		  This allows logical ordering independent of physical row placement.
--	+ Page types include:
--		- Data: stores row data; can also store partial LOB values.
--		- Text/LOB: stores large object data (text, varchar(max), varbinary(max), etc.).
--		- Index: stores B-tree index structures.
--		- GAM (Global Allocation Map): tracks allocated extents.
--		- SGAM (Shared GAM): tracks mixed extents with free pages.
--		- PFS (Page Free Space): tracks allocation and free space at the page level.
--		- IAM (Index Allocation Map): maps extents used by a heap or index.
--		- BCM (Bulk Changed Map): tracks extents modified by bulk operations since last log backup.
--		- DCM (Differential Changed Map): tracks extents changed since last full backup.
--	+ IN_ROW_DATA is limited to 8060 bytes per row. LOB_DATA and ROW_OVERFLOW_DATA units are not.
--	+ If a row exceeds 8060 bytes:
--		- LOB columns are stored in seperate LOB pages, referenced by a 16-byte pointer.
--		- Large variable-length columns may spill into ROW_OVERFLOW pages, referenced by a 24-byte pointer.
--		- Overflow data can be moved back if row size shrinks.
--		- Row-overflow storage increases I/O; avoid it by normalizing schema or splitting columns into other tables.
--		- Use sys.dm_db_index_physical_stats to identify tables and indexes using row-overflow or large object storage.

-- 2. Extents: 
--	+ An extent is a collection of 8 contiguous pages (64 KB).
--	+ Types:
--		- Uniform: owned entirely by one object.
--		- Mixed: shared by up to 8 objects, each owning individual pages.

-- 3. System pages:
--	+ GAM and SGAM pages track extent allocation, and the type of extent being used:
--		- GAM: ~64,000 extents per GAM page.
--		- SGAM: ~64,000 extents per SGAM page.
--	+ PFS pages track allocation status and free space of each pages.
--	+ IAM pages map extents used by allocation units within a GAM interval.
--		- One IAM page per allocation unit per partition per ~64,000 extents.
--	+ BCM and DCM pages track extents modified since last log/full backup.

-- 4. Data file structure (simplified):
--	+ File header → PFS → GAM → SGAM → BCM → DCM → interval of <1011 extents → PFS> → ~64,000 extents → GAM → SGAM → <repeated ...>
--	+ Partition 1 → Data File → Allocation unit 1 → IAM page → interval of <~64,000 extents → IAM page>
--							  → Allocation unit 2 → IAM page → interval of <~64,000 extents → IAM page>

-- 5. Reading pages:
--	+ Physical read: copies pages from disk into buffer cache.
--	+ Logical read: reads pages directly from buffer cache (no I/O).
--	+ Read-ahead: anticipates needed pages to optimize query execution.
--	+ IAM pages help build sorted lists of disk addresses for efficient reads.
--	+ Index pages are read serially in key order; intermediate pages guide read-ahead scheduling.
--	+ Advanced scanning allows multiple queries to share a single table scan:
--		- Concurrent scans are merged into one physical scan.
--		- Late-arriving scans join the current scan and wrap around to complete.

-- 6. Writing pages:
--	+ Logical write: modified a page in buffer cache, the page is marked as dirty.
--	+ Physical write: writes/flushes dirty pages from cache to disk.
--	+ Dirty pages are modified in cache; multiple logical writes can be combined into one physical write (gather-write).
--	+ Write-ahead logging (WAL): ensures log records are written before dirty pages.
--	+ Page protection:
--		- Torn page protection: page latched exclusively (EX) during write, no thread can access the page.
--		- Checksum protection: page latched with update (UP) latch; allows reads but blocks modifications.
--	+ Writing dirty pages:
--		- Lazy writer: flushes dirty pages and removes infrequently used pages in buffer cache.
--		- Eager writer: writes new pages in parallel especially for minimally logged operations such as bulk operations.
--		- Checkpoint: periodically flushes all dirty pages; can be triggered manually with CHECKPOINT.




-- Obtains tables or indexes that has row-overflow data and large object data
SELECT
	OBJECT_NAME(ips.object_id) AS [table],
	i.name AS [index],
	ips.index_type_desc AS [index type],
	ips.alloc_unit_type_desc AS [allocation unit]
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ips
LEFT JOIN sys.indexes i ON i.object_id = ips.object_id AND i.index_id = ips.index_id
WHERE ips.alloc_unit_type_desc IN ('ROW_OVERFLOW_DATA', 'LOB_DATA')




-- List data pages per table (types of pages, type of allocation unit, and fragmentation on DATA_PAGE, INDEX_PAGE)
SELECT
	DB_NAME(db_file.database_id) AS [db name],
	db_file.name AS [db file name],
	db_file.physical_name AS [physical location],
	SCHEMA_NAME(t.schema_id) AS [schema name],
	t.object_id AS [table_id],
	t.name AS [table name],
	p.partition_id AS [partition id],
	p.rows AS [rows of partition],
	CASE 
		WHEN p.index_id	= 0 THEN 'Heap'
		WHEN p.index_id	= 1 THEN 'Clustered Index'
		WHEN p.index_id	>= 256000 THEN 'XML'
		ELSE 'Nonclustered index'
	END AS [index type],
	a.type_desc AS [allocation type desc],
	a.allocation_unit_id AS [allocation id],
	page_alloc.[file id],
	page_alloc.[page type],
	page_alloc.[page ids],
	page_alloc.[number of pages],
	FORMAT(ips.avg_fragmentation_in_percent, '##0.###') + '%' AS [avg fragmentation percent],
	ISNULL(ips.fragment_count, 0) AS [fragment count],
	ISNULL(ips.avg_fragment_size_in_pages, 0) AS [avg fragment size]
FROM sys.master_files db_file
CROSS JOIN sys.tables t
JOIN sys.partitions p ON t.object_id = p.object_id
JOIN sys.allocation_units a 
	ON a.container_id = 
		CASE
			WHEN p.index_id < 256 THEN p.hobt_id
			ELSE p.partition_id
		END
CROSS APPLY (
	SELECT 
		file_id AS [file id],
		page_type_desc AS [page type],
		Count(*) AS [number of pages],
		STRING_AGG(CAST(allocated_page_page_id AS VARCHAR(MAX)), ', ') WITHIN GROUP (ORDER BY allocated_page_page_id ASC) AS [page ids] 
	FROM sys.dm_db_database_page_allocations(db_file.database_id, t.object_id, p.index_id, NULL, 'DETAILED')
	WHERE allocation_unit_id = a.allocation_unit_id
	GROUP BY allocation_unit_id, page_type_desc
) AS page_alloc
LEFT JOIN (
	SELECT 
		object_id,
		index_id,
		hobt_id,
		alloc_unit_type_desc COLLATE SQL_Latin1_General_CP1_CI_AS AS alloc_unit_type_desc,
		avg_fragmentation_in_percent,
		fragment_count,
		avg_fragment_size_in_pages
	FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED')
) ips ON ips.object_id = t.object_id 
	AND ips.index_id = p.index_id 
	AND ips.alloc_unit_type_desc = a.type_desc
	AND page_alloc.[page type] IN ('DATA_PAGE', 'INDEX_PAGE')
WHERE db_file.database_id = DB_ID()
	AND db_file.type = 0
ORDER BY [db name], [schema name], [table name], [index type], [allocation type desc];
GO





-- Create partitioned table that has 3 allocation units (IN_ROW_DATA, LOB_DATA, ROW_OVERFLOW_DATA)
CREATE PARTITION FUNCTION myRangePF1 (datetime2(0))
	AS RANGE LEFT FOR VALUES ('2026-01-01', '2026-02-01', '2026-03-01')
GO

CREATE PARTITION SCHEME myRangePS1
	AS PARTITION myRangePF1
	ALL TO ('PRIMARY')
GO

-- total variable length columns > 8060 -> ROW_OVERFLOW_DATA
-- if col4 has value > 8060 (estimated) -> LOB_DATA
CREATE TABLE dbo.PartitionTable (
	col1 datetime2(0) PRIMARY KEY,
	col2 varchar(5000),
	col3 varchar(5000),
	col4 varchar(MAX)
) ON myRangePS1(col1)



SELECT o.object_id, p.partition_id, p.partition_number, au.*
FROM sys.objects o
LEFT JOIN sys.partitions p ON p.object_id = o.object_id
LEFT JOIN sys.allocation_units AS au ON
	(au.type IN (1, 3) AND p.hobt_id = au.container_id)
    OR
    (au.type = 2 AND p.partition_id = au.container_id)
WHERE o.object_id = OBJECT_ID('dbo.PartitionTable')