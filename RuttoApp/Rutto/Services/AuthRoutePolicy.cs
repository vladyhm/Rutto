namespace Rutto.Services;

public static class AuthRoutePolicy
{
    private static readonly HashSet<string> ProtectedRoutes = new(StringComparer.Ordinal)
    { "registro-jornada", "incidencias", "jornadas-registradas" };

    public static string? RouteFromLocation(string? location)
    {
        if (string.IsNullOrWhiteSpace(location)) return null;
        var path = location.Split('?', '#')[0].Trim('/');
        return path.Split('/', StringSplitOptions.RemoveEmptyEntries).LastOrDefault();
    }

    public static bool IsProtected(string? route) => route is not null && ProtectedRoutes.Contains(route);

    public static bool CanNavigate(string? location, bool authenticated, Func<string, bool> hasPermission)
    {
        var route = RouteFromLocation(location);
        if (route == "login") return !authenticated;
        return IsProtected(route) && authenticated && hasPermission(route!);
    }
}
