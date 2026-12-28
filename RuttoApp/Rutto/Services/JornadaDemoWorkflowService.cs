using Rutto.Models;

namespace Rutto.Services;

public sealed record JornadaDemoQueueSnapshot(
    int? PendingCount,
    string? ErrorMessage,
    string? Notice,
    bool IsSyntheticConflict,
    Guid? AffectedOperationId);

/// <summary>
/// Local-only bridge between RegistroJornada demo actions and the encrypted durable outbox.
/// It intentionally has no API dependency and never submits demo records to the server.
/// </summary>
public sealed class JornadaDemoWorkflowService(JornadaOfflineStore store)
{
    public const string ScopeId = "rutto-spec09-demo";
    private string? _errorMessage;
    private string? _notice;
    private Guid? _syntheticConflictOperationId;

    public async Task<JornadaDemoQueueSnapshot> GetSnapshotAsync(CancellationToken cancellationToken = default)
    {
        try
        {
            var pending = await store.ReadPendingAsync(ScopeId, cancellationToken);
            return new(pending.Count, _errorMessage, _notice, _syntheticConflictOperationId is not null, _syntheticConflictOperationId);
        }
        catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch
        {
            return new(null, _errorMessage ?? "No fue posible leer la cola local de demostración.", _notice, _syntheticConflictOperationId is not null, _syntheticConflictOperationId);
        }
    }

    public async Task<JornadaDemoQueueSnapshot> ApplyActionAsync(JornadaAction action, bool closePreviousState = false, CancellationToken cancellationToken = default)
    {
        var context = JornadaDemoProvider.Current;
        var jornadaId = context.Assignment?.JornadaId;
        if (string.IsNullOrWhiteSpace(jornadaId) || context.AllowedActions?.Contains(action) != true)
        {
            _errorMessage = "La acción no está disponible en el estado demo actual.";
            _notice = null;
            return await GetSnapshotAsync(cancellationToken);
        }

        var request = new JornadaActionRequest
        {
            OperationId = Guid.NewGuid(),
            Action = action,
            OccurredAt = DateTimeOffset.Now,
            ClosePreviousState = closePreviousState
        };

        try
        {
            await store.EnqueueAsync(ScopeId, jornadaId, request, cancellationToken);
        }
        catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch
        {
            _errorMessage = "No se pudo guardar la acción en la cola local de demostración.";
            _notice = null;
            return await GetSnapshotAsync(cancellationToken);
        }

        JornadaDemoProvider.ApplyRequest(request);
        _errorMessage = null;
        _notice = $"{action} guardada localmente. Modo demo, sin envío al API.";
        return await GetSnapshotAsync(cancellationToken);
    }

    public async Task<JornadaDemoQueueSnapshot> RefreshAfterIncidentReturnAsync(int incidentCount, CancellationToken cancellationToken = default)
    {
        JornadaDemoProvider.RefreshIncidentCount(incidentCount);
        _notice = "Conteo demo actualizado al volver de Incidencias o abrir Registro.";
        return await GetSnapshotAsync(cancellationToken);
    }

    public async Task<JornadaDemoQueueSnapshot> SimulateConflictAsync(CancellationToken cancellationToken = default)
    {
        var pending = await store.ReadPendingAsync(ScopeId, cancellationToken);
        if (pending.Count == 0)
        {
            _errorMessage = "No hay una acción demo pendiente para simular un conflicto.";
            _notice = null;
            return await GetSnapshotAsync(cancellationToken);
        }

        _syntheticConflictOperationId = pending[0].Request.OperationId;
        _errorMessage = "Conflicto sintético: el estado del servidor no coincide. Ningún dato fue enviado.";
        _notice = null;
        return await GetSnapshotAsync(cancellationToken);
    }

    public async Task<JornadaDemoQueueSnapshot> RetrySyntheticConflictAsync(CancellationToken cancellationToken = default)
    {
        if (_syntheticConflictOperationId is null)
        {
            _notice = "No hay un conflicto sintético que reintentar.";
            return await GetSnapshotAsync(cancellationToken);
        }

        _syntheticConflictOperationId = null;
        _errorMessage = null;
        _notice = "Reintento local preparado. La acción sigue en cola y no se envió al API.";
        return await GetSnapshotAsync(cancellationToken);
    }
}
