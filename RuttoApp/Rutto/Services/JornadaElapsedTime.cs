namespace Rutto.Services;

/// <summary>Formats total elapsed time from journey start through finish, including pauses and waits.</summary>
public static class JornadaElapsedTime
{
    public static string Format(DateTimeOffset? startedAt, DateTimeOffset? finishedAt, DateTimeOffset now)
    {
        if (startedAt is null) return "00:00:00";

        var end = finishedAt ?? now;
        var elapsed = end - startedAt.Value;
        if (elapsed < TimeSpan.Zero) elapsed = TimeSpan.Zero;

        var totalHours = (long)elapsed.TotalHours;
        return $"{totalHours:00}:{elapsed.Minutes:00}:{elapsed.Seconds:00}";
    }
}
