using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.DapperImplementation.Exceptions;
using API.DapperImplementation.Repositories;
using API.Models.SysEntities;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Services;

internal interface ISystemServices
{
    SysDictionary? GetDictionaryInformation(string code_name, string schema_name, string table_name);
    sysDAOInfo? GetDAOInformation(string code_name);
    JObject? GetSystemConfigurations();
}

internal class SystemServices : ISystemServices
{
    private readonly IUnitOfWork<ICommonRepository> _unitOfwork;

    public SystemServices(IUnitOfWork<ICommonRepository> unitOfwork)
    {
        _unitOfwork = unitOfwork;
    }

    public SysDictionary? GetDictionaryInformation(string code_name, string schema_name, string table_name)
    {
        var repo = _unitOfwork.Repository<ISystemRepository>();
        if (repo is null)
        {
            throw new SystemServiceException(10);
        }
        return repo.GetDictionaryInformation(code_name, schema_name, table_name);
    }
    public sysDAOInfo? GetDAOInformation(string code_name)
    {
        var repo = _unitOfwork.Repository<ISystemRepository>();
        if (repo is null)
        {
            throw new SystemServiceException(10);
        }
        return repo.GetDAOInformation(code_name);
    }

    public JObject? GetSystemConfigurations()
    {
        var repo = _unitOfwork.Repository<ISystemRepository>();
        if (repo is null)
        {
            throw new SystemServiceException(10);
        }

        var configurations = repo.GetSystemConfigurations();

        return configurations is not null ? JObject.FromObject(configurations) : null;
    }
}
