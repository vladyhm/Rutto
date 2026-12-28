using Rutto.Models;
using System.Text.Json;

namespace Rutto.Services;

public sealed class AuthSessionService(AuthApiService api)
{
    private static readonly HashSet<string> MobileRoutes = new(StringComparer.Ordinal)
    { "registro-jornada", "incidencias", "jornadas-registradas" };
    private string? _accessToken;
    private string? _refreshToken;
    private string? _applicationId;
    private HashSet<string> _routes = new(StringComparer.Ordinal);
    private readonly SemaphoreSlim _gate = new(1, 1);

    private static HashSet<string> GetMobileRoutes(IEnumerable<AuthorizedScreen> screens) =>
        screens.Select(screen => screen.Route == "Incidencias" ? "incidencias" : screen.Route)
            .OfType<string>()
            .Where(MobileRoutes.Contains)
            .ToHashSet(StringComparer.Ordinal);

    public bool IsAuthenticated
    {
        get
        {
            if (string.IsNullOrWhiteSpace(_accessToken)) return false;
            if (!TryGetExpiration(_accessToken, out var expiresAt) || expiresAt <= DateTimeOffset.UtcNow)
            {
                Clear();
                return false;
            }
            return true;
        }
    }
    public bool IsAllowed(string route) => IsAuthenticated && _routes.Contains(route);
    public IReadOnlySet<string> AuthorizedRoutes => _routes;

    internal async Task<string?> GetValidAccessTokenForJornadaAsync(CancellationToken cancellationToken = default)
    {
        if (!await RefreshIfNeededAsync(TimeSpan.FromMinutes(2), cancellationToken)) return null;
        return _accessToken;
    }

    internal string? GetOfflineScopeId() => IsAuthenticated ? ExtractOfflineScopeId(_accessToken) : null;

    internal static string? ExtractOfflineScopeId(string? accessToken)
    {
        var parts = accessToken?.Split('.');
        if (parts is not { Length: 3 }) return null;
        try
        {
            var payload = parts[1].Replace('-', '+').Replace('_', '/');
            payload = payload.PadRight(payload.Length + (4 - payload.Length % 4) % 4, '=');
            using var json = JsonDocument.Parse(Convert.FromBase64String(payload));
            foreach (var claim in new[] { "sub", "userId", "uid", "nameid", "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier" })
                if (json.RootElement.TryGetProperty(claim, out var value) && value.ValueKind == JsonValueKind.String
                    && !string.IsNullOrWhiteSpace(value.GetString())) return value.GetString();
        }
        catch (FormatException) { return null; }
        catch (JsonException) { return null; }
        return null;
    }

    public async Task<bool> RefreshIfNeededAsync(TimeSpan refreshWindow, CancellationToken cancellationToken = default)
    {
        await _gate.WaitAsync(cancellationToken);
        try
        {
            if (string.IsNullOrWhiteSpace(_accessToken)) return false;
            if (!TryGetExpiration(_accessToken, out var expiresAt))
            {
                Clear();
                return false;
            }
            if (expiresAt > DateTimeOffset.UtcNow.Add(refreshWindow)) return true;
            if (string.IsNullOrWhiteSpace(_refreshToken))
            {
                Clear();
                return false;
            }

            var refreshed = await api.RefreshAsync(_refreshToken, cancellationToken);
            if (!refreshed.IsSuccess || refreshed.Value is null
                || !string.Equals(refreshed.Value.ApplicationCode, api.ApplicationCode, StringComparison.OrdinalIgnoreCase)
                || string.IsNullOrWhiteSpace(refreshed.Value.EffectiveAccessToken)
                || string.IsNullOrWhiteSpace(refreshed.Value.RefreshToken))
            {
                Clear();
                return false;
            }

            var token = refreshed.Value.EffectiveAccessToken;
            var screens = await api.GetMyScreensAsync(token!, cancellationToken);
            if (!screens.IsSuccess || screens.Value?.Screens is null
                || !Guid.TryParse(screens.Value.ApplicationId, out _)
                || (!string.IsNullOrWhiteSpace(_applicationId)
                    && !string.Equals(_applicationId, screens.Value.ApplicationId, StringComparison.OrdinalIgnoreCase)))
            {
                Clear();
                return false;
            }

            var routes = GetMobileRoutes(screens.Value.Screens);
            if (routes.Count == 0)
            {
                Clear();
                return false;
            }

            _accessToken = token;
            _refreshToken = refreshed.Value.RefreshToken;
            _applicationId = screens.Value.ApplicationId;
            _routes = routes;
            return true;
        }
        finally { _gate.Release(); }
    }

    public async Task<AuthFailure> SignInAsync(string userName, string password, CancellationToken cancellationToken = default)
    {
#if DEBUG
        if (string.Equals(userName, "__visual_preview__", StringComparison.Ordinal))
        {
            if (string.Equals(password, "__visual_preview__", StringComparison.Ordinal))
            {
                EnableVisualPreview();
                return AuthFailure.None;
            }
            if (string.Equals(password, "__visual_preview_registration_only__", StringComparison.Ordinal))
            {
                EnableVisualPreview(["registro-jornada"]);
                return AuthFailure.None;
            }
            if (string.Equals(password, "__visual_preview_expires__", StringComparison.Ordinal))
            {
                EnableVisualPreview(lifetime: TimeSpan.FromSeconds(20));
                return AuthFailure.None;
            }
        }
#endif
        await _gate.WaitAsync(cancellationToken);
        try
        {
            Clear();
            var login = await api.LoginAsync(userName, password, cancellationToken);
            if (!login.IsSuccess || login.Value is null) return login.Failure;
            var payload = login.Value;
            if (!string.Equals(payload.ApplicationCode, api.ApplicationCode, StringComparison.OrdinalIgnoreCase)) return AuthFailure.InvalidResponse;
            var token = payload.EffectiveAccessToken!;
            var screens = await api.GetMyScreensAsync(token, cancellationToken);
            if (!screens.IsSuccess || screens.Value?.Screens is null) return screens.Failure;
            if (!Guid.TryParse(screens.Value.ApplicationId, out _)) return AuthFailure.InvalidResponse;
            if (!string.IsNullOrWhiteSpace(payload.ApplicationId) && !string.Equals(payload.ApplicationId, screens.Value.ApplicationId, StringComparison.OrdinalIgnoreCase))
                return AuthFailure.InvalidResponse;
            var routes = GetMobileRoutes(screens.Value.Screens);
            if (routes.Count == 0) return AuthFailure.Unauthorized;
            _accessToken = token;
            _refreshToken = payload.RefreshToken;
            _applicationId = screens.Value.ApplicationId;
            _routes = routes;
            return AuthFailure.None;
        }
        finally { _gate.Release(); }
    }

    public async Task SignOutAsync(CancellationToken cancellationToken = default)
    {
        await _gate.WaitAsync(cancellationToken);
        try { var refresh = _refreshToken; Clear(); await api.LogoutAsync(refresh, cancellationToken); }
        finally { _gate.Release(); }
    }

    public void Clear()
    {
        _accessToken = null;
        _refreshToken = null;
        _applicationId = null;
        _routes = new HashSet<string>(StringComparer.Ordinal);
    }

#if DEBUG
    private void EnableVisualPreview(IEnumerable<string>? routes = null, TimeSpan? lifetime = null)
    {
        var payload = Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(
            "{\"exp\":" + DateTimeOffset.UtcNow.Add(lifetime ?? TimeSpan.FromHours(1)).ToUnixTimeSeconds() + "}"))
            .TrimEnd('=').Replace('+', '-').Replace('/', '_');
        _accessToken = "eyJhbGciOiJub25lIn0." + payload + ".local-preview";
        _refreshToken = null;
        _applicationId = "local-preview";
        _routes = new HashSet<string>(routes ?? MobileRoutes, StringComparer.Ordinal);
    }
#endif

    private static bool TryGetExpiration(string token, out DateTimeOffset expiresAt)
    {
        expiresAt = default;
        var parts = token.Split('.');
        if (parts.Length != 3) return false;
        try
        {
            var payload = parts[1].Replace('-', '+').Replace('_', '/');
            payload = payload.PadRight(payload.Length + (4 - payload.Length % 4) % 4, '=');
            using var json = JsonDocument.Parse(Convert.FromBase64String(payload));
            if (!json.RootElement.TryGetProperty("exp", out var exp) || !exp.TryGetInt64(out var seconds)) return false;
            expiresAt = DateTimeOffset.FromUnixTimeSeconds(seconds);
            return true;
        }
        catch (FormatException) { return false; }
        catch (JsonException) { return false; }
        catch (ArgumentOutOfRangeException) { return false; }
    }
}
