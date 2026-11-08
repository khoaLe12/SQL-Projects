namespace API.DapperImplementation.Exceptions;

internal class CDCException : Exception
{
    public int _errorCode { get; }

    public CDCException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public CDCException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public CDCException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}