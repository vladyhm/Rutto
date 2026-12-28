using System.Text.Json;
using Rutto.Models;
using Xunit;

namespace RuttoApp.Tests;

public sealed class JornadaModelsTests
{
    [Fact]
    public void CurrentJourneyPayload_DeserializesContractJsonNames()
    {
        const string json = """
        {
          "user": { "name": "Chofer QA" },
          "company": { "name": "Empresa QA" },
          "assignment": {
            "jornadaId": "901",
            "viajeId": "1301",
            "jornadaState": "Abierta",
            "tripState": "Programado",
            "unit": { "id": "88", "label": "Unidad QA" },
            "scheduledStart": "2026-12-24T09:00:00-06:00",
            "startedAt": null,
            "finishedAt": null,
            "flowState": "assigned"
          },
          "incidentCount": 2,
          "allowedActions": [ "InicioJornada" ]
        }
        """;

        var response = JsonSerializer.Deserialize<JornadaActualResponse>(json);

        Assert.NotNull(response);
        Assert.Equal("Chofer QA", response.User?.Name);
        Assert.Equal("Empresa QA", response.Company?.Name);
        Assert.Equal("901", response.Assignment?.JornadaId);
        Assert.Equal("1301", response.Assignment?.ViajeId);
        Assert.Equal("Abierta", response.Assignment?.JornadaState);
        Assert.Equal("Programado", response.Assignment?.TripState);
        Assert.Equal("88", response.Assignment?.Unit?.Id);
        Assert.Equal("Unidad QA", response.Assignment?.Unit?.Label);
        Assert.Equal(TimeSpan.FromHours(-6), response.Assignment?.ScheduledStart?.Offset);
        Assert.Null(response.Assignment?.StartedAt);
        Assert.Null(response.Assignment?.FinishedAt);
        Assert.Equal("assigned", response.Assignment?.FlowState);
        Assert.Equal(2, response.IncidentCount);
        Assert.Equal(new[] { JornadaAction.InicioJornada }, response.AllowedActions);
    }

    [Fact]
    public void CurrentJourneyPayload_AllowsNullAssignmentAndEmptyActions()
    {
        const string json = """
        {
          "user": { "name": "Chofer QA" },
          "company": { "name": "Empresa QA" },
          "assignment": null,
          "incidentCount": 0,
          "allowedActions": []
        }
        """;

        var response = JsonSerializer.Deserialize<JornadaActualResponse>(json);

        Assert.NotNull(response);
        Assert.Null(response.Assignment);
        Assert.Empty(response.AllowedActions!);
    }

    [Fact]
    public void CurrentJourneyPayload_AllowsUnknownIncidentCountUntilSourceIsVerified()
    {
        const string json = """
        {
          "user": { "name": "Chofer QA" },
          "company": { "name": "Empresa QA" },
          "assignment": null,
          "incidentCount": null,
          "allowedActions": []
        }
        """;

        var response = JsonSerializer.Deserialize<JornadaActualResponse>(json);

        Assert.NotNull(response);
        Assert.Null(response.IncidentCount);
    }

    [Theory]
    [InlineData(JornadaAction.InicioJornada, "InicioJornada")]
    [InlineData(JornadaAction.InicioPausa, "InicioPausa")]
    [InlineData(JornadaAction.FinPausa, "FinPausa")]
    [InlineData(JornadaAction.InicioEspera, "InicioEspera")]
    [InlineData(JornadaAction.FinEspera, "FinEspera")]
    [InlineData(JornadaAction.FinJornada, "FinJornada")]
    public void ActionEnum_SerializesExactContractString(JornadaAction action, string expected)
    {
        var json = JsonSerializer.Serialize(action);
        Assert.Equal($"\"{expected}\"", json);
    }

    [Fact]
    public void ActionRequest_RoundTripsOperationIdTimeAndClosePreviousState()
    {
        const string operationId = "2f3c3d23-e13b-48df-a245-1c53e25d0f08";
        const string json = """
        {
          "operationId": "2f3c3d23-e13b-48df-a245-1c53e25d0f08",
          "action": "InicioPausa",
          "occurredAt": "2026-12-24T12:02:15-06:00",
          "closePreviousState": true
        }
        """;

        var request = JsonSerializer.Deserialize<JornadaActionRequest>(json);
        Assert.NotNull(request);
        Assert.Equal(Guid.Parse(operationId), request.OperationId);
        Assert.Equal(JornadaAction.InicioPausa, request.Action);
        Assert.Equal(new DateTimeOffset(2026, 12, 24, 12, 2, 15, TimeSpan.FromHours(-6)), request.OccurredAt);
        Assert.True(request.ClosePreviousState);

        var serialized = JsonSerializer.Serialize(request);
        using var document = JsonDocument.Parse(serialized);
        var root = document.RootElement;
        Assert.Equal(operationId, root.GetProperty("operationId").GetString());
        Assert.Equal("InicioPausa", root.GetProperty("action").GetString());
        Assert.Equal("2026-12-24T12:02:15-06:00", root.GetProperty("occurredAt").GetString());
        Assert.True(root.GetProperty("closePreviousState").GetBoolean());
    }

    [Fact]
    public void ActionResponse_PreservesUnconfirmedEventShapeAsJson()
    {
        const string json = """
        {
          "operationId": "e78f7107-3ebf-42d7-b2ea-c81547d9bd6f",
          "event": { "eventType": "InicioJornada", "id": 42 },
          "flowState": "active"
        }
        """;

        var response = JsonSerializer.Deserialize<JornadaActionResponse>(json);

        Assert.NotNull(response);
        Assert.Equal(Guid.Parse("e78f7107-3ebf-42d7-b2ea-c81547d9bd6f"), response.OperationId);
        Assert.Equal("InicioJornada", response.Event.GetProperty("eventType").GetString());
        Assert.Equal(42, response.Event.GetProperty("id").GetInt32());
        Assert.Equal("active", response.FlowState);
    }
}
