CREATE OR ALTER PROCEDURE [dbo].[asStatisticsGet]
	@pSession_id Int OUTPUT
AS
	SELECT
		s.cpu_time AS cpu_time_ms,
		s.memory_usage AS memory_usage_pages,
		s.total_scheduled_time AS total_scheduled_time_ms,
		s.total_elapsed_time AS total_elapsed_time_ms,
		s.reads,
		s.writes,
		s.logical_reads,
		ISNULL((
			SELECT sw.wait_type, sw.waiting_tasks_count, sw.wait_time_ms
			FROM sys.dm_exec_session_wait_stats sw 
			WHERE sw.session_id = s.session_id
			FOR JSON PATH
		), '') AS waits_statistics
	FROM sys.dm_exec_sessions s
	WHERE s.session_id = @@SPID

	SET @pSession_id = @@SPID;