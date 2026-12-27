using System.Security.Cryptography;
using Rutto.Models;
using Rutto.Services;
using Xunit;

namespace RuttoApp.Tests;

[Collection("JornadaDemo")]
public sealed class JornadaDemoWorkflowServiceTests
{
    [Fact]
    public async Task DemoActionIsEnqueuedAndAppliedToLocalState()
    {
        JornadaDemoProvider.Reset();
        await using var fixture = await WorkflowFixture.CreateAsync();

        var snapshot = await fixture.Workflow.ApplyActionAsync(JornadaAction.InicioJornada);
        var pending = await fixture.Store.ReadPendingAsync(JornadaDemoWorkflowService.ScopeId);

        Assert.Equal(1, snapshot.PendingCount);
        Assert.Equal("active", JornadaDemoProvider.Current.Assignment?.FlowState);
        Assert.Single(pending);
        Assert.Equal(JornadaAction.InicioJornada, pending[0].Request.Action);
        Assert.Contains("sin envío al API", snapshot.Notice, StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public async Task ReturningFromIncidentDemoRefreshesCountAndPreservesQueuedJourneyAction()
    {
        JornadaDemoProvider.Reset();
        await using var fixture = await WorkflowFixture.CreateAsync();
        await fixture.Workflow.ApplyActionAsync(JornadaAction.InicioJornada);

        var snapshot = await fixture.Workflow.RefreshAfterIncidentReturnAsync(2);

        Assert.Equal(2, JornadaDemoProvider.Current.IncidentCount);
        Assert.Equal("active", JornadaDemoProvider.Current.Assignment?.FlowState);
        Assert.Equal(1, snapshot.PendingCount);
        Assert.Single(await fixture.Store.ReadPendingAsync(JornadaDemoWorkflowService.ScopeId));
    }

    [Fact]
    public async Task SyntheticConflictAndRetryKeepTheOperationLocalAndPending()
    {
        JornadaDemoProvider.Reset();
        await using var fixture = await WorkflowFixture.CreateAsync();
        await fixture.Workflow.ApplyActionAsync(JornadaAction.InicioJornada);

        var conflict = await fixture.Workflow.SimulateConflictAsync();
        var retry = await fixture.Workflow.RetrySyntheticConflictAsync();

        Assert.True(conflict.IsSyntheticConflict);
        Assert.NotNull(conflict.AffectedOperationId);
        Assert.Contains("sintético", conflict.ErrorMessage, StringComparison.OrdinalIgnoreCase);
        Assert.False(retry.IsSyntheticConflict);
        Assert.Null(retry.ErrorMessage);
        Assert.Contains("no se envió al API", retry.Notice, StringComparison.OrdinalIgnoreCase);
        Assert.Equal(1, retry.PendingCount);
        Assert.Single(await fixture.Store.ReadPendingAsync(JornadaDemoWorkflowService.ScopeId));
    }

    private sealed class WorkflowFixture : IAsyncDisposable
    {
        private WorkflowFixture(string directory, JornadaOfflineStore store)
        {
            Directory = directory;
            Store = store;
            Workflow = new JornadaDemoWorkflowService(store);
        }

        private string Directory { get; }
        public JornadaOfflineStore Store { get; }
        public JornadaDemoWorkflowService Workflow { get; }

        public static Task<WorkflowFixture> CreateAsync()
        {
            var directory = Path.Combine(Path.GetTempPath(), $"rutto-demo-workflow-{Guid.NewGuid():N}");
            System.IO.Directory.CreateDirectory(directory);
            var store = new JornadaOfflineStore(
                new JornadaPayloadProtector(new TestKeyProvider()),
                Path.Combine(directory, "demo.db3"));
            return Task.FromResult(new WorkflowFixture(directory, store));
        }

        public async ValueTask DisposeAsync()
        {
            await Store.CloseAsync();
            if (System.IO.Directory.Exists(Directory)) System.IO.Directory.Delete(Directory, recursive: true);
        }
    }

    private sealed class TestKeyProvider : IJornadaKeyProvider
    {
        private readonly byte[] _key = RandomNumberGenerator.GetBytes(32);
        public Task<byte[]> GetOrCreateKeyAsync(CancellationToken cancellationToken = default) => Task.FromResult(_key);
    }
}
