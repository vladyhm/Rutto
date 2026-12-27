namespace Rutto.Models;

/// <summary>Datos sintéticos locales para completar y recorrer la UI de SPEC09 antes del API real.</summary>
public static class JornadaDemoProvider
{
    private static readonly object Sync = new();
    public const string DemoLabel = "Modo demostración · datos locales";
    private static JornadaActualResponse _current = CreateAssignedPending();
    private static readonly Dictionary<Guid, JornadaActualResponse> OperationResults = [];
    private static readonly List<JornadaDemoRecordedOperation> AppliedOperations = [];

    public static JornadaActualResponse Current { get { lock (Sync) return _current; } }
    public static IReadOnlyList<JornadaDemoRecordedOperation> Operations { get { lock (Sync) return AppliedOperations.ToArray(); } }

    public static void Reset()
    {
        lock (Sync)
        {
            _current = CreateAssignedPending();
            OperationResults.Clear();
            AppliedOperations.Clear();
        }
    }

    public static void RefreshIncidentCount(int incidentCount)
    {
        lock (Sync)
            _current = new JornadaActualResponse
            {
                User = _current.User,
                Company = _current.Company,
                Assignment = _current.Assignment,
                IncidentCount = incidentCount,
                AllowedActions = _current.AllowedActions
            };
    }

    public static void ApplyCurrent(JornadaAction action, bool closePreviousState = false) =>
        ApplyRequest(new JornadaActionRequest
        {
            OperationId = Guid.NewGuid(),
            Action = action,
            OccurredAt = DateTimeOffset.Now,
            ClosePreviousState = closePreviousState
        });

    public static JornadaActualResponse ApplyRequest(JornadaActionRequest request)
    {
        lock (Sync)
        {
            if (request.OperationId == Guid.Empty)
                return _current;
            if (OperationResults.TryGetValue(request.OperationId, out var previousResult))
                return previousResult;

            var updated = Apply(_current, request.Action, request.ClosePreviousState);
            if (ReferenceEquals(updated, _current))
                return _current;

            _current = updated;
            OperationResults[request.OperationId] = updated;
            AppliedOperations.Add(new JornadaDemoRecordedOperation(request.OperationId, request.Action, request.OccurredAt));
            return updated;
        }
    }

    public static JornadaActualResponse CreateAssignedPending() => new()
    {
        User = new JornadaUserDto { Name = "Juan Pérez" },
        Company = new JornadaCompanyDto { Name = "Empresa Demo" },
        Assignment = new JornadaAssignmentDto
        {
            JornadaId = "DEMO-J-001",
            ViajeId = "DEMO-V-001",
            JornadaState = "Abierta",
            TripState = "Programado",
            Unit = new JornadaUnitDto { Id = "DEMO-U-025", Label = "TR-025" },
            ScheduledStart = DateTimeOffset.Now,
            FlowState = "assigned"
        },
        IncidentCount = 0,
        AllowedActions = [JornadaAction.InicioJornada]
    };

    public static JornadaActualResponse CreateWithoutAssignment() => new()
    {
        User = new JornadaUserDto { Name = "Juan Pérez" },
        Company = new JornadaCompanyDto { Name = "Empresa Demo" },
        Assignment = null,
        IncidentCount = 0,
        AllowedActions = []
    };

    public static JornadaActualResponse Start(JornadaActualResponse current)
        => Apply(current, JornadaAction.InicioJornada);

    public static JornadaActualResponse Apply(JornadaActualResponse current, JornadaAction action, bool closePreviousState = false)
    {
        if (current.Assignment is null || current.AllowedActions?.Contains(action) != true)
            return current;

        var previousState = current.Assignment.FlowState;
        var nextState = action switch
        {
            JornadaAction.InicioJornada => "active",
            JornadaAction.InicioPausa when previousState == "active" => "paused",
            JornadaAction.InicioPausa when previousState == "waiting" && closePreviousState => "paused",
            JornadaAction.FinPausa => "active",
            JornadaAction.InicioEspera when previousState == "active" => "waiting",
            JornadaAction.InicioEspera when previousState == "paused" && closePreviousState => "waiting",
            JornadaAction.FinEspera => "active",
            JornadaAction.FinJornada when previousState == "active" => "finished",
            JornadaAction.FinJornada when (previousState is "paused" or "waiting") && closePreviousState => "finished",
            _ => previousState
        };
        if (nextState == previousState)
            return current;

        var now = DateTimeOffset.Now;
        var assignment = new JornadaAssignmentDto
        {
            JornadaId = current.Assignment.JornadaId,
            ViajeId = current.Assignment.ViajeId,
            JornadaState = current.Assignment.JornadaState,
            TripState = current.Assignment.TripState,
            Unit = current.Assignment.Unit,
            ScheduledStart = current.Assignment.ScheduledStart,
            StartedAt = action == JornadaAction.InicioJornada ? now : current.Assignment.StartedAt,
            FinishedAt = nextState == "finished" ? now : current.Assignment.FinishedAt,
            FlowState = nextState
        };
        return new JornadaActualResponse
        {
            User = current.User,
            Company = current.Company,
            Assignment = assignment,
            IncidentCount = current.IncidentCount,
            AllowedActions = nextState switch
            {
                "assigned" => [JornadaAction.InicioJornada],
                "active" => [JornadaAction.InicioPausa, JornadaAction.InicioEspera, JornadaAction.FinJornada],
                "paused" => [JornadaAction.FinPausa, JornadaAction.InicioEspera, JornadaAction.FinJornada],
                "waiting" => [JornadaAction.FinEspera, JornadaAction.InicioPausa, JornadaAction.FinJornada],
                _ => []
            }
        };
    }
}

public sealed record JornadaDemoRecordedOperation(Guid OperationId, JornadaAction Action, DateTimeOffset OccurredAt);
