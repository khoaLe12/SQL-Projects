
-- View the total number of rows of each partition of tables, 
select 
	SCHEMA_NAME(t.schema_id) AS [schema],
	OBJECT_NAME(t.object_id) AS [table],
	p.partition_id,
	p.index_id,
	p.rows
from sys.tables t
join sys.partitions p on t.object_id = p.object_id
where index_id IN (0, 1)
order by [schema], [table];
GO


-- List data pages per table (types of pages, type of allocation unit, and fragmentation on DATA_PAGE, INDEX_PAGE)
SELECT
	DB_NAME(db_file.database_id) AS [db name],
	db_file.name AS [db file name],
	db_file.physical_name AS [physical location],
	o.object_id,
	o.type_desc AS [object type],
	SCHEMA_NAME(o.schema_id) AS [schema name],
	t.object_id AS [table_id],
	t.name AS [table name],
	p.partition_id AS [partition id],
	p.hobt_id,
	p.rows AS [rows of partition],
	CASE 
		WHEN p.index_id	= 0 THEN 'Heap'
		WHEN p.index_id	= 1 THEN 'Clustered Index'
		WHEN p.index_id	>= 256000 THEN 'XML'
		ELSE 'Nonclustered index'
	END AS [index type],
	au.type_desc AS [allocation type desc],
	au.allocation_unit_id AS [allocation id],
	page_alloc.[file id],
	page_alloc.[page type],
	page_alloc.[page ids],
	page_alloc.[number of pages],
	FORMAT(ips.avg_fragmentation_in_percent, '##0.###') + '%' AS [avg fragmentation percent],
	ISNULL(ips.fragment_count, 0) AS [fragment count],
	ISNULL(ips.avg_fragment_size_in_pages, 0) AS [avg fragment size]
FROM sys.master_files db_file
CROSS JOIN sys.tables t
JOIN sys.objects AS o ON t.object_id = o.object_id
JOIN sys.partitions p ON t.object_id = p.object_id
JOIN sys.allocation_units au 
	ON (
		au.container_id = 
			CASE
				WHEN p.index_id < 256 THEN p.hobt_id
				ELSE p.partition_id
			END
	)
	--OR (
	--	au.type IN (1, 3)
	--	AND au.container_id = p.hobt_id
	--)
	--OR (
	--	au.type = 2
	--	AND au.container_id = p.partition_id
	--)
CROSS APPLY (
	SELECT 
		file_id AS [file id],
		page_type_desc AS [page type],
		Count(*) AS [number of pages],
		STRING_AGG(CAST(allocated_page_page_id AS VARCHAR(MAX)), ', ') WITHIN GROUP (ORDER BY allocated_page_page_id ASC) AS [page ids] 
	FROM sys.dm_db_database_page_allocations(db_file.database_id, t.object_id, p.index_id, NULL, 'DETAILED')
	WHERE allocation_unit_id = au.allocation_unit_id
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
	AND ips.alloc_unit_type_desc = au.type_desc
	AND page_alloc.[page type] IN ('DATA_PAGE', 'INDEX_PAGE')
WHERE db_file.database_id = DB_ID()
	AND db_file.type = 0
ORDER BY [db name], [schema name], [table name], [index type], [allocation type desc];
GO




-- View detailed information of a data page
select * from sys.dm_db_page_info(DB_ID('AdventureWorks2025'), 1, 13432, 'DETAILED');
GO

