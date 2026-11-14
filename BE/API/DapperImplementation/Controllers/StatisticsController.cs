using API.Common;
using API.DapperImplementation.Base.Controller;
using API.DapperImplementation.Services;
using API.Utilities;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Controllers;

[Route("api/[controller]")]
[ApiController]
public class StatisticsController : BaseController
{
    private readonly IStatisticsServices _statisticsServices;
    private readonly IResponseBuilder _responseBuilder;

    public StatisticsController(IStatisticsServices statisticsServices, IResponseBuilder responseBuilder, IJwtTokenProvider jwtTokenProvider, IKeyManager keyManager) : base(jwtTokenProvider, keyManager)
    {
        _statisticsServices = statisticsServices;
        _responseBuilder = responseBuilder;
    }

    [Route("iostatistics")]
    [HttpPost]
    public IActionResult ExecuteGetIOStatistics([FromBody] object obj)
    {
        try
        {
            ApiResult apiResult = _statisticsServices.GetLogStatisticsIO(Transaction, obj);
            return _responseBuilder.ToJsonResult(apiResult);
        }
        catch (Exception ex)
        {
            return _responseBuilder.HandleException(ex);
        }
    }

    [Route("memorystatistics")]
    [HttpPost]
    public IActionResult ExecuteGetMemoryStatistics([FromBody] object obj)
    {
        try
        {
            ApiResult apiResult = _statisticsServices.GetLogStatisticsMemory(Transaction, obj);
            return _responseBuilder.ToJsonResult(apiResult);
        }
        catch (Exception ex)
        {
            return _responseBuilder.HandleException(ex);
        }
    }

    [Route("cpustatistics")]
    [HttpPost]
    public IActionResult ExecuteGetCPUStatistics([FromBody] object obj)
    {
        try
        {
            ApiResult apiResult = _statisticsServices.GetLogStatisticsCPU(Transaction, obj);
            return _responseBuilder.ToJsonResult(apiResult);
        }
        catch (Exception ex)
        {
            return _responseBuilder.HandleException(ex);
        }
    }
}
