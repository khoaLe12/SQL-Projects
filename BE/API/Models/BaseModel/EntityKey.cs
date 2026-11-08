using Dapper;
using Newtonsoft.Json.Linq;
using System.Reflection;

namespace API.Models.BaseModel;

public class EntityKey
{
    public EntityKey() { }
    public virtual void AttachKeys(ref DynamicParameters parameters)
    {
        List<string> paramNames = parameters.ParameterNames.ToList();
        PropertyInfo[] props = this.GetType().GetProperties(BindingFlags.Public | BindingFlags.Instance);
        foreach (PropertyInfo prop in props)
        {
            string name = prop.Name;
            object value = prop.GetValue(this) ?? "";
            if (!paramNames.Contains(name))
            {
                parameters.Add(name, value);
            }
        }
    }

    public virtual void AttachKeys(ref JObject jObject)
    {
        PropertyInfo[] props = this.GetType().GetProperties(BindingFlags.Public | BindingFlags.Instance);
        foreach (PropertyInfo prop in props)
        {
            string name = prop.Name;
            object value = prop.GetValue(this) ?? "";
            if (!jObject.ContainsKey(name))
            {
                jObject.Add(name, JToken.FromObject(value));
            }
        }
    }
}