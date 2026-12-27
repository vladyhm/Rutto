using Rutto.Models;

namespace RuttoApp.Tests;

/// <summary>Synthetic fixtures for the current proposed SPEC09 contract only.</summary>
public static class JornadaTestFixtures
{
    public static JornadaActualResponse AssignedContext() => new()
    {
        User = new JornadaUserDto { Name = "Chofer QA" },
        Company = new JornadaCompanyDto { Name = "Empresa QA" },
        Assignment = new JornadaAssignmentDto
        {
            JornadaId = "901",
            ViajeId = "1301",
            JornadaState = "Abierta",
            TripState = "Programado",
            Unit = new JornadaUnitDto { Id = "88", Label = "Unidad QA" },
            ScheduledStart = DateTimeOffset.Parse("2026-12-24T09:00:00-06:00"),
            FlowState = "assigned"
        },
        IncidentCount = 0,
        AllowedActions = [JornadaAction.InicioJornada]
    };

    public static JornadaActualResponse UnassignedContext() => new()
    {
        User = new JornadaUserDto { Name = "Chofer QA" },
        Company = new JornadaCompanyDto { Name = "Empresa QA" },
        Assignment = null,
        IncidentCount = 0,
        AllowedActions = []
    };

    public static JornadaActionRequest ActionRequest(
        JornadaAction action = JornadaAction.InicioJornada,
        bool closePreviousState = false) => new()
    {
        OperationId = Guid.Parse("2f3c3d23-e13b-48df-a245-1c53e25d0f08"),
        Action = action,
        OccurredAt = DateTimeOffset.Parse("2026-12-24T09:02:15-06:00"),
        ClosePreviousState = closePreviousState
    };
}
