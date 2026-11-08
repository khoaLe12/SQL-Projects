using API.Common;
using API.DapperImplementation.Base.Controller;
using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using Dapper;
using System.Data;
using System.Xml.Linq;

namespace API.DapperImplementation.Repositories;

internal partial interface IStatisticsRepository : ICommonRepository
{
    IEnumerable<dynamic> GetLogStatisticsIO(TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 15, DateTime? startDate = null, DateTime? endDate = null);
    public IEnumerable<dynamic> GetLogStatisticsMemory(TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 10, DateTime? startDate = null, DateTime? endDate = null);
    IEnumerable<dynamic> GetLogStatisticsCPU(TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 100, DateTime? startDate = null, DateTime? endDate = null);
}

internal class StatisticsRepository : CommonRepository, IStatisticsRepository
{
    public StatisticsRepository(AdventureWorks2025Connection connection) : base(connection)
    {
    }

    public IEnumerable<dynamic> GetLogStatisticsIO (TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 15, DateTime? startDate = null, DateTime? endDate = null)
    {
        string scName = "dbo";
        string spName = "asLogStatisticsIOGet";
        DynamicParameters dynamicParameters = new DynamicParameters();
        dynamicParameters.Add("@pProcedureName", procedureName, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("@pThreshold", threshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pStartDate", startDate, DbType.DateTime, ParameterDirection.Input);
        dynamicParameters.Add("@pEndDate", endDate, DbType.DateTime, ParameterDirection.Input);
        return base.ExecuteQuery(scName, spName, ref dynamicParameters);
    }

    public IEnumerable<dynamic> GetLogStatisticsMemory (TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 10, DateTime? startDate = null, DateTime? endDate = null)
    {
        string scName = "dbo";
        string spName = "asLogStatisticsMemory";
        DynamicParameters dynamicParameters = new DynamicParameters();
        dynamicParameters.Add("@pProcedureName", procedureName, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("@pThreshold", threshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pStartDate", startDate, DbType.DateTime, ParameterDirection.Input);
        dynamicParameters.Add("@pEndDate", endDate, DbType.DateTime, ParameterDirection.Input);
        return base.ExecuteQuery(scName, spName, ref dynamicParameters);
    }

    public IEnumerable<dynamic> GetLogStatisticsCPU(TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 100, DateTime? startDate = null, DateTime? endDate = null)
    {
        string scName = "dbo";
        string spName = "asLogStatisticsCPU";
        DynamicParameters dynamicParameters = new DynamicParameters();
        dynamicParameters.Add("@pProcedureName", procedureName, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("@pThreshold", threshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("@pStartDate", startDate, DbType.DateTime, ParameterDirection.Input);
        dynamicParameters.Add("@pEndDate", endDate, DbType.DateTime, ParameterDirection.Input);
        return base.ExecuteQuery(scName, spName, ref dynamicParameters);
    }
}
