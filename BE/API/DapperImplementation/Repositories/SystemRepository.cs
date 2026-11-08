using API.Common;
using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.Models.SysEntities;
using Dapper;

namespace API.DapperImplementation.Repositories;

internal interface ISystemRepository : ICommonRepository
{
    SysDictionary? GetDictionaryInformation(string code_name, string schema_name, string table_name);
    sysDAOInfo? GetDAOInformation(string code_name);
    dynamic? GetSystemConfigurations(); 
}

internal class SystemRepository : CommonRepository, ISystemRepository
{
    public SystemRepository(AdventureWorks2025Connection connection) : base(connection) { }


    // Hard code system table query in purpose of showing all available system tables
    public SysDictionary? GetDictionaryInformation(string code_name, string schema_name, string table_name)
    {
        string sp_name = "asSysDictionaryGet";
        DynamicParameters parameters = new DynamicParameters();
        parameters.Add("code_name", code_name);
        parameters.Add("schema_name", schema_name);
        parameters.Add("table_name", table_name);
        var result = QuerySingleSystemTable<SysDictionary>(sp_name, parameters);
        return result;
    }

    public sysDAOInfo? GetDAOInformation(string code_name)
    {
        string sp_name = "asSysDAOInfoGet";
        DynamicParameters parameters = new DynamicParameters();
        parameters.Add("code_name", code_name);
        var result = QuerySingleSystemTable<sysDAOInfo>(sp_name, parameters);
        return result;
    }

    public dynamic? GetSystemConfigurations()
    {
        DynamicParameters parameters = new DynamicParameters();
        return ExecuteQuerySingle("dbo", Constant.SYSTEM_CONFIGURATION_GET, ref parameters);
    }
}
