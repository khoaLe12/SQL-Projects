namespace API.DapperImplementation.Exceptions;

internal class BackupException : Exception
{
    public int _errorCode { get; }

    public BackupException(int errorCode) : base()
    {
        _errorCode = errorCode;
    }

    public BackupException(string? s, int errorCode) : base(s)
    {
        _errorCode = errorCode;
    }

    public BackupException(string? message, Exception? innerException, int errorCode) : base(message, innerException)
    {
        _errorCode = errorCode;
    }
}