using API.DapperImplementation.Common;
using API.Models.BaseModel;
using API.Models.SysEntities;
using API.Utilities;
using Dapper;
using Newtonsoft.Json.Linq;
using System.Reflection;

namespace API.DapperImplementation.Base.Repository;

public interface IEntityRepository: IBaseRepository
{
    IEnumerable<T> QueryEntities<T>(string sc_name, string sp_name, JObject search) where T : BaseEntity;
    IEnumerable<dynamic> ExecuteGet(string sc_name, string sp_name, JObject search);
    int ExecuteInsert(string sc_name, string sp_name, JObject data);
    int ExecuteUpdate<TKey>(string sc_name, string sp_name, TKey keys, JObject data) where TKey : EntityKey;
    int ExecuteDelete<TKey>(string sc_name, string sp_name, TKey keys) where TKey : EntityKey;
}

internal abstract class EntityRepository : BaseRepository, IEntityRepository
{
    protected readonly IParameterBuilder _parameterBuilder;

    public EntityRepository(
        AdventureWorks2025Connection connection, 
        IParameterBuilder parameterBuilder) : base(connection) 
    {
        _parameterBuilder = parameterBuilder;
    }



    public virtual IEnumerable<T> QueryEntities<T>(string sc_name, string sp_name, JObject search) where T : BaseEntity
    {
        DynamicParameters parameters = _parameterBuilder.Build(search);
        var result = this.QueryEntities<T>(sc_name, sp_name, ref parameters);
        return result;
    }

    public virtual IEnumerable<dynamic> ExecuteGet(string sc_name, string sp_name, JObject search)
    {
        DynamicParameters parameters = _parameterBuilder.Build(search);
        var result = this.ExecuteGet(sc_name, sp_name, ref parameters);
        return result;
    }

    public virtual int ExecuteInsert(string sc_name, string sp_name, JObject data)
    {
        DynamicParameters parameters = _parameterBuilder.Build(data);

        dynamic? result = base.ExecuteQuerySingle(sc_name, sp_name, ref parameters);
        if (result is not null)
        {
            IDictionary<string, object> resultMap = (IDictionary<string, object>)result;
            foreach(KeyValuePair<string, object> item in resultMap)
            {
                data[item.Key] = JToken.FromObject(item.Value);
            }
        }

        return parameters.Get<int>("@pRet");
    }

    public virtual int ExecuteUpdate<TKey>(string sc_name, string sp_name, TKey keys, JObject data) where TKey : EntityKey
    {
        DynamicParameters parameters = _parameterBuilder.Build(data);
        int resultInt = this.ExecuteUpdate(sc_name, sp_name, null, ref parameters);
        return resultInt;
    }

    public virtual int ExecuteDelete<TKey>(string sc_name, string sp_name, TKey keys) where TKey : EntityKey
    {
        DynamicParameters parameters = new DynamicParameters();
        keys.AttachKeys(ref parameters);

        int resultInt = ExecuteDelete(sc_name, sp_name, ref parameters);
        return parameters.Get<int>("@pRet");
    }



    protected IEnumerable<T> QueryEntities<T>(string sc_name, string sp_name, ref DynamicParameters parameters) where T : BaseEntity
    {
        var result = base.ExecuteQuery<T>(sc_name, sp_name, ref parameters);
        return result;
    }

    protected IEnumerable<dynamic> ExecuteGet(string sc_name, string sp_name, ref DynamicParameters parameters)
    {
        var result = base.ExecuteQuery(sc_name, sp_name, ref parameters);
        return result;
    }

    protected int ExecuteInsert(string sc_name, string sp_name, ref DynamicParameters parameters)
    {
        base.ExecuteNonQuery(sc_name, sp_name, ref parameters);
        return parameters.Get<int>("@pRet");
    }

    protected int ExecuteUpdate(string sc_name, string sp_name, EntityKey? keys, ref DynamicParameters parameters)
    {
        if (keys is not null)
        {
            keys.AttachKeys(ref parameters);
        }
        base.ExecuteNonQuery(sc_name, sp_name, ref parameters);
        return parameters.Get<int>("@pRet");
    }

    protected int ExecuteDelete(string sc_name, string sp_name, ref DynamicParameters parameters)
    {
        base.ExecuteNonQuery(sc_name, sp_name, ref parameters);
        return parameters.Get<int>("@pRet");
    }
}