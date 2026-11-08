namespace API.DapperImplementation.Exceptions;

internal class AdventureWorks2025ConnectionException : Exception
{
    public int _errorCode { get; }

    public AdventureWorks2025ConnectionException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public AdventureWorks2025ConnectionException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public AdventureWorks2025ConnectionException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}