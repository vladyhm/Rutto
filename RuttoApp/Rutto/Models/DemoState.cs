namespace Rutto.Models;

public static class DemoState
{
    public static string OperatorNumber { get; } = "025";
    public static string OperatorName { get; } = "Juan Pérez";
    public static string Unit { get; } = "TR-025";
    public static string Company { get; } = "Empresa Demo";
    public static int IncidentCount { get; private set; }
    public static string SelectedIncident { get; set; } = "Falla mecánica";
    public static bool HasDemoPhoto { get; set; } = true;

    public static void StartFreshSession()
    {
        JornadaDemoProvider.Reset();
        IncidentCount = 0;
        SelectedIncident = "Falla mecánica";
        HasDemoPhoto = true;
    }

    public static void RegisterIncident()
    {
        IncidentCount++;
        SelectedIncident = "Falla mecánica";
        HasDemoPhoto = true;
    }
}
