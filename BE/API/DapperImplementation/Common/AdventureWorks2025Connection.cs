using API.Common;
using API.DapperImplementation.Exceptions;
using API.Models;
using API.Models.SysEntities;
using API.Utilities;
using Dapper;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore.Metadata.Internal;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using Newtonsoft.Json.Serialization;
using System.Data;
using System.Globalization;
using System.Linq.Expressions;
using System.Reflection.Metadata;
using System.Security.Cryptography;
using System.Text;
using System.Xml.Linq;
using static Dapper.SqlMapper;

namespace API.DapperImplementation.Common;

internal interface IConnection
{
    void BeginTrans();
    void CommitTrans();
    void RollbackTrans();
    void Close();
    void Dispose();
    IEnumerable<T> ExecuteQuery<T>(string scName, string spName, DynamicParameters parameters, bool log = false);
    int ExecuteNonQuery(string scName, string spName, DynamicParameters parameters, bool log = false);
    dynamic ExecuteScalar(string scName, string spName, DynamicParameters parameters, bool log = false);
    dynamic? ExecuteSingleOrDefault(string scName, string spName, DynamicParameters parameters, bool log = false);
    IEnumerable<dynamic> ExecuteQuery(string scName, string spName, DynamicParameters parameters, bool log = false);
    List<List<dynamic>> ExecuteMultiQuery(string scName, string spName, DynamicParameters parameters, bool log = false);
}

internal sealed class AdventureWorks2025Connection : IConnection, IDisposable
{
    private readonly IDbConnection _db;
    private readonly SqlConnection _connection;
    private IDbTransaction? _transaction;
    private readonly Configurations _configurations;

    public AdventureWorks2025Connection(string connectionString, Configurations configurations)
    {
        _db = new SqlConnection(connectionString);
        _connection = (SqlConnection)_db;

        _configurations = configurations;
    }


    public void BeginTrans()
    {
        _db.Open();
        _transaction = _db.BeginTransaction();
    }

    public void CommitTrans()
    {
        if (_transaction is not null)
        {
            _transaction.Commit();
            _transaction.Dispose();
        }
        if (_connection.State == ConnectionState.Open)
        {
            _db.Close();
        }
    }

    public void RollbackTrans()
    {
        if (_transaction is not null)
        {
            _transaction.Rollback();
            _transaction.Dispose();
        }
    }

    public void Close()
    {
        if (_transaction is not null)
        {
            _transaction.Dispose();
        }
        _db.Close();
    }

    public void Dispose()
    {
        if (_transaction is not null)
        {
            _transaction.Dispose(); 
        }
        _db.Dispose();
    }


