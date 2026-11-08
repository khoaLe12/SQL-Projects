using API.Models.BaseModel;

namespace API.Models.SysEntities;

public class SysStatistics : SysEntity
{
    public string procedure_name { get; set; }
    public string @params { get; set; }
    public int cpu_time_ms { get; set; }
    public int memory_usage_pages { get; set; }
    public int total_scheduled_time_ms { get; set; }
    public int total_elapsed_time_ms { get; set; }
    public int reads { get; set; }
    public int writes { get; set; }
    public int logical_reads { get; set; }
    public string wait_descriptions { get; set; }
    public string waits_statistics { get; set; }
    public DateTime time_stamp { get; set; }

    public SysStatistics(string id, string procedure_name, string @params, int cpu_time_ms, int memory_usage_pages, int total_scheduled_time_ms, int total_elapsed_time_ms, int reads, int writes, int logical_reads, string wait_descriptions, DateTime time_stamp, string waits_statistics) : base(id)
    {
        this.procedure_name = procedure_name;
        this.@params = @params;
        this.cpu_time_ms = cpu_time_ms;
        this.memory_usage_pages = memory_usage_pages;
        this.total_scheduled_time_ms = total_scheduled_time_ms;
        this.total_elapsed_time_ms = total_elapsed_time_ms;
        this.reads = reads;
        this.writes = writes;
        this.logical_reads = logical_reads;
        this.wait_descriptions = wait_descriptions;
        this.time_stamp = time_stamp;
        this.waits_statistics = waits_statistics;
    }

    public SysStatistics() : base("") { }
}

public class WaitType
{
    public WaitType(string wait_type, int waiting_tasks_count, int wait_time_ms)
    {
        Wait_type = wait_type;
        Waiting_tasks_count = waiting_tasks_count;
        Wait_time_ms = wait_time_ms;
    }

    public string Wait_type { get; set; }
    public int Waiting_tasks_count { get; set; }
    public int Wait_time_ms { get; set; }


}
