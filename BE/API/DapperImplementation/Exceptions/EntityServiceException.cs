namespace API.DapperImplementation.Exceptions;

internal class EntityServiceException : Exception
{
    public int _errorCode { get; }

    public EntityServiceException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public EntityServiceException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public EntityServiceException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}
