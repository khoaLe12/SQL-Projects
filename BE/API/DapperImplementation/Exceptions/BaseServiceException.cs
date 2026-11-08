namespace API.DapperImplementation.Exceptions;

internal class BaseServiceException : Exception
{
    public int _errorCode { get; }

    public BaseServiceException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public BaseServiceException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public BaseServiceException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}