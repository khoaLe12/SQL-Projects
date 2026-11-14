using API.Common;
using API.DapperImplementation.Repositories;
using API.Utilities;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Services;


public interface IStatisticsServices
{
    ApiResult GetLogStatisticsIO(TransactionInformation trans, object obj);
    ApiResult GetLogStatisticsMemory(TransactionInformation trans, object obj);
    ApiResult GetLogStatisticsCPU(TransactionInformation trans, object obj);
}

internal class StatisticsServices : IStatisticsServices
{
    private readonly IStatisticsRepository _statisticsRepository;
    private readonly IResultMapper _resultMapper;

    public StatisticsServices(IStatisticsRepository statisticsRepository, IResultMapper resultMapper)
    {
        _statisticsRepository = statisticsRepository;
        _resultMapper = resultMapper;
    }

    public ApiResult GetLogStatisticsIO(TransactionInformation trans, object obj)
    {
        JObject jObject = JObject.FromObject(obj);
        string procedureName = jObject.Value<string>("ProcedureName") ?? "";
        int threshold = jObject.Value<int>("Threshold");
        DateTime? startDate = jObject.Value<DateTime>("StartDate");
        DateTime? endDate = jObject.Value<DateTime>("EndDate");
        JArray result = JArray.FromObject(_statisticsRepository.GetLogStatisticsIO(trans, procedureName, threshold, startDate, endDate));
        foreach(JObject a1 in result)
        {
            JArray waits = JArray.Parse(a1.Value<string>("waits") ?? "[]");
            a1["waits"] = waits;
        }
        return _resultMapper.MapQueryResult(result, "");
    }

    public ApiResult GetLogStatisticsMemory(TransactionInformation trans, object obj)
    {
        JObject jObject = JObject.FromObject(obj);
        string procedureName = jObject.Value<string>("ProcedureName") ?? "";
        int memoryThreshold = jObject.Value<int>("MemoryThreshold");
        int pagesThreshold = jObject.Value<int>("PagesThreshold");
        DateTime? startDate = jObject.Value<DateTime>("StartDate");
        DateTime? endDate = jObject.Value<DateTime>("EndDate");
        var result = JArray.FromObject(_statisticsRepository.GetLogStatisticsMemory(trans, procedureName, memoryThreshold, pagesThreshold, startDate, endDate));
        foreach (JObject a1 in result)
        {
            JArray waits = JArray.Parse(a1.Value<string>("waits") ?? "[]");
            a1["waits"] = waits;
        }
        return _resultMapper.MapQueryResult(result, "");
    }

    public ApiResult GetLogStatisticsCPU(TransactionInformation trans, object obj)
    {
        JObject jObject = JObject.FromObject(obj);
        string procedureName = jObject.Value<string>("ProcedureName") ?? "";
        int threshold = jObject.Value<int>("Threshold");
        DateTime? startDate = jObject.Value<DateTime>("StartDate");
        DateTime? endDate = jObject.Value<DateTime>("EndDate");
        var result = JArray.FromObject(_statisticsRepository.GetLogStatisticsCPU(trans, procedureName, threshold, startDate, endDate));
        foreach (JObject a1 in result)
        {
            JArray waits = JArray.Parse(a1.Value<string>("waits") ?? "[]");
            a1["waits"] = waits;
        }
        return _resultMapper.MapQueryResult(result, "");
    }
}
