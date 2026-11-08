using API.Common;
using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.DapperImplementation.Exceptions;
using API.Utilities;
using Dapper;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Base.Services;

public interface IBaseService<TRepo> where TRepo : IBaseRepository
{
    ApiResult ExecuteGet(JObject search, string sc_name, string sp_name);
    ApiResult ExecuteInsert(JObject insert, string sc_name, string sp_name);
    ApiResult ExecuteInsertArray(JArray inserts, string sc_name, string sp_name);
    ApiResult ExecuteUpdate(JObject update, string sc_name, string sp_name);
    ApiResult ExecuteDelete(JObject delete, string sc_name, string sp_name);
}

internal abstract class BaseService<TRepo, T> : IBaseService<TRepo> where TRepo : IBaseRepository where T : TRepo
{
    protected IUnitOfWork<TRepo> _unitOfWork { get; private set; }
    protected IParameterBuilder _parameterBuilder { get; private set; }
    protected IResultMapper _resultMapper { get; private set; }

    public BaseService(
        IUnitOfWork<TRepo> unitOfWork,
        IParameterBuilder parameterBuilder,
        IResultMapper resultMapper)
    {
        _unitOfWork = unitOfWork ?? throw new BaseServiceException(11);
        _parameterBuilder = parameterBuilder ?? throw new BaseServiceException(12);
        _resultMapper = resultMapper ?? throw new BaseServiceException(13);
    }

    public ApiResult ExecuteGet(JObject search, string sc_name, string sp_name)
    {
        var repo = _unitOfWork.Repository<T>();
        if (repo is null)
        {
            throw new BaseServiceException(10);
        }

        // Delegate parameter building to specialized service
        DynamicParameters parameters = _parameterBuilder.Build(search);

        // Execute query
        var result = repo.ExecuteQuery(sc_name, sp_name, ref parameters);

        // Delegate result mapping to specialized service
        return _resultMapper.MapQueryResult(result, null);
    }

    public ApiResult ExecuteInsert(JObject insert, string sc_name, string sp_name)
    {
        var repo = _unitOfWork.Repository<T>();
        if (repo is null)
        {
            throw new BaseServiceException(10);
        }

        // Delegate parameter building to specialized service
        DynamicParameters parameters = _parameterBuilder.Build(insert);
        _parameterBuilder.AddReturnParameter(parameters);

        // Execute insert stored procedure
        repo.ExecuteNonQuery(sc_name, sp_name, ref parameters);

        // get insert result
        int resultCode = parameters.Get<int>("@pRet");

        // Delegate result mapping to specialized service
        return _resultMapper.MapInsertResult(insert, resultCode);
    }

    public ApiResult ExecuteInsertArray(JArray inserts, string sc_name, string sp_name)
    {
        var repo = _unitOfWork.Repository<T>();
        if (repo is null)
        {
            throw new BaseServiceException(10);
        }

        _unitOfWork.BeginTrans();

        bool success = true;
        int resultInt = 0;

        List<JObject> results = new List<JObject>();
        foreach (JObject insert in inserts)
        {
            // Delegate parameter building to specialized service
            DynamicParameters parameters = _parameterBuilder.Build(insert);
            _parameterBuilder.AddReturnParameter(parameters);

            // Execute insert stored procedure
            repo.ExecuteNonQuery(sc_name, sp_name, ref parameters);

            // get insert result
            int resultCode = parameters.Get<int>("@pRet");

            if (resultInt != 0)
            {
                _unitOfWork.RollbackTrans();
                success = false;
                break;
            }

            results.Add(insert);
        }

        if (success) _unitOfWork.CommitTrans();

        return _resultMapper.MapBatchInsertResult(new JArray(results), resultInt);
    }

    public ApiResult ExecuteUpdate(JObject update, string sc_name, string sp_name)
    {
        var repo = _unitOfWork.Repository<T>();
        if (repo is null)
        {
            throw new BaseServiceException(10);
        }

        // Delegate parameter building to specialized service
        DynamicParameters parameters = _parameterBuilder.Build(update);
        _parameterBuilder.AddReturnParameter(parameters);

        // Execute update stored procedure
        repo.ExecuteNonQuery(sc_name, sp_name, ref parameters);

        // get update result
        int resultCode = parameters.Get<int>("@pRet");

        // Delegate result mapping to specialized service
        return _resultMapper.MapUpdateResult(resultCode, update);
    }

    public ApiResult ExecuteDelete(JObject delete, string sc_name, string sp_name)
    {
        var repo = _unitOfWork.Repository<T>();
        if (repo is null)
        {
            throw new BaseServiceException(10);
        }

        // Delegate parameter building to specialized service
        DynamicParameters parameters = _parameterBuilder.Build(delete);
        _parameterBuilder.AddReturnParameter(parameters);

        // Execute delete stored procedure
        repo.ExecuteNonQuery(sc_name, sp_name, ref parameters);

        // get delete result
        int resultCode = parameters.Get<int>("@pRet");

        // Delegate result mapping to specialized service
        return _resultMapper.MapDeleteResult(resultCode);
    }
}
