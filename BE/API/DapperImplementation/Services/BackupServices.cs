using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.DapperImplementation.Exceptions;
using API.DapperImplementation.Repositories;
using API.EFCoreImplementation;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Services;

internal interface IBackupServices
{
    JObject? GetLastFullBackup();
    JObject? GetLastDifferentialBackup();
    JObject? GetLastLogBackup();

    void ExecuteFullBackup();
    void ExecuteDifferentialBackup();
    void ExecuteLogBackup();
}

internal class BackupServices : IBackupServices
{
    private readonly IUnitOfWork<ICommonRepository> _unitOfWork;

    public BackupServices(IUnitOfWork<ICommonRepository> unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    public JObject? GetLastFullBackup()
    {
        var repo = _unitOfWork.Repository<IBackupRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        dynamic? lastFullBackup = repo.GetLastFullBackup();

        return lastFullBackup is not null ? JObject.FromObject(lastFullBackup) : null;
    }
    public JObject? GetLastDifferentialBackup()
    {
        var repo = _unitOfWork.Repository<IBackupRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        dynamic? lastDifferentialBackup = repo.GetLastDifferentialBackup();

        return lastDifferentialBackup is not null ? JObject.FromObject(lastDifferentialBackup) : null;
    }
    public JObject? GetLastLogBackup()
    {
        var repo = _unitOfWork.Repository<IBackupRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        dynamic? lastLogBackup = repo.GetLastLogBackup();

        return lastLogBackup is not null ? JObject.FromObject(lastLogBackup) : null;
    }

    public void ExecuteFullBackup()
    {
        var repo = _unitOfWork.Repository<IBackupRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        (int resultInt, int recoveryId) = repo.ExecuteFullBackup();

        if (resultInt != 0)
        {
            Utilities.Utilities.AgentLog($"Full backup {recoveryId} failed, {resultInt}.");
        }
    }
    public void ExecuteDifferentialBackup()
    {
        var repo = _unitOfWork.Repository<IBackupRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        (int resultInt, int recoveryId) = repo.ExecuteDifferentialBackup();

        if (resultInt != 0)
        {
            Utilities.Utilities.AgentLog($"Differential backup {recoveryId} failed, {resultInt}.");
        }
    }
    public void ExecuteLogBackup()
    {
        var repo = _unitOfWork.Repository<IBackupRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        (int resultInt, int recoveryId) = repo.ExecuteLogBackup();

        if (resultInt != 0)
        {
            Utilities.Utilities.AgentLog($"Log backup {recoveryId} failed, {resultInt}.");
        }
    }
}
