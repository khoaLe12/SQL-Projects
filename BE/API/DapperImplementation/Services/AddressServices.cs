using API.Common;
using API.DapperImplementation.Base.Repository;
using API.DapperImplementation.Base.Services;
using API.DapperImplementation.Common;
using API.DapperImplementation.Exceptions;
using API.DapperImplementation.Repositories;
using API.Models.Entities;
using API.Models.SysEntities;
using API.Utilities;
using Newtonsoft.Json.Linq;

namespace API.DapperImplementation.Services;

public interface IAddressServices: IEntityService<IAddressRepository, Address, AddressKey>
{
    ApiResult ExecuteUpdate(int addressId, JObject data);
    ApiResult ExecuteDelete(int addressId);
}

internal class AddressServices : EntityService<IAddressRepository, Address, AddressKey>, IAddressServices
{
    public AddressServices(ISystemRepository systemRepository, IUnitOfWork<IEntityRepository> unitOfWork, IParameterBuilder parameterBuilder, 
        IResultMapper resultMapper) 
        : base(systemRepository, unitOfWork, parameterBuilder, resultMapper, "ADDRESS_CODE")
    {
    }

    public ApiResult ExecuteUpdate(int addressId, JObject data)
    {
        AddressKey key = new AddressKey(addressId);
        ApiResult apiResult = base.Update(data, key);
        return apiResult;
    }

    public ApiResult ExecuteDelete(int addressId)
    {
        AddressKey key = new AddressKey(addressId);
        ApiResult apiResult = base.Delete(key);
        return apiResult;
    }

    public override ApiResult Delete(AddressKey keys)
    {
        var repo = _unitOfWork.Repository<IAddressRepository>();
        if (repo is null)
        {
            throw new EntityServiceException(10);
        }

        int resultInt = repo.ExecuteDelete(_sysDAOInfo.sp_schema, _sysDAOInfo.sp_del, keys);
        return _resultMapper.MapDeleteResult(resultInt);
    }
}
