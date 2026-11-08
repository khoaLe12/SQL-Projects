using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;

namespace API.Utilities;

public static class JsonUtils
{
    public static LowecaseContractResolver LOWERCASE_CONTRACT_RESOLVER = new LowecaseContractResolver();

    public static UppercaseContractResolver UPPERCASE_CONTRACT_RESOLVER = new UppercaseContractResolver();

    public static SnakecaseContractResolver SNAKECASE_CONTRACT_RESOLVER = new SnakecaseContractResolver();

    public static T? Deserialize<T>(string s, IContractResolver? contractResolver) where T : class
    {
        JsonSerializerSettings jsonSettings = new JsonSerializerSettings();

        if (contractResolver is null) contractResolver = SNAKECASE_CONTRACT_RESOLVER;
        jsonSettings.ContractResolver = contractResolver;

        return JsonConvert.DeserializeObject<T>(s, jsonSettings);
    }
}

public class LowecaseContractResolver : DefaultContractResolver
{
    public override JsonContract ResolveContract(Type objectType)
    {
        JsonContract contract = base.CreateContract(objectType);
        return contract;
    }

    protected override string ResolvePropertyName(string propertyName)
    {
        return propertyName.ToLowerInvariant();
    }
}

public class UppercaseContractResolver : DefaultContractResolver
{
    protected override string ResolvePropertyName(string propertyName)
    {
        return propertyName.ToUpperInvariant();
    }
}

public class SnakecaseContractResolver : DefaultContractResolver
{
    public SnakecaseContractResolver() : base()
    {
        this.NamingStrategy = new Newtonsoft.Json.Serialization.SnakeCaseNamingStrategy
        {
            ProcessDictionaryKeys = true,
            OverrideSpecifiedNames = true
        };
    }
}