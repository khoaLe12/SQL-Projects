
-- LOCK DEMO

IF DB_ID('SQLTestDB') IS NULL
	CREATE DATABASE SQLTestDB

USE SQLTestDB;
GO

IF OBJECT_ID('dbo.TableLock1', 'U') IS NOT NULL
	DROP TABLE [dbo].[TableLock1]

CREATE TABLE [dbo].[TableLock1] (
	Id Int,
	value Nvarchar(20)
)

IF OBJECT_ID('dbo.TableLock2', 'U') IS NOT NULL
	DROP TABLE [dbo].[TableLock2]

CREATE TABLE [dbo].[TableLock2] (
	Id Int,
	value Nvarchar(20)
)


INSERT INTO [dbo].[TableLock1] (id, value)
VALUES (1, 'value 1'),
	(2, 'value 2'),
	(3, 'value 3'),
	(4, 'value 4')

INSERT INTO [dbo].[TableLock2] (id, value)
VALUES (1, 'value 11'),
	(2, 'value 22'),
	(3, 'value 33'),
	(4, 'value 44')



-- CASE 1: use SERIALIZABLE ISOLATION LEVEL (all locks exist until the end of transaction)
-- 1. select value from table A using predicate P1 (lock S on table A in the range of P1)
-- 2. update table A with new value using predicate P1 (this acquire X lock on table A in the range of P1)
-- 3. select again with P1 (acquire S lock)
--> 1 - the transaction acquire S lock; 2 - the transaction replace S lock with X lock; 3 - the transaction uses existing X lock to read
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE
BEGIN TRANSACTION

SELECT value FROM [dbo].[TableLock1] WHERE id = 1

UPDATE [dbo].[TableLock1]
SET value = 'value 1 1'
WHERE id = 1

SELECT value FROM [dbo].[TableLock1] WHERE id = 1

COMMIT TRANSACTION




-- CASE 2: Use READ COMMITTED ISOLATION LEVEL (possible read old value)
-- 
