using Rutto.Models;
using Xunit;

namespace RuttoApp.Tests;

[Collection("JornadaDemo")]
public sealed class JornadaDemoProviderTests
{
    [Fact]
    public void AssignedDemo_UsesSyntheticAssignedJourneyAndOnlyStartAction()
    {
        var context = JornadaDemoProvider.CreateAssignedPending();

        Assert.Equal("Juan Pérez", context.User?.Name);
        Assert.Equal("Empresa Demo", context.Company?.Name);
        Assert.Equal("TR-025", context.Assignment?.Unit?.Label);
        Assert.Equal("Abierta", context.Assignment?.JornadaState);
        Assert.Equal("Programado", context.Assignment?.TripState);
        Assert.Equal(new[] { JornadaAction.InicioJornada }, context.AllowedActions);
        Assert.Contains("demostración", JornadaDemoProvider.DemoLabel, StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public void NoAssignmentDemo_HasNullAssignmentAndNoActions()
    {
        var context = JornadaDemoProvider.CreateWithoutAssignment();

        Assert.Null(context.Assignment);
        Assert.Empty(context.AllowedActions ?? []);
    }

    [Fact]
    public void StartChangesOnlyTheLocalDemoContextToActive()
    {
        var assigned = JornadaDemoProvider.CreateAssignedPending();

        var active = JornadaDemoProvider.Start(assigned);

        Assert.Equal("active", active.Assignment?.FlowState);
        Assert.NotNull(active.Assignment?.StartedAt);
        Assert.Contains(JornadaAction.FinJornada, active.AllowedActions!);
        Assert.DoesNotContain(JornadaAction.InicioJornada, active.AllowedActions!);
        Assert.Equal("assigned", assigned.Assignment?.FlowState);
    }

    [Fact]
    public void DemoSessionPersistsTheLocalStateUntilAFreshSessionResetsIt()
    {
        JornadaDemoProvider.Reset();
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioJornada);
        Assert.Equal("active", JornadaDemoProvider.Current.Assignment?.FlowState);

        JornadaDemoProvider.Reset();

        Assert.Equal("assigned", JornadaDemoProvider.Current.Assignment?.FlowState);
    }

    [Fact]
    public void DemoIncidentCountRefreshPreservesTheCurrentJourneyState()
    {
        JornadaDemoProvider.Reset();
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioJornada);

        JornadaDemoProvider.RefreshIncidentCount(2);

        Assert.Equal("active", JornadaDemoProvider.Current.Assignment?.FlowState);
        Assert.Equal(2, JornadaDemoProvider.Current.IncidentCount);
        Assert.Contains(JornadaAction.FinJornada, JornadaDemoProvider.Current.AllowedActions!);
    }

}
