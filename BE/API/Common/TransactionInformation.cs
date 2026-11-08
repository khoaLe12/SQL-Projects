using API.Models.SysEntities;
using Newtonsoft.Json;
using System.Security.Claims;

namespace API.Common;

public class TransactionInformation
{
    public bool IsValidJWT { get; set; } = false;
    public bool IsValidKey { get; set; } = false;
    public HttpRequest? Request { get; set; } = null;
    public string TransactionId { get; set; } = string.Empty;
    public string User_name { get; set; } = string.Empty;
    public string User_id { get; set; } = string.Empty;
    public string ApiKey { get; set; } = string.Empty;
    public DateTime ExpireAt { get; set; }
    public string JWTToken { get; set; } = string.Empty;
    public List<string> Roles { get; set; } = new List<string>();
    public List<Claim> Claims { get; set; } = new List<Claim>();
    public List<sysUserPrivilege> sysUserPrivileges { get; set; } = new List<sysUserPrivilege>();

    public override string ToString()
    {
        return JsonConvert.SerializeObject(new
        {
            IsValidJWT = IsValidJWT,
            IsValidKey = IsValidKey,
            TransactionId = TransactionId,
            User_name = User_name,
            User_id = User_id,
            ApiKey = ApiKey,
            JWTToken = JWTToken,
            ExpireAt = ExpireAt.ToString("yyyy-MM-dd HH:mm:ss"),
            Roles = Roles,
            SysUserPrivileges = sysUserPrivileges.Select(p => new
            {
                Module = p.Scope,
                Action_code = p.Action_code
            })
        });
    }

    public object ToObject()
    {
        return new
        {
            IsValidJWT = IsValidJWT,
            IsValidKey = IsValidKey,
            TransactionId = TransactionId,
            User_name = User_name,
            User_id = User_id,
            ApiKey = ApiKey,
            JWTToken = JWTToken,
            ExpireAt = ExpireAt.ToString("yyyy-MM-dd HH:mm:ss"),
            Roles = Roles,
            SysUserPrivileges = sysUserPrivileges.Select(p => new
            {
                Module = p.Scope,
                Action_code = p.Action_code
            })
        };
    }
}
