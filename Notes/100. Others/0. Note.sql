
-- IMPORTANT NOTES
-- 1. This is a very rich set of performance notes (kind of advanced knowledge, deep dive into many important aspects of performance) -> read it carefully and search more on SQL document for better understand before applying it to your project
-- 2. The notes are categorized into many 




-- UNDERSTAND THE ARCHITECTURE OF PROCESSOR, PROCESS, TASK, THREAD
-- 1. Processor
--	+ The hardware execution unit inside CPU (a core or logical processor).
--	+ It provides the actual computational resources (ALUs, registers, caches).
--	+ At any instant, a processor runs one thread (or two if hyper-threading is enabled).
-- 2. Process
--	+ A running application (like SQL Server, Chrome, or Word).
--		- Each SQL instance is a process named sqlservr.exe.
--		- SQL Server Agent has a seperate process SQLAgent.exe.
--		- SQL Full-Text Filter Daemon Launcher process is fdlauncher.exe. 
--	+ Each process has its own memory space and resources.
--	+ A process can contain many tasks and threads.
-- 3. Task
--	+ A unit of work that needs to be done (e.g, executing a query, rendering a webpage, performing a calculation).
--	+ Tasks are higher-level abstractions - essentially the "job description" or "a collection of instructions".
--	+ Each task is assigned to a thread for execution.
-- 4. Thread
--	+ The execution vehicle for a task.
--	+ A thread carries the context (registers, program counter, stack pointer) for its task.
--	+ Threads are scheduled by the OS onto processors.
--	+ A process can spawn many threads to handle multiple tasks concurrently.
-- 5. How they work together
--	+ Process: the application (SQL Server).
--	+ Task: a unit of work inside the process (query execution).
--	+ Thread: the worker assigned to run that task.
--	+ Processor: the hardware that executes the thread's instructions.
-- 6. Multitasking
--	+ The ability of an operating system to handle multiple processes (applications) at the same time.
--	+ The OS rapidly switches the CPU between processes, giving the illusion that they're running simultaneously.
-- 7. Multithreading
--	+ The ability of a single process (application) to split its work into multiple threads.
--	+ Threads share the same memory space if the process but run independently. This allows finer-grained concurrency within one application.
-- 8. Parallelism
--	+ True simultaneous execution of multiple threads or task across multiple processors (cores).
--	+ If a task can be divided into independent subtasks, those subtasks can be run at the same time on different cores.
--	+ Ex: SQL Server splits a query into multiple subtasks (scanning different parts of a table know as partitions) and runs them in parallel across several cores.





-- UNDERSTAND THE RESOURCE HIERARCHY IN SQL SERVER
-- 1. Database
--	+ A database contains objects (e.g., tables, views and stored procedures).
--	+ sys.databases identifies each database on the instance by database_id.
--	+ Ex: If resource_description contains dbid=5, use SELECT DB_NAME(5) to find the database.
--		- Look up the remaining IDs in that database because different databases can reuse the same object_id.
-- 2. Object and table
--	+ sys.objects describes schema-scoped objects. sys.tables extends that information for user tables.
--	+ The same table has the same object_id in both views.
--	+ Ex: dbo.Orders appears once in sys.objects (type = 'U') and once in sys.tables.
-- 3. Heap and index
--	+ sys.indexes describes the heap and indexes that belong to a table. Join it to sys.tables on object_id.
--	+ For a disk-based rowstore table, the base rows are stored in one of two ways.
--		- Heap (index_id = 0) stores rows without a clustered index.
--		- Clustered index (index_id = 1) stores the rows at the leaf level of a B-tree.
--	+ A nonclustered rowstore index (index_id > 1) has its own B-tree with keys and row locators.
--	+ Ex: dbo.Orders and dbo.Customers can both have index_id = 1. Use object_id + index_id to identify the index.
-- 4. Partition and HoBT (Heap or B-Tree)
--	+ Each rowstore heap or index has at least one partition, even when you have not defined a partition scheme.
--	+ Join sys.indexes to sys.partitions on both object_id and index_id.
--		- partition_number gives the position of the partition within the heap or index (starts at 1).
--		- partition_id identifies the partition within the database.
--		- hobt_id identifies the heap or B-tree that stores the records for that partition.
--	+ Ex: A clustered index and two nonclustered indexes with one partition each give three rows in sys.partitions.
--		- To estimate the table row count, sum p.rows across partitions where index_id IN (0, 1).
-- 5. Allocation unit
--	+ SQL Server groups pages by the kind of data they store within a partition.
--	+ sys.allocation_units identifies each group by allocation_unit_id. Its container_id tells you which structure owns it.
--	+ For rowstore, the allocation type determines how to join sys.allocation_units (au) to sys.partitions (p).
--		- IN_ROW_DATA (type = 1) stores regular data and index records. Join au.container_id = p.hobt_id.
--		- LOB_DATA (type = 2) stores off-row large values. Join au.container_id = p.partition_id.
--		- ROW_OVERFLOW_DATA (type = 3) stores variable-length columns moved off-row. Join au.container_id = p.hobt_id.
--	+ Ex: A short VARCHAR(MAX) value may fit in the row. A large value may need separate LOB pages.
--	+ Joining one partition to several allocation units repeats p.rows. Count the partition only once.
-- 6. Extent, page and record
--	+ An extent is a group of 8 consecutive pages (64 KB) in a single data file.
--	+ A page is an 8 KB unit of storage. A data page can hold many records.
--	+ A slot identifies a record within a page. A heap row identifier (RID) consists of file ID, page ID and slot ID.
--	+ Ex: For a page latch wait, 5:1:12345 means database 5, file 1, page 12345.
-- 7. How they work together
--	+ Ex: SQL Server uses IX_Orders_CustomerID to find orders for one customer.
--		- Table (dbo.Orders) -> index (IX_Orders_CustomerID) -> partition -> B-tree.
--		- The B-tree uses pages from its IN_ROW_DATA allocation unit to find matching index entries.
--		- If the query needs a column missing from the index, SQL Server can use the row locator to fetch the base row.
-- 8. Lock hierarchy
--	+ The storage hierarchy describes where records live. The lock hierarchy describes what SQL Server protects.
--	+ Ex: When updating an index key, SQL Server may acquire the following locks under traditional locking.
--		- OBJECT (IX) -> signals an intention to take exclusive locks within the table.
--		- PAGE (IX) -> signals the same intention within the page.
--		- KEY (X) -> protects the individual index key. A heap uses a RID lock for an individual row.
--	+ Two sessions can hold IX locks on the same table while updating different keys.
--	+ If both need an X lock on the same key, one must wait until the other releases its incompatible lock.
-- 9. How to identify a waiting resource
--	+ In sys.dm_os_waiting_tasks, wait_type tells you why a task waits and resource_description identifies the resource.
--		- objectlock -> match objid to sys.objects.object_id in the specified database.
--		- keylock -> match hobtid to sys.partitions.hobt_id, then use object_id and index_id to find the table and index.
--		- pagelock -> use dbid, fileid and pageid with sys.dm_db_page_info() on SQL Server 2019 or later.
--	+ Ex: A keylock on IX_Orders_CustomerID identifies the index involved. The HoBT ID alone cannot identify the customer.
--	+ A page lock protects transactional access. A page latch coordinates access to a page in memory.

