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
    IEnumerable<dynamic> GetLogStatisticsMemory(TransactionInformation trans, string procedureName = "dbo.asAddressGet", int memoryThreshold = 5, int pagesThreshold = 15, DateTime? startDate = null, DateTime? endDate = null);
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
        dynamicParameters.Add("ProcedureName", procedureName, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("Threshold", threshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("StartDate", startDate, DbType.DateTime, ParameterDirection.Input);
        dynamicParameters.Add("EndDate", endDate, DbType.DateTime, ParameterDirection.Input);
        return base.ExecuteQuery(scName, spName, ref dynamicParameters, false);
    }

    public IEnumerable<dynamic> GetLogStatisticsMemory (TransactionInformation trans, string procedureName = "dbo.asAddressGet", int memoryThreshold = 5, int pagesThreshold = 15, DateTime? startDate = null, DateTime? endDate = null)
    {
        string scName = "dbo";
        string spName = "asLogStatisticsMemoryGet";
        DynamicParameters dynamicParameters = new DynamicParameters();
        dynamicParameters.Add("ProcedureName", procedureName, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("MemoryThreshold", memoryThreshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("PagesThreshold", pagesThreshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("StartDate", startDate, DbType.DateTime, ParameterDirection.Input);
        dynamicParameters.Add("EndDate", endDate, DbType.DateTime, ParameterDirection.Input);
        return base.ExecuteQuery(scName, spName, ref dynamicParameters, false);
    }

    public IEnumerable<dynamic> GetLogStatisticsCPU(TransactionInformation trans, string procedureName = "dbo.asAddressGet", int threshold = 100, DateTime? startDate = null, DateTime? endDate = null)
    {
        string scName = "dbo";
        string spName = "asLogStatisticsCPUGet";
        DynamicParameters dynamicParameters = new DynamicParameters();
        dynamicParameters.Add("ProcedureName", procedureName, DbType.String, ParameterDirection.Input);
        dynamicParameters.Add("Threshold", threshold, DbType.Int32, ParameterDirection.Input);
        dynamicParameters.Add("StartDate", startDate, DbType.DateTime, ParameterDirection.Input);
        dynamicParameters.Add("EndDate", endDate, DbType.DateTime, ParameterDirection.Input);
        return base.ExecuteQuery(scName, spName, ref dynamicParameters, false);
    }
}
