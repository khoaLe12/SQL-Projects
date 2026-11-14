using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.DapperImplementation.Exceptions;
using API.DapperImplementation.Repositories;
using API.EFCoreImplementation;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Services;

internal interface ICDCServices
{
    void ExecuteCDCScan();
}

internal class CDCServices : ICDCServices
{
    private readonly IUnitOfWork<ICommonRepository> _unitOfWork;

    public CDCServices(IUnitOfWork<ICommonRepository> unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    public void ExecuteCDCScan()
    {
        var repo = _unitOfWork.Repository<ICDCRepository>();
        if (repo is null)
        {
            throw new BackupException(10);
        }

        int resultInt = repo.ExecuteCDCScan();
        if (resultInt != 0)
        {
            Utilities.Utilities.AgentLog($"CDC Scan failed, {resultInt}.");
        }
    }
}
