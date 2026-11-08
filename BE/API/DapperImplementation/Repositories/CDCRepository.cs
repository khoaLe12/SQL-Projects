using API.Common;
using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using Dapper;

namespace API.DapperImplementation.Repositories;

internal interface ICDCRepository : ICommonRepository 
{
    int ExecuteCDCScan();
}

internal class CDCRepository : CommonRepository, ICDCRepository
{
    public CDCRepository(AdventureWorks2025Connection connection) : base(connection)
    {
    }

    public int ExecuteCDCScan()
    {
        DynamicParameters parameters = new DynamicParameters();
        ExecuteNonQuery("dbo", Constant.CHANGE_DATA_CAPTURE, ref parameters);
        int resultInt = parameters.Get<int>("@pRet");
        return resultInt;
    }
}