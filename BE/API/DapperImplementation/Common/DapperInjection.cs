using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Repositories;
using API.DapperImplementation.Services;
using API.Models;
using API.Models.BaseModel;
using API.Common;
using System.Reflection;
using API.DapperImplementation.Common;

namespace API.DependencyInjection;

public static partial class DependencyInjection
{
    public static IServiceCollection AddDapperDependencies(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddScoped<AdventureWorks2025Connection>(provider =>
        {
            var configurationService = provider.GetService<Configurations>();
            return new AdventureWorks2025Connection(configuration.GetConnectionString("MsSQLConnectionADONet") ?? throw new ArgumentException("Connection string not found"), configurationService ?? new Configurations());
        });
        services.AddScoped<AdventureWorks2025BackupConnection>(provider =>
        {
            var configurationService = provider.GetService<Configurations>();
            return new AdventureWorks2025BackupConnection(configuration.GetConnectionString("BackupMsSQLConnection") ?? throw new ArgumentException("Connection string not found"), configurationService ?? new Configurations());
        });

        services.AddScoped<IUnitOfWork<IBaseRepository>, UnitOfWork<IBaseRepository>>();
        services.AddScoped<IUnitOfWork<ICommonRepository>, UnitOfWork<ICommonRepository>>();
        services.AddScoped<IUnitOfWork<IEntityRepository>, UnitOfWork<IEntityRepository>>();

        services.AddScoped<IBackupRepository, BackupRepository>();
        services.AddScoped<IBackupService, BackupService>();

        services.AddScoped<ICDCRepository, CDCRepository>();
        services.AddScoped<ICDCService, CDCService>();

        services.AddScoped<ISystemRepository, SystemRepository>();
        services.AddScoped<ISystemService, SystemService>();

        services.AddScoped<IStatisticsRepository, StatisticsRepository>();

        services.AddScoped<IHomeRepository, HomeRepository>();
        services.AddScoped<IHomeServices, HomeServices>();

        services.AddScoped<IAddressRepository, AddressRepository>();
        services.AddScoped<IAddressServices, AddressServices>();

        services.AddScoped<IBusinessEntityAddressRepository, BusinessEntityAddressRepository>();

        return services;
    }
}
