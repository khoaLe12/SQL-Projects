using System;
using System.Collections.Generic;
using System.Text;

namespace API.Common;

public static class Constant
{
    public const string DB_NAME = "AdventureWorks2025";
    public const string SYSTEM_CONFIGURATION_GET = "asSysConfigurationGet";
    public const string CHANGE_DATA_CAPTURE = "asCDCScan";
    public const string FULL_BACKUP = "asFullBackup";
    public const string DIFFERENTIAL_BACKUP = "asDifferentialBackup";
    public const string LOG_BACKUP = "asLogBackup";
    public const string FULL_BACKUP_GET_LAST = "asFullBackup_GetLast";
    public const string DIFFERENTIAL_BACKUP_GET_LAST = "asDifferentialBackup_GetLast";
    public const string LOG_BACKUP_GET_LAST = "asLogBackup_GetLast";
}
