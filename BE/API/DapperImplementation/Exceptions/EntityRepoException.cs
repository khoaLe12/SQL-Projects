namespace API.DapperImplementation.Exceptions;

internal class EntityRepoException : Exception
{
    public int _errorCode { get; }

    public EntityRepoException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public EntityRepoException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public EntityRepoException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}
