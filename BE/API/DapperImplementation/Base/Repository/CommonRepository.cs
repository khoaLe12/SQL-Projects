using API.DapperImplementation.Common;
using Dapper;

namespace API.DapperImplementation.Base.Repository;

internal interface ICommonRepository : IBaseRepository
{
    new dynamic? ExecuteQuerySingle(string scName, string spName, ref DynamicParameters dynamicParameters);
    new void ExecuteNonQuery(string scName, string spName, ref DynamicParameters dynamicParameters);
}

internal abstract class CommonRepository : BaseRepository, ICommonRepository
{
    public CommonRepository(IConnection connection) : base(connection)
    {
    }

    public new dynamic? ExecuteQuerySingle(string scName, string spName, ref DynamicParameters dynamicParameters)
    {
        return base.ExecuteQuerySingle(scName, spName, ref dynamicParameters);
    }

    public new void ExecuteNonQuery(string scName, string spName, ref DynamicParameters dynamicParameters)
    {
        base.ExecuteNonQuery(scName, spName, ref dynamicParameters);
    }
}
