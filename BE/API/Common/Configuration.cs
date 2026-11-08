namespace API.Common;

public class Configurations
{
    private bool _logStatistics;

    public Configurations()
    {
        _logStatistics = true;
    }

    public void SetLogStatistics(bool logStatistics)
    {
        _logStatistics = logStatistics;
    }

    public bool LOG_STATISTICS => _logStatistics;
}
