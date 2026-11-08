using API.Common;
using API.Models.SysEntities;
using API.Utilities;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.DataProtection.KeyManagement;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Extensions.Primitives;
using Newtonsoft.Json;
using System.Net;
using System.Security.Claims;
using IKeyManager = API.Utilities.IKeyManager;

namespace API.DapperImplementation.Base.Controller;

public abstract class BaseController : ControllerBase, IActionFilter
{
    private readonly IJwtTokenProvider _jwtTokenProvider;
    private readonly IKeyManager _keyManager;

    protected TransactionInformation Transaction { get; set; } = new TransactionInformation();

    public BaseController(IJwtTokenProvider jwtTokenProvider, IKeyManager keyManager)
    {
        _jwtTokenProvider = jwtTokenProvider;
        _keyManager = keyManager;
    }

    [ApiExplorerSettings(IgnoreApi = true)]
    public void OnActionExecuting(ActionExecutingContext context)
    {
        IHeaderDictionary headers = Request.Headers;
        StringValues apiKeys = headers["Api-Key"];
        StringValues jwtTokens = headers["Authorization"];

        // Manually verify api key and security JWT token
        string? jwtToken = jwtTokens.FirstOrDefault();
        TransactionInformation? transaction = _jwtTokenProvider.VerifySecurityToken(jwtToken?.Replace("Bearer ", "") ?? "");
        if (transaction is null)
        {
            transaction = new TransactionInformation();
            transaction.IsValidJWT = false;
        }
        else
        {
            transaction.IsValidJWT = true;
        }

        transaction.ApiKey = apiKeys.FirstOrDefault() ?? "";
        if (_keyManager.ApiKey == transaction.ApiKey)
        {
            transaction.IsValidKey = true;
        }

        transaction.Request = Request;
        Transaction = transaction;
    }

    [ApiExplorerSettings(IgnoreApi = true)]
    public void OnActionExecuted(ActionExecutedContext context)
    {
    }
}
