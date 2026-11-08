using Dapper;
using Newtonsoft.Json.Linq;

namespace API.Utilities;


public interface IParameterBuilder
{
    DynamicParameters Build(JObject jsonObject);

    List<DynamicParameters> BuildArray(JArray jsonArray);

    void AddReturnParameter(DynamicParameters parameters, string parameterName = "@pRet");
}

public class ParameterBuilder : IParameterBuilder
{
    public DynamicParameters Build(JObject jsonObject)
    {
        if (jsonObject == null)
        {
            return new DynamicParameters();
        }

        var parameters = new DynamicParameters();

        foreach (var property in jsonObject.Properties())
        {
            var value = ConvertValue(property);
            parameters.Add(property.Name, value);
        }

        return parameters;
    }

    public List<DynamicParameters> BuildArray(JArray jsonArray)
    {
        if (jsonArray == null || jsonArray.Count == 0)
        {
            return new List<DynamicParameters>();
        }

        var parametersList = new List<DynamicParameters>();

        foreach (var item in jsonArray)
        {
            if (item is JObject jObject)
            {
                parametersList.Add(Build(jObject));
            }
        }

        return parametersList;
    }

    public void AddReturnParameter(DynamicParameters parameters, string parameterName = "@pRet")
    {
        if (parameters == null)
        {
            throw new ArgumentNullException(nameof(parameters));
        }

        parameters.Add(parameterName, dbType: System.Data.DbType.Int32, direction: System.Data.ParameterDirection.Output);
    }

    private static object? ConvertValue(JProperty property)
    {
        return property.Type switch
        {
            JTokenType.Date => property.Value.Value<DateTime>(),
            JTokenType.Integer => property.Value.Value<int>(),
            JTokenType.Float => property.Value.Value<decimal>(),
            JTokenType.Boolean => property.Value.Value<bool>(),
            JTokenType.Null => null,
            _ => property.Value.ToString()
        };
    }
}
