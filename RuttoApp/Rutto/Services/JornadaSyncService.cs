using Rutto.Models;

namespace Rutto.Services;

public sealed record JornadaSyncResult(int AcknowledgedCount, int PendingCount, JornadaApiFailure Failure, Guid? BlockedOperationId)
{
    public bool IsComplete => Failure == JornadaApiFailure.None && PendingCount == 0;
}

/// <summary>Replays encrypted offline operations in causal order and removes each item only after an API acknowledgement.</summary>
public sealed class JornadaSyncService
{
    private static readonly TimeSpan[] RetryDelays = [TimeSpan.FromMilliseconds(250), TimeSpan.FromMilliseconds(750)];
    private readonly JornadaOfflineStore _store;
    private readonly JornadaApiService _api;
    private readonly AuthSessionService _session;
    private readonly TimeSpan[] _retryDelays;

    public JornadaSyncService(JornadaOfflineStore store, JornadaApiService api, AuthSessionService session)
        : this(store, api, session, RetryDelays) { }

    internal JornadaSyncService(JornadaOfflineStore store, JornadaApiService api, AuthSessionService session, TimeSpan[] retryDelays)
    {
        _store = store;
        _api = api;
        _session = session;
        _retryDelays = retryDelays;
    }

    public async Task<JornadaSyncResult> SyncPendingAsync(CancellationToken cancellationToken = default)
    {
        var scopeId = _session.GetOfflineScopeId();
        if (string.IsNullOrWhiteSpace(scopeId))
            return new(0, 0, JornadaApiFailure.Unauthorized, null);

        var pending = await _store.ReadPendingAsync(scopeId, cancellationToken);
        var acknowledged = 0;
        foreach (var operation in pending)
        {
            JornadaApiResult<JornadaActionResponse> result = JornadaApiResult<JornadaActionResponse>.Fail(JornadaApiFailure.Network);
            for (var attempt = 0; attempt <= _retryDelays.Length; attempt++)
            {
                if (attempt > 0) await Task.Delay(_retryDelays[attempt - 1], cancellationToken);
                result = await _api.PostActionAsync(operation.JornadaId, _session, operation.Request, cancellationToken);
                if (result.IsSuccess || !IsTransient(result.Failure)) break;
            }

            if (!result.IsSuccess)
                return new(acknowledged, pending.Count - acknowledged, result.Failure, operation.Request.OperationId);

            // A 2xx response only acknowledges the operation whose identifier matches the
            // queued request. The proposed API contract is provisional, so fail closed if
            // the response omits or changes the correlation ID.
            if (result.Value!.OperationId != operation.Request.OperationId)
                return new(acknowledged, pending.Count - acknowledged, JornadaApiFailure.InvalidResponse, operation.Request.OperationId);

            await _store.MarkAcknowledgedAsync(scopeId, operation.Request.OperationId, cancellationToken);
            acknowledged++;
        }
        return new(acknowledged, 0, JornadaApiFailure.None, null);
    }

    private static bool IsTransient(JornadaApiFailure failure) =>
        failure is JornadaApiFailure.Network or JornadaApiFailure.Unavailable or JornadaApiFailure.Server;
}