    public IEnumerable<T> ExecuteQuery<T>(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        Func<IEnumerable<T>> func = () =>
        {
            var result = _db.Query<T>($"{scName}.{spName}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction);
            return result;
        };
        if (_configurations.LOG_STATISTICS && log)
            return ServiceWrapper<IEnumerable<T>>(func, scName, spName, parameters);
        else
            return func();
    }

    public int ExecuteNonQuery (string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        Func<int> func = () =>
        {
            int resultInt = _db.Execute($"{scName}.{spName}", parameters, _transaction, commandType: CommandType.StoredProcedure);
            return resultInt;
        };
        if (_configurations.LOG_STATISTICS && log)
            return ServiceWrapper<int>(func, scName, spName, parameters);
        else
            return func();
    }

    public dynamic ExecuteScalar (string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        Func<dynamic> func = () =>
        {
            var result = _db.ExecuteScalar<dynamic>($"{scName}.{spName}", parameters, _transaction, commandType: CommandType.StoredProcedure);
            return result ?? "";
        };
        if (_configurations.LOG_STATISTICS && log)
            return ServiceWrapper<dynamic>(func, scName, spName, parameters);
        else
            return func();
    }

    public dynamic? ExecuteSingleOrDefault(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        Func<dynamic?> func = () =>
        {
            var result = _db.QuerySingleOrDefault($"{scName}.{spName}", parameters, _transaction, commandType: CommandType.StoredProcedure);
            return result;
        };
        if (_configurations.LOG_STATISTICS && log)
            return ServiceWrapper<dynamic?>(func, scName, spName, parameters);
        else
            return func();
    }

    public IEnumerable<dynamic> ExecuteQuery(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        Func<IEnumerable<dynamic>> func = () =>
        {
            var result = _db.Query($"{scName}.{spName}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction);
            return result;
        };
        if (_configurations.LOG_STATISTICS && log)
            return ServiceWrapper<IEnumerable<dynamic>>(func, scName, spName, parameters);
        else
            return func();
    }

    public List<List<dynamic>> ExecuteMultiQuery(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        Func<List<List<dynamic>>> func = () =>
        {
            var datas = new List<List<dynamic>>();
            using (var multi = _db.QueryMultiple($"{scName}.{spName}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction))
            {
                while (!multi.IsConsumed)
                {
                    var data = multi.Read().ToList();
                    datas.Add(data);
                }
            }
            return datas;
        };
        if (_configurations.LOG_STATISTICS && log)
            return ServiceWrapper<List<List<dynamic>>>(func, scName, spName, parameters);
        else return func();
    }


    private T ServiceWrapper<T>(Func<T> func, string scName, string sp_name, DynamicParameters parameters)
    {
        try
        {
            if (_db.State == ConnectionState.Closed)
                _db.Open();

            SysStatistics? statistics_before = null;
            SysStatistics? statistics_after = null;

            // Get statistics before
            statistics_before = GetStatistics();

            T result = func();

            // Run background task to Get statistics after
            statistics_after = GetStatistics();
            if (statistics_before != null && statistics_after != null)
            {
                LogStatistics(statistics_before, statistics_after, scName, sp_name, parameters);
            }

            return result;
        }
        catch (Exception ex)
        {
            throw new AdventureWorks2025ConnectionException("Error in ServiceWrapper", ex, 1);
        }
        finally
        {
            _db.Close();
        }
    }

    private void LogStatistics(SysStatistics before, SysStatistics after, string scName, string spName, DynamicParameters parameters)
    {
        // Build statistics comparision
        SysStatistics diff = new SysStatistics();

        StringBuilder sbParams = new StringBuilder();
        foreach (var item in parameters.ParameterNames)
        {
            sbParams.Append($"@{item.ToString()}='{parameters.Get<object>(item).ToString()}',");
        }
        if (sbParams.Length > 0)
        {
            sbParams.Remove(sbParams.Length - 1, 1);
        }

        IEnumerable<WaitType> waits_before = JsonUtils.Deserialize<IEnumerable<WaitType>>(before.waits_statistics, JsonUtils.LOWERCASE_CONTRACT_RESOLVER) ?? new List<WaitType>();
        IEnumerable<WaitType> waits_after = JsonUtils.Deserialize<IEnumerable<WaitType>>(after.waits_statistics, JsonUtils.LOWERCASE_CONTRACT_RESOLVER) ?? new List<WaitType>();

        StringBuilder sbWaitType = new StringBuilder();
        foreach (WaitType wt in waits_after)
        {
            WaitType? c_wt = waits_before.FirstOrDefault(w => w.Wait_type == wt.Wait_type);
            if (c_wt != null)
            {
                int waiting_tasks_count = wt.Waiting_tasks_count - c_wt.Waiting_tasks_count;
                int wait_time_ms = wt.Wait_time_ms - c_wt.Wait_time_ms;
                if (waiting_tasks_count != 0 || wait_time_ms != 0)
                {
                    sbWaitType.Append($"{wt.Wait_type}:{waiting_tasks_count.ToString()}:{wait_time_ms.ToString()},");
                }
            }
        }

        diff.procedure_name = $"{scName}.{spName}";
        diff.@params = sbParams.ToString();
        diff.cpu_time_ms = after.cpu_time_ms - before.cpu_time_ms;
        diff.memory_usage_pages = after.memory_usage_pages - before.memory_usage_pages;
        diff.total_scheduled_time_ms = after.total_scheduled_time_ms - before.total_scheduled_time_ms;
        diff.total_elapsed_time_ms = after.total_elapsed_time_ms - before.total_elapsed_time_ms;
        diff.reads = after.reads - before.reads;
        diff.writes = after.writes - before.writes;
        diff.logical_reads = after.logical_reads - before.logical_reads;
        diff.wait_descriptions = sbWaitType.ToString();

        // Log statistics
        int resultInt = InsertStatistics(diff);
    }

    private SysStatistics? GetStatistics()
    {
        string sc_name = "dbo";
        string sp_name = "asStatisticsGet";
        DynamicParameters parameters = new DynamicParameters();
        parameters.Add("@pSession_id", 0, DbType.Int32, ParameterDirection.InputOutput);
        SysStatistics? result = _db.Query<SysStatistics>($"{sc_name}.{sp_name}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction).FirstOrDefault();
        int session_id = parameters.Get<int>("@pSession_id");
        return result;
    }

    private int InsertStatistics(SysStatistics statistics)
    {
        string sc_name = "dbo";
        string sp_name = "asStatisticsIns";
        DynamicParameters dynamicParameters = new DynamicParameters();
        dynamicParameters.Add("@pProcedureName", statistics.procedure_name, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("@pParams", statistics.@params, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("@pCpuTime", statistics.cpu_time_ms, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pMemoryUsage", statistics.memory_usage_pages, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pTotalScheduledTime", statistics.total_scheduled_time_ms, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pTotalElapsedTime", statistics.total_elapsed_time_ms, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pReads", statistics.reads, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pWrite", statistics.writes, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pLogicalReads", statistics.logical_reads, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pWaitDescriptions", statistics.wait_descriptions, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("@pRet", 0, DbType.Int32, ParameterDirection.InputOutput);
        _db.Execute($"{sc_name}.{sp_name}", dynamicParameters, _transaction, commandType: CommandType.StoredProcedure);
        int resultInt = dynamicParameters.Get<int>("@pRet");
        return resultInt;
    } 
}

internal sealed class AdventureWorks2025BackupConnection : IConnection, IDisposable
{
    private readonly IDbConnection _db;
    private readonly SqlConnection _connection;
    private IDbTransaction? _transaction;
    private readonly Configurations _configurations;

    public AdventureWorks2025BackupConnection(string connectionString, Configurations configurations)
    {
        _db = new SqlConnection(connectionString);
        _connection = (SqlConnection)_db;
        _configurations = configurations;
    }


    public void BeginTrans()
    {
        _db.Open();
        _transaction = _db.BeginTransaction();
    }

    public void CommitTrans()
    {
        if (_transaction is not null)
        {
            _transaction.Commit();
            _transaction.Dispose();
        }
        if (_connection.State == ConnectionState.Open)
        {
            _db.Close();
        }
    }

    public void RollbackTrans()
    {
        if (_transaction is not null)
        {
            _transaction.Rollback();
            _transaction.Dispose();
        }
    }

    public void Close()
    {
        if (_transaction is not null)
        {
            _transaction.Dispose();
        }
        _db.Close();
    }

    public void Dispose()
    {
        if (_transaction is not null)
        {
            _transaction.Dispose();
        }
        _db.Dispose();
    }


    public IEnumerable<T> ExecuteQuery<T>(string scName, string spName, DynamicParameters parameters, bool log  = false)
    {
        var result = _db.Query<T>($"{scName}.{spName}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction);
        return result;
    }

    public int ExecuteNonQuery(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        int resultInt = _db.Execute($"{scName}.{spName}", parameters, _transaction, commandType: CommandType.StoredProcedure);
        return resultInt;
    }

    public dynamic ExecuteScalar(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        var result = _db.ExecuteScalar<dynamic>($"{scName}.{spName}", parameters, _transaction, commandType: CommandType.StoredProcedure);
        return result ?? "";
    }

    public dynamic? ExecuteSingleOrDefault(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        var result = _db.QuerySingleOrDefault($"{scName}.{spName}", parameters, _transaction, commandType: CommandType.StoredProcedure);
        return result;
    }

    public IEnumerable<dynamic> ExecuteQuery(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        var result = _db.Query($"{scName}.{spName}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction);
        return result;
    }

    public List<List<dynamic>> ExecuteMultiQuery(string scName, string spName, DynamicParameters parameters, bool log = false)
    {
        var datas = new List<List<dynamic>>();
        using (var multi = _db.QueryMultiple($"{scName}.{spName}", parameters, commandType: CommandType.StoredProcedure, transaction: _transaction))
        {
            while (!multi.IsConsumed)
            {
                var data = multi.Read().ToList();
                datas.Add(data);
            }
        }
        return datas;
    }
}