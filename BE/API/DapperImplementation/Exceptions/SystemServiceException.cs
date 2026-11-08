namespace API.DapperImplementation.Exceptions;

internal class SystemServiceException : Exception
{
    public int _errorCode { get; }

    public SystemServiceException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public SystemServiceException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public SystemServiceException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}