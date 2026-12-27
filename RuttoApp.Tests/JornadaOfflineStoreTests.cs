using Rutto.Models;
using Rutto.Services;
using SQLite;
using System.Security.Cryptography;
using System.Text;
using Xunit;

namespace RuttoApp.Tests;

public sealed class JornadaOfflineStoreTests
{
    [Fact]
    public async Task AesGcmPayloadRoundTripsAndRejectsTampering()
    {
        var protector = new JornadaPayloadProtector(new TestKeyProvider());
        var request = NewRequest(JornadaAction.InicioJornada);

        var encrypted = await protector.ProtectAsync(request);
        var restored = await protector.UnprotectAsync<JornadaActionRequest>(encrypted);

        Assert.Equal(request.OperationId, restored?.OperationId);
        Assert.Equal(request.Action, restored?.Action);
        Assert.NotEqual("InicioJornada", Encoding.UTF8.GetString(encrypted.Ciphertext));
        encrypted.Tag[0] ^= 0x01;
        await Assert.ThrowsAnyAsync<CryptographicException>(() => protector.UnprotectAsync<JornadaActionRequest>(encrypted));
    }

    [Fact]
    public async Task OutboxPersistsFifoDeduplicatesAndRemovesOnlyAcknowledgedItem()
    {
        var directory = Path.Combine(Path.GetTempPath(), $"rutto-offline-test-{Guid.NewGuid():N}");
        Directory.CreateDirectory(directory);
        JornadaOfflineStore? store = null;
        var protector = new JornadaPayloadProtector(new TestKeyProvider());
        try
        {
            store = new JornadaOfflineStore(protector, Path.Combine(directory, "offline.db3"));
            var first = NewRequest(JornadaAction.InicioJornada);
            var second = NewRequest(JornadaAction.InicioPausa);
            await store.EnqueueAsync("driver-qa-1", "DEMO-J", first);
            await store.EnqueueAsync("driver-qa-1", "DEMO-J", second);
            await store.EnqueueAsync("driver-qa-1", "DEMO-J", first);
            await store.EnqueueAsync("driver-qa-2", "DEMO-J2", NewRequest(JornadaAction.InicioJornada));
            await store.CloseAsync();
            store = new JornadaOfflineStore(protector, Path.Combine(directory, "offline.db3"));

            var pending = await store.ReadPendingAsync("driver-qa-1");
            Assert.Equal(new[] { first.OperationId, second.OperationId }, pending.Select(item => item.Request.OperationId));
            Assert.All(pending, item => Assert.Equal("DEMO-J", item.JornadaId));
            Assert.Equal(new[] { JornadaAction.InicioJornada, JornadaAction.InicioPausa }, pending.Select(item => item.Request.Action));

            await store.MarkAcknowledgedAsync("driver-qa-1", first.OperationId);

            var remaining = await store.ReadPendingAsync("driver-qa-1");
            Assert.Single(remaining);
            Assert.Equal(second.OperationId, remaining[0].Request.OperationId);
            Assert.Single(await store.ReadPendingAsync("driver-qa-2"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            if (Directory.Exists(directory)) Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task StateCacheIsEncryptedAndCanBeRestored()
    {
        var directory = Path.Combine(Path.GetTempPath(), $"rutto-cache-test-{Guid.NewGuid():N}");
        Directory.CreateDirectory(directory);
        JornadaOfflineStore? store = null;
        var protector = new JornadaPayloadProtector(new TestKeyProvider());
        try
        {
            store = new JornadaOfflineStore(protector, Path.Combine(directory, "cache.db3"));
            var state = JornadaDemoProvider.CreateAssignedPending();
            await store.SaveStateCacheAsync("driver-qa-1", "current", state);
            await store.CloseAsync();
            store = new JornadaOfflineStore(protector, Path.Combine(directory, "cache.db3"));

            var restored = await store.ReadStateCacheAsync("driver-qa-1", "current");
            var otherScope = await store.ReadStateCacheAsync("driver-qa-2", "current");

            Assert.Equal(state.User?.Name, restored?.User?.Name);
            Assert.Equal(state.Assignment?.JornadaId, restored?.Assignment?.JornadaId);
            Assert.Null(otherScope);
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            if (Directory.Exists(directory)) Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task OutboxRejectsTamperedScopeMetadata()
    {
        var directory = Path.Combine(Path.GetTempPath(), $"rutto-scope-test-{Guid.NewGuid():N}");
        Directory.CreateDirectory(directory);
        JornadaOfflineStore? store = null;
        var path = Path.Combine(directory, "scope.db3");
        var protector = new JornadaPayloadProtector(new TestKeyProvider());
        try
        {
            store = new JornadaOfflineStore(protector, path);
            await store.EnqueueAsync("driver-qa-1", "DEMO-J", NewRequest(JornadaAction.InicioJornada));
            await store.CloseAsync();
            using (var database = new SQLiteConnection(path))
            {
                var row = database.Table<JornadaOperationOutboxRow>().Single();
                row.ScopeHash = HashScope("driver-qa-2");
                database.Update(row);
            }
            store = new JornadaOfflineStore(protector, path);

            await Assert.ThrowsAsync<CryptographicException>(() => store.ReadPendingAsync("driver-qa-2"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            if (Directory.Exists(directory)) Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task StateCacheRejectsTamperedScopeMetadata()
    {
        var directory = Path.Combine(Path.GetTempPath(), $"rutto-cache-scope-test-{Guid.NewGuid():N}");
        Directory.CreateDirectory(directory);
        JornadaOfflineStore? store = null;
        var path = Path.Combine(directory, "cache-scope.db3");
        var protector = new JornadaPayloadProtector(new TestKeyProvider());
        try
        {
            store = new JornadaOfflineStore(protector, path);
            await store.SaveStateCacheAsync("driver-qa-1", "current", JornadaDemoProvider.CreateAssignedPending());
            await store.CloseAsync();
            using (var database = new SQLiteConnection(path))
            {
                var row = database.Table<JornadaStateCacheRow>().Single();
                row.ScopeHash = HashScope("driver-qa-2");
                database.Update(row);
            }
            store = new JornadaOfflineStore(protector, path);

            await Assert.ThrowsAsync<CryptographicException>(() => store.ReadStateCacheAsync("driver-qa-2", "current"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            if (Directory.Exists(directory)) Directory.Delete(directory, recursive: true);
        }
    }

    private static JornadaActionRequest NewRequest(JornadaAction action) => new()
    {
        OperationId = Guid.NewGuid(),
        Action = action,
        OccurredAt = DateTimeOffset.UtcNow
    };

    private static string HashScope(string value) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(value)));

    private sealed class TestKeyProvider : IJornadaKeyProvider
    {
        private readonly byte[] _key = RandomNumberGenerator.GetBytes(32);
        public Task<byte[]> GetOrCreateKeyAsync(CancellationToken cancellationToken = default) => Task.FromResult(_key);
    }
}
