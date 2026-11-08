using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.Models.BaseModel;
using API.Models.Entities;
using API.Utilities;
using Dapper;

namespace API.DapperImplementation.Repositories;

public partial interface IAddressRepository : IEntityRepository
{
    int ExecuteDelete(string sc_name, string sp_name, AddressKey keys);
}

internal partial class AddressRepository : EntityRepository, IAddressRepository
{
    public AddressRepository(AdventureWorks2025Connection connection, IParameterBuilder parameterBuilder) : base(connection, parameterBuilder)
    {
    }

    public int ExecuteDelete(string sc_name, string sp_name, AddressKey keys)
    {
        // Implement soft delete here to replace hard delete
        // ...

        return base.ExecuteDelete(sc_name, sp_name, keys);
    }
}
