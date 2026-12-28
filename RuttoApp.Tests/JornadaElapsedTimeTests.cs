using Rutto.Services;
using Xunit;

namespace RuttoApp.Tests;

public sealed class JornadaElapsedTimeTests
{
    [Fact]
    public void ActiveJourneyShowsElapsedTimeFromStart()
    {
        var startedAt = new DateTimeOffset(2026, 12, 26, 8, 0, 0, TimeSpan.Zero);
        var now = startedAt.AddHours(2).AddMinutes(3).AddSeconds(4);

        Assert.Equal("02:03:04", JornadaElapsedTime.Format(startedAt, null, now));
    }

    [Fact]
    public void FinishedJourneyFreezesAtFinishedAtAndIncludesAllElapsedTime()
    {
        var startedAt = new DateTimeOffset(2026, 12, 26, 8, 0, 0, TimeSpan.Zero);
        var finishedAt = startedAt.AddHours(4).AddMinutes(15).AddSeconds(9);
        var later = finishedAt.AddHours(3);

        Assert.Equal("04:15:09", JornadaElapsedTime.Format(startedAt, finishedAt, later));
    }

    [Fact]
    public void TotalHoursDoNotWrapAfterOneDay()
    {
        var startedAt = new DateTimeOffset(2026, 12, 25, 0, 0, 0, TimeSpan.Zero);

        Assert.Equal("27:00:00", JornadaElapsedTime.Format(startedAt, null, startedAt.AddHours(27)));
    }

    [Fact]
    public void MissingStartOrFutureStartClampsToZero()
    {
        var now = new DateTimeOffset(2026, 12, 26, 8, 0, 0, TimeSpan.Zero);

        Assert.Equal("00:00:00", JornadaElapsedTime.Format(null, null, now));
        Assert.Equal("00:00:00", JornadaElapsedTime.Format(now.AddMinutes(1), null, now));
    }
}
