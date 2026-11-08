using API.Common;
using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using Dapper;
using Newtonsoft.Json.Linq;
using System.Data;

namespace API.DapperImplementation.Repositories;

internal interface IBackupRepository : ICommonRepository
{
    dynamic? GetLastFullBackup();
    dynamic? GetLastDifferentialBackup();
    dynamic? GetLastLogBackup();

    (int result, int recoveryId) ExecuteFullBackup();
    (int result, int recoveryId) ExecuteDifferentialBackup();
    (int result, int recoveryId) ExecuteLogBackup();
}

internal class BackupRepository : CommonRepository, IBackupRepository
{
    public BackupRepository(AdventureWorks2025BackupConnection connection) : base(connection)
    {
    }

    public dynamic? GetLastFullBackup()
    {
        DynamicParameters dynamicParameters = new DynamicParameters();
        return ExecuteQuerySingle("dbo", Constant.FULL_BACKUP_GET_LAST, ref dynamicParameters);
    }

    public dynamic? GetLastDifferentialBackup()
    {
        DynamicParameters dynamicParameters = new DynamicParameters();
        return ExecuteQuerySingle("dbo", Constant.DIFFERENTIAL_BACKUP_GET_LAST, ref dynamicParameters);
    }

    public dynamic? GetLastLogBackup()
    {
        DynamicParameters dynamicParameters = new DynamicParameters();
        return ExecuteQuerySingle("dbo", Constant.LOG_BACKUP_GET_LAST, ref dynamicParameters);
    }


    public (int result, int recoveryId) ExecuteFullBackup()
    {
        DynamicParameters parameters = new DynamicParameters();
        parameters.Add("db_name", Constant.DB_NAME);
        ExecuteNonQuery("dbo", Constant.FULL_BACKUP, ref parameters);
        int resultInt = parameters.Get<int>("@pRet");
        int recoveryId = parameters.Get<int>("@pRecovery_id");
        return (resultInt, recoveryId);
    }

    public (int result, int recoveryId) ExecuteDifferentialBackup()
    {
        DynamicParameters parameters = new DynamicParameters();
        parameters.Add("db_name", Constant.DB_NAME);
        ExecuteNonQuery("dbo", Constant.DIFFERENTIAL_BACKUP, ref parameters);
        int resultInt = parameters.Get<int>("@pRet");
        int recoveryId = parameters.Get<int>("@pRecovery_id");
        return(resultInt, recoveryId);
    }

    public (int result, int recoveryId) ExecuteLogBackup()
    {
        DynamicParameters parameters = new DynamicParameters();
        parameters.Add("db_name", Constant.DB_NAME);
        ExecuteNonQuery("dbo", Constant.LOG_BACKUP, ref parameters);
        int resultInt = parameters.Get<int>("@pRet");
        int recoveryId = parameters.Get<int>("@pRecovery_id");
        return (resultInt, recoveryId);
    }
}
