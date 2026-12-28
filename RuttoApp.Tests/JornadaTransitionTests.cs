using Rutto.Models;
using Xunit;

namespace RuttoApp.Tests;

[Collection("JornadaDemo")]
public sealed class JornadaTransitionTests
{
    [Fact]
    public void ReplayOfSameOperationIdDoesNotDuplicateDemoTransition()
    {
        JornadaDemoProvider.Reset();
        var request = new JornadaActionRequest
        {
            OperationId = Guid.NewGuid(),
            Action = JornadaAction.InicioJornada,
            OccurredAt = DateTimeOffset.UtcNow
        };

        var first = JornadaDemoProvider.ApplyRequest(request);
        var replay = JornadaDemoProvider.ApplyRequest(request);

        Assert.Equal("active", first.Assignment?.FlowState);
        Assert.Equal(first.Assignment?.FlowState, replay.Assignment?.FlowState);
        Assert.Single(JornadaDemoProvider.Operations);
        Assert.Equal(request.OperationId, JornadaDemoProvider.Operations[0].OperationId);
    }

    [Fact]
    public async Task ConcurrentReplayOfSameOperationIdRecordsOnlyOneDemoTransition()
    {
        JornadaDemoProvider.Reset();
        var request = new JornadaActionRequest
        {
            OperationId = Guid.NewGuid(),
            Action = JornadaAction.InicioJornada,
            OccurredAt = DateTimeOffset.UtcNow
        };

        var results = await Task.WhenAll(Enumerable.Range(0, 32)
            .Select(_ => Task.Run(() => JornadaDemoProvider.ApplyRequest(request))));

        Assert.All(results, result => Assert.Equal("active", result.Assignment?.FlowState));
        Assert.Single(JornadaDemoProvider.Operations);
        Assert.Equal(request.OperationId, JornadaDemoProvider.Operations[0].OperationId);
    }

    [Fact]
    public void PauseAndWaitDoNotOverlapAndOppositeStateRequiresConfirmation()
    {
        JornadaDemoProvider.Reset();
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioJornada);
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioPausa);
        Assert.Equal("paused", JornadaDemoProvider.Current.Assignment?.FlowState);
        Assert.DoesNotContain(JornadaAction.InicioPausa, JornadaDemoProvider.Current.AllowedActions!);

        var beforeUnconfirmedChange = JornadaDemoProvider.Current;
        Assert.Same(beforeUnconfirmedChange, JornadaDemoProvider.Apply(beforeUnconfirmedChange, JornadaAction.InicioEspera, false));
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioEspera, closePreviousState: true);

        Assert.Equal("waiting", JornadaDemoProvider.Current.Assignment?.FlowState);
        Assert.DoesNotContain(JornadaAction.InicioEspera, JornadaDemoProvider.Current.AllowedActions!);
    }

    [Fact]
    public void FinishWithOpenStateRequiresConfirmationAndReturnsToFinished()
    {
        JornadaDemoProvider.Reset();
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioJornada);
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioPausa);
        var paused = JornadaDemoProvider.Current;

        Assert.Same(paused, JornadaDemoProvider.Apply(paused, JornadaAction.FinJornada, false));

        JornadaDemoProvider.ApplyCurrent(JornadaAction.FinJornada, closePreviousState: true);
        Assert.Equal("finished", JornadaDemoProvider.Current.Assignment?.FlowState);
        Assert.Empty(JornadaDemoProvider.Current.AllowedActions ?? []);
    }

    [Fact]
    public void EndingPauseAndWaitReturnsToActiveJourney()
    {
        JornadaDemoProvider.Reset();
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioJornada);
        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioPausa);
        JornadaDemoProvider.ApplyCurrent(JornadaAction.FinPausa);
        Assert.Equal("active", JornadaDemoProvider.Current.Assignment?.FlowState);

        JornadaDemoProvider.ApplyCurrent(JornadaAction.InicioEspera);
        JornadaDemoProvider.ApplyCurrent(JornadaAction.FinEspera);
        Assert.Equal("active", JornadaDemoProvider.Current.Assignment?.FlowState);
    }
}
