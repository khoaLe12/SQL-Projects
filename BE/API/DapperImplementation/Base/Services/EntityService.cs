using Dapper;
using Newtonsoft.Json.Linq;
using API.Models.SysEntities;
using API.Common;
using API.DapperImplementation.Base.Repository;
using API.Models.BaseModel;
using System.Dynamic;
using System.Reflection;
using API.DapperImplementation.Exceptions;
using API.Utilities;
using API.DapperImplementation.Repositories;
using API.DapperImplementation.Common;

namespace API.DapperImplementation.Base.Services;

public interface IEntityService <TRepo, T, TKey> : IBaseService<TRepo> where TRepo : IEntityRepository where T : BaseEntity where TKey : EntityKey
{
    ApiResult Get(JObject search);
    ApiResult Insert(JObject insert);
    ApiResult InsertArray(JArray inserts);
    ApiResult Update(JObject update, TKey keys);
    ApiResult Delete(TKey keys);
}

internal abstract class EntityService<TRepo, T, TKey> : BaseService<IEntityRepository, TRepo>, IEntityService<TRepo, T, TKey> where TRepo : IEntityRepository where T : BaseEntity where TKey : EntityKey
{
    protected readonly ISystemRepository _systemRepository;
    protected readonly sysDAOInfo _sysDAOInfo;
    protected readonly SysDictionary _sysDictionary;

    public EntityService(
        ISystemRepository systemRepository, 
        IUnitOfWork<IEntityRepository> unitOfWork,
        IParameterBuilder parameterBuilder, 
        IResultMapper resultMapper,
        string code_name) : base(unitOfWork, parameterBuilder, resultMapper)
    {
        _systemRepository = systemRepository ?? throw new EntityServiceException(14);

        sysDAOInfo? sysDAOInfo = _systemRepository.GetDAOInformation(code_name);
        SysDictionary? sysDictionary = _systemRepository.GetDictionaryInformation(code_name, "", "");
        _sysDAOInfo = sysDAOInfo ?? throw new EntityServiceException(15); ;
        _sysDictionary = sysDictionary ?? throw new EntityServiceException(15);        
    }

    public virtual ApiResult Get(JObject search)
    {
        var result = base.ExecuteGet(search, _sysDAOInfo.sp_schema, _sysDAOInfo.sp_get);
        return result;
    }
    public virtual ApiResult Insert(JObject insert)
    {
        TRepo? repository = _unitOfWork.Repository<TRepo>();
        if (repository is null)
        {
            throw new EntityServiceException(10);
        }

        // Execute insert stored procedure
        int resultCode = repository.ExecuteInsert(_sysDAOInfo.sp_schema, _sysDAOInfo.sp_ins, insert);

        // Extract keys
        var keys = new ExpandoObject() as IDictionary<string, object>;
        PropertyInfo[] keyMaps = typeof(TKey).GetProperties(BindingFlags.Public | BindingFlags.Instance);
        foreach (PropertyInfo property in keyMaps)
        {
            if (insert.TryGetValue(property.Name, out JToken? keyToken) && keyToken is not null)
            {
                keys.Add(property.Name, keyToken.Value<object>() ?? "");
            }
        }

        // Delegate result mapping to specialized service
        return _resultMapper.MapInsertResult(insert, keys, resultCode);
    }
    public virtual ApiResult InsertArray(JArray inserts)
    {
        TRepo? repository = _unitOfWork.Repository<TRepo>();
        if (repository is null)
        {
            throw new EntityServiceException(10);
        }

        _unitOfWork.BeginTrans();

        bool success = true;
        int resultInt = 0;

        List<JObject> results = new List<JObject>();
        foreach (JObject insert in inserts)
        {
            int resultCode = repository.ExecuteInsert(_sysDAOInfo.sp_schema, _sysDAOInfo.sp_ins, insert);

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
    public virtual ApiResult Update(JObject update, TKey keys)
    {
        keys.AttachKeys(ref update);
        var result = base.ExecuteUpdate(update, _sysDAOInfo.sp_schema, _sysDAOInfo.sp_upd);
        return result;
    }
    public virtual ApiResult Delete(TKey keys)
    {
        JObject delete = new JObject();
        keys.AttachKeys(ref delete);
        var result = base.ExecuteDelete(delete, _sysDAOInfo.sp_schema, _sysDAOInfo.sp_del);
        return result;
    }
}