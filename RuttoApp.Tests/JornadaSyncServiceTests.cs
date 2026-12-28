using System.Net;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Logging.Abstractions;
using Rutto.Models;
using Rutto.Services;
using Xunit;

namespace RuttoApp.Tests;

public sealed class JornadaSyncServiceTests
{
    [Fact]
    public async Task SyncAcknowledgesInFifoOrderAndRemovesOnlyAcknowledgedOperations()
    {
        var directory = CreateTempDirectory();
        JornadaOfflineStore? store = null;
        try
        {
            var accepted = new List<Guid>();
            var (session, api) = CreateSessionAndApi(async request =>
            {
                var payload = await request.Content!.ReadFromJsonAsync<JornadaActionRequest>();
                accepted.Add(payload!.OperationId);
                using var json = JsonDocument.Parse("{}");
                return new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new JornadaActionResponse { OperationId = payload.OperationId, Event = json.RootElement.Clone(), FlowState = "active" })
                };
            });
            Assert.Equal(AuthFailure.None, await session.SignInAsync("qa", "synthetic"));
            store = new JornadaOfflineStore(new JornadaPayloadProtector(new TestKeyProvider()), Path.Combine(directory, "sync.db3"));
            var first = NewRequest(JornadaAction.InicioJornada);
            var second = NewRequest(JornadaAction.InicioPausa);
            await store.EnqueueAsync("operator-123", "J-1", first);
            await store.EnqueueAsync("operator-123", "J-1", second);
            var sync = new JornadaSyncService(store, api, session, []);

            var result = await sync.SyncPendingAsync();

            Assert.True(result.IsComplete);
            Assert.Equal(2, result.AcknowledgedCount);
            Assert.Equal(new[] { first.OperationId, second.OperationId }, accepted);
            Assert.Empty(await store.ReadPendingAsync("operator-123"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task ConflictStopsReplayAndKeepsUnacknowledgedQueue()
    {
        var directory = CreateTempDirectory();
        JornadaOfflineStore? store = null;
        try
        {
            var calls = 0;
            var (session, api) = CreateSessionAndApi(_ =>
            {
                calls++;
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.Conflict));
            });
            Assert.Equal(AuthFailure.None, await session.SignInAsync("qa", "synthetic"));
            store = new JornadaOfflineStore(new JornadaPayloadProtector(new TestKeyProvider()), Path.Combine(directory, "conflict.db3"));
            var first = NewRequest(JornadaAction.InicioJornada);
            var second = NewRequest(JornadaAction.InicioPausa);
            await store.EnqueueAsync("operator-123", "J-1", first);
            await store.EnqueueAsync("operator-123", "J-1", second);
            var sync = new JornadaSyncService(store, api, session, []);

            var result = await sync.SyncPendingAsync();

            Assert.Equal(JornadaApiFailure.Conflict, result.Failure);
            Assert.Equal(first.OperationId, result.BlockedOperationId);
            Assert.Equal(2, result.PendingCount);
            Assert.Equal(1, calls);
            Assert.Equal(2, (await store.ReadPendingAsync("operator-123")).Count);
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task MismatchedOperationAcknowledgementStopsReplayAndKeepsQueuedOperation()
    {
        var directory = CreateTempDirectory();
        JornadaOfflineStore? store = null;
        try
        {
            var calls = 0;
            var (session, api) = CreateSessionAndApi(_ =>
            {
                calls++;
                using var json = JsonDocument.Parse("{}");
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new JornadaActionResponse
                    {
                        OperationId = Guid.NewGuid(),
                        Event = json.RootElement.Clone(),
                        FlowState = "active"
                    })
                });
            });
            Assert.Equal(AuthFailure.None, await session.SignInAsync("qa", "synthetic"));
            store = new JornadaOfflineStore(new JornadaPayloadProtector(new TestKeyProvider()), Path.Combine(directory, "mismatch.db3"));
            var request = NewRequest(JornadaAction.InicioJornada);
            await store.EnqueueAsync("operator-123", "J-1", request);
            var sync = new JornadaSyncService(store, api, session, []);

            var result = await sync.SyncPendingAsync();

            Assert.Equal(JornadaApiFailure.InvalidResponse, result.Failure);
            Assert.Equal(request.OperationId, result.BlockedOperationId);
            Assert.Equal(0, result.AcknowledgedCount);
            Assert.Equal(1, result.PendingCount);
            Assert.Equal(1, calls);
            Assert.Single(await store.ReadPendingAsync("operator-123"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task TransientServerFailureRetriesThenRetainsQueuedOperation()
    {
        var directory = CreateTempDirectory();
        JornadaOfflineStore? store = null;
        try
        {
            var calls = 0;
            var (session, api) = CreateSessionAndApi(_ =>
            {
                calls++;
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.ServiceUnavailable));
            });
            Assert.Equal(AuthFailure.None, await session.SignInAsync("qa", "synthetic"));
            store = new JornadaOfflineStore(new JornadaPayloadProtector(new TestKeyProvider()), Path.Combine(directory, "retry.db3"));
            var request = NewRequest(JornadaAction.InicioJornada);
            await store.EnqueueAsync("operator-123", "J-1", request);
            var sync = new JornadaSyncService(store, api, session, [TimeSpan.Zero, TimeSpan.Zero]);

            var result = await sync.SyncPendingAsync();

            Assert.Equal(JornadaApiFailure.Unavailable, result.Failure);
            Assert.Equal(request.OperationId, result.BlockedOperationId);
            Assert.Equal(3, calls);
            Assert.Single(await store.ReadPendingAsync("operator-123"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task NetworkFailureRetriesAndAcknowledgesOnlyAfterSuccessfulResponse()
    {
        var directory = CreateTempDirectory();
        JornadaOfflineStore? store = null;
        try
        {
            var calls = 0;
            var (session, api) = CreateSessionAndApi(async request =>
            {
                calls++;
                if (calls == 1) throw new HttpRequestException("synthetic network drop");
                var payload = await request.Content!.ReadFromJsonAsync<JornadaActionRequest>();
                using var json = JsonDocument.Parse("{}");
                return new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new JornadaActionResponse
                    {
                        OperationId = payload!.OperationId,
                        Event = json.RootElement.Clone(),
                        FlowState = "active"
                    })
                };
            });
            Assert.Equal(AuthFailure.None, await session.SignInAsync("qa", "synthetic"));
            store = new JornadaOfflineStore(new JornadaPayloadProtector(new TestKeyProvider()), Path.Combine(directory, "network.db3"));
            var request = NewRequest(JornadaAction.InicioJornada);
            await store.EnqueueAsync("operator-123", "J-1", request);
            var sync = new JornadaSyncService(store, api, session, [TimeSpan.Zero, TimeSpan.Zero]);

            var result = await sync.SyncPendingAsync();

            Assert.True(result.IsComplete);
            Assert.Equal(2, calls);
            Assert.Equal(1, result.AcknowledgedCount);
            Assert.Empty(await store.ReadPendingAsync("operator-123"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            Directory.Delete(directory, recursive: true);
        }
    }

    [Fact]
    public async Task ServerFailureRetriesThreeAttemptsAndRetainsQueuedOperation()
    {
        var directory = CreateTempDirectory();
        JornadaOfflineStore? store = null;
        try
        {
            var calls = 0;
            var (session, api) = CreateSessionAndApi(_ =>
            {
                calls++;
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.InternalServerError));
            });
            Assert.Equal(AuthFailure.None, await session.SignInAsync("qa", "synthetic"));
            store = new JornadaOfflineStore(new JornadaPayloadProtector(new TestKeyProvider()), Path.Combine(directory, "server.db3"));
            var request = NewRequest(JornadaAction.InicioJornada);
            await store.EnqueueAsync("operator-123", "J-1", request);
            var sync = new JornadaSyncService(store, api, session, [TimeSpan.Zero, TimeSpan.Zero]);

            var result = await sync.SyncPendingAsync();

            Assert.Equal(JornadaApiFailure.Server, result.Failure);
            Assert.Equal(request.OperationId, result.BlockedOperationId);
            Assert.Equal(3, calls);
            Assert.Single(await store.ReadPendingAsync("operator-123"));
        }
        finally
        {
            if (store is not null) await store.CloseAsync();
            Directory.Delete(directory, recursive: true);
        }
    }

    private static (AuthSessionService Session, JornadaApiService Api) CreateSessionAndApi(Func<HttpRequestMessage, Task<HttpResponseMessage>> actionResponder)
    {
        var applicationId = Guid.NewGuid().ToString();
        var token = CreateToken($"{{\"sub\":\"operator-123\",\"exp\":{DateTimeOffset.UtcNow.AddHours(1).ToUnixTimeSeconds()}}}");
        var client = new HttpClient(new StubHandler(request =>
        {
            var path = request.RequestUri!.AbsolutePath;
            if (path.EndsWith("/Auth/login", StringComparison.OrdinalIgnoreCase))
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new LoginResponse { AccessToken = token, RefreshToken = "synthetic-refresh", ApplicationCode = "RUTTOAPP", ApplicationId = applicationId })
                });
            if (path.EndsWith("/Auth/my-screens", StringComparison.OrdinalIgnoreCase))
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new MyScreensResponse { ApplicationId = applicationId, Screens = [new AuthorizedScreen { Route = "registro-jornada" }] })
                });
            return actionResponder(request);
        }));
        var options = new AuthApiOptions();
        var session = new AuthSessionService(new AuthApiService(client, options, NullLogger<AuthApiService>.Instance));
        return (session, new JornadaApiService(client, options));
    }

    private static JornadaActionRequest NewRequest(JornadaAction action) => new()
    {
        OperationId = Guid.NewGuid(),
        Action = action,
        OccurredAt = DateTimeOffset.UtcNow
    };

    private static string CreateToken(string payload)
    {
        static string Encode(string value) => Convert.ToBase64String(Encoding.UTF8.GetBytes(value)).TrimEnd('=').Replace('+', '-').Replace('/', '_');
        return $"{Encode("{}")}.{Encode(payload)}.synthetic";
    }

    private static string CreateTempDirectory()
    {
        var directory = Path.Combine(Path.GetTempPath(), $"rutto-sync-test-{Guid.NewGuid():N}");
        Directory.CreateDirectory(directory);
        return directory;
    }

    private sealed class StubHandler(Func<HttpRequestMessage, Task<HttpResponseMessage>> responder) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) => responder(request);
    }

    private sealed class TestKeyProvider : IJornadaKeyProvider
    {
        private readonly byte[] _key = RandomNumberGenerator.GetBytes(32);
        public Task<byte[]> GetOrCreateKeyAsync(CancellationToken cancellationToken = default) => Task.FromResult(_key);
    }
}
