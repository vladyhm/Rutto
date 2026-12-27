using System.Text.Json;
using System.Text.Json.Serialization;

namespace Rutto.Models;

/// <summary>Response proposed by SPEC 09 for the authenticated current-journey query.</summary>
public sealed class JornadaActualResponse
{
    [JsonPropertyName("user")]
    public JornadaUserDto? User { get; init; }

    [JsonPropertyName("company")]
    public JornadaCompanyDto? Company { get; init; }

    [JsonPropertyName("assignment")]
    public JornadaAssignmentDto? Assignment { get; init; }

    [JsonPropertyName("incidentCount")]
    public int? IncidentCount { get; init; }

    [JsonPropertyName("allowedActions")]
    public IReadOnlyList<JornadaAction>? AllowedActions { get; init; }
}

public sealed class JornadaUserDto
{
    [JsonPropertyName("name")]
    public string? Name { get; init; }
}

public sealed class JornadaCompanyDto
{
    [JsonPropertyName("name")]
    public string? Name { get; init; }
}

public sealed class JornadaAssignmentDto
{
    [JsonPropertyName("jornadaId")]
    public string? JornadaId { get; init; }

    [JsonPropertyName("viajeId")]
    public string? ViajeId { get; init; }

    [JsonPropertyName("jornadaState")]
    public string? JornadaState { get; init; }

    [JsonPropertyName("tripState")]
    public string? TripState { get; init; }

    [JsonPropertyName("unit")]
    public JornadaUnitDto? Unit { get; init; }

    [JsonPropertyName("scheduledStart")]
    public DateTimeOffset? ScheduledStart { get; init; }

    [JsonPropertyName("startedAt")]
    public DateTimeOffset? StartedAt { get; init; }

    [JsonPropertyName("finishedAt")]
    public DateTimeOffset? FinishedAt { get; init; }

    [JsonPropertyName("flowState")]
    public string? FlowState { get; init; }
}

public sealed class JornadaUnitDto
{
    [JsonPropertyName("id")]
    public string? Id { get; init; }

    [JsonPropertyName("label")]
    public string? Label { get; init; }
}

[JsonConverter(typeof(JsonStringEnumConverter))]
public enum JornadaAction
{
    InicioJornada,
    InicioPausa,
    FinPausa,
    InicioEspera,
    FinEspera,
    FinJornada
}

/// <summary>Request proposed by SPEC 09 for an idempotent journey transition.</summary>
public sealed class JornadaActionRequest
{
    [JsonPropertyName("operationId")]
    public Guid OperationId { get; init; }

    [JsonPropertyName("action")]
    public JornadaAction Action { get; init; }

    [JsonPropertyName("occurredAt")]
    public DateTimeOffset OccurredAt { get; init; }

    [JsonPropertyName("closePreviousState")]
    public bool ClosePreviousState { get; init; }
}

/// <summary>
/// The API response event shape remains unspecified by the proposed contract, so it is
/// preserved as JSON until T003 verifies the authoritative DEV response contract.
/// </summary>
public sealed class JornadaActionResponse
{
    [JsonPropertyName("operationId")]
    public Guid OperationId { get; init; }

    [JsonPropertyName("event")]
    public JsonElement Event { get; init; }

    [JsonPropertyName("flowState")]
    public string? FlowState { get; init; }
}
