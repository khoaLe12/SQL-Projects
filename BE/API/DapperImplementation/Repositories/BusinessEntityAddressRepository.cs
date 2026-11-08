using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Common;
using API.Models.BaseModel;
using API.Models.Entities;
using API.Utilities;

namespace API.DapperImplementation.Repositories;

internal class BusinessEntityAddressKey : EntityKey
{
    public int BusinessEntityID { get; set; }
    public int AddressID { get; set; }
    public int AddressTypeID { get; set; }
}

internal partial interface IBusinessEntityAddressRepository : IEntityRepository
{
}

internal partial class BusinessEntityAddressRepository : EntityRepository, IBusinessEntityAddressRepository
{
    public BusinessEntityAddressRepository(AdventureWorks2025Connection connection, IParameterBuilder parameterBuilder) : base(connection, parameterBuilder)
    {
    }
}