using System.Net;
using System.Net.Http.Json;
using System.Text;
using Microsoft.Extensions.Logging.Abstractions;
using Rutto.Models;
using Rutto.Services;
using Xunit;

namespace RuttoApp.Tests;

public sealed class AuthSessionTests
{
    private static readonly string AppId = Guid.Parse("740fa573-12b2-4cde-86c9-9a06d471b304").ToString();

    [Fact]
    public async Task Login_UsesRuttoApplicationCode_AndNeverAdmitsAfterUnauthorized()
    {
        string? applicationCode = null;
        string? userName = null;
        var handler = new StubHandler(async request =>
        {
            var payload = await request.Content!.ReadFromJsonAsync<LoginRequest>();
            userName = payload?.UserName;
            applicationCode = payload?.ApplicationCode;
            return new HttpResponseMessage(HttpStatusCode.Unauthorized);
        });
        var api = CreateApi(handler);

        var result = await api.LoginAsync("qa-user", "synthetic-password");

        Assert.Equal(AuthFailure.InvalidCredentials, result.Failure);
        Assert.Equal("qa-user", userName);
        Assert.Equal("RUTTOAPP", applicationCode);
    }

    [Fact]
    public async Task Login_MapsTransportFailureWithoutCreatingSession()
    {
        var handler = new StubHandler(_ => throw new HttpRequestException("synthetic transport failure"));
        var session = new AuthSessionService(CreateApi(handler));

        var result = await session.SignInAsync("synthetic-user", "synthetic-password");

        Assert.Equal(AuthFailure.Network, result);
        Assert.False(session.IsAuthenticated);
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task Login_RejectsSuccessResponseWithoutAccessToken()
    {
        var handler = new StubHandler(_ => Task.FromResult(Json(HttpStatusCode.OK, new { applicationCode = "RUTTOAPP" })));
        var session = new AuthSessionService(CreateApi(handler));

        var result = await session.SignInAsync("synthetic-user", "synthetic-password");

        Assert.Equal(AuthFailure.InvalidResponse, result);
        Assert.False(session.IsAuthenticated);
    }

    [Fact]
    public async Task Session_RejectsWrongApplicationIdentity()
    {
        var handler = new StubHandler(request => Task.FromResult(request.RequestUri!.AbsolutePath.EndsWith("/login", StringComparison.OrdinalIgnoreCase)
            ? Json(HttpStatusCode.OK, new { accessToken = Token(), refreshToken = "fake-refresh", applicationCode = "RUTTO" })
            : Json(HttpStatusCode.OK, new { applicationId = AppId, screens = new[] { new { route = "registro-jornada" } } })));
        var session = new AuthSessionService(CreateApi(handler));

        var result = await session.SignInAsync("synthetic-user", "synthetic-password");

        Assert.Equal(AuthFailure.InvalidResponse, result);
        Assert.False(session.IsAuthenticated);
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task Session_AllowsOnlyExactServerRoutes()
    {
        var handler = new StubHandler(request => Task.FromResult(request.RequestUri!.AbsolutePath.EndsWith("/login", StringComparison.OrdinalIgnoreCase)
            ? Json(HttpStatusCode.OK, new { accessToken = Token(), refreshToken = "fake-refresh", applicationCode = "RUTTOAPP" })
            : Json(HttpStatusCode.OK, new { applicationId = AppId, screens = new[] { new { route = "registro-jornada" }, new { route = "incidencias-extra" } } })));
        var session = new AuthSessionService(CreateApi(handler));

        var result = await session.SignInAsync("synthetic-user", "synthetic-password");

        Assert.Equal(AuthFailure.None, result);
        Assert.True(session.IsAllowed("registro-jornada"));
        Assert.False(session.IsAllowed("incidencias"));
        Assert.False(session.IsAllowed("incidencias-extra"));
    }

    [Fact]
    public async Task Session_DeniesWhenMyScreensReturnsUnauthorized()
    {
        var handler = new StubHandler(request => Task.FromResult(request.RequestUri!.AbsolutePath.EndsWith("/login", StringComparison.OrdinalIgnoreCase)
            ? Json(HttpStatusCode.OK, new { accessToken = Token(), applicationCode = "RUTTOAPP" })
            : new HttpResponseMessage(HttpStatusCode.Unauthorized)));
        var session = new AuthSessionService(CreateApi(handler));

        var result = await session.SignInAsync("synthetic-user", "synthetic-password");

        Assert.Equal(AuthFailure.Unauthorized, result);
        Assert.False(session.IsAuthenticated);
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task Session_DeniesEmptyOrMalformedScreens()
    {
        foreach (var body in new[] { "{\"applicationId\":\"" + AppId + "\",\"screens\":[]}", "{\"applicationId\":\"not-an-id\",\"screens\":[{\"route\":\"registro-jornada\"}]}" })
        {
            var handler = new StubHandler(request => Task.FromResult(request.RequestUri!.AbsolutePath.EndsWith("/login", StringComparison.OrdinalIgnoreCase)
                ? Json(HttpStatusCode.OK, new { accessToken = Token(), applicationCode = "RUTTOAPP" })
                : new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(body, Encoding.UTF8, "application/json") }));
            var session = new AuthSessionService(CreateApi(handler));

            var result = await session.SignInAsync("synthetic-user", "synthetic-password");

            Assert.NotEqual(AuthFailure.None, result);
            Assert.False(session.IsAuthenticated);
        }
    }

    [Fact]
    public void Session_ClearsAuthorizationAfterTokenExpiration()
    {
        var handler = new StubHandler(_ => Task.FromResult(new HttpResponseMessage(HttpStatusCode.Unauthorized)));
        var session = new AuthSessionService(CreateApi(handler));
        var field = typeof(AuthSessionService).GetField("_accessToken", System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic)!;
        var routesField = typeof(AuthSessionService).GetField("_routes", System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic)!;
        field.SetValue(session, Token(DateTimeOffset.UtcNow.AddMinutes(-1)));
        routesField.SetValue(session, new HashSet<string>(StringComparer.Ordinal) { "registro-jornada" });

        Assert.False(session.IsAuthenticated);
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task Session_RefreshesNearExpiry_RotatesTokensAndReloadsAuthorizedScreens()
    {
        string? sentRefreshToken = null;
        string? refreshApplicationCode = null;
        string? screensBearer = null;
        var handler = new StubHandler(async request =>
        {
            if (request.RequestUri!.AbsolutePath.EndsWith("/refresh", StringComparison.OrdinalIgnoreCase))
            {
                var body = await request.Content!.ReadFromJsonAsync<RefreshRequest>();
                sentRefreshToken = body?.RefreshToken;
                refreshApplicationCode = body?.ApplicationCode;
                return Json(HttpStatusCode.OK, new { accessToken = Token(), refreshToken = "rotated-refresh", applicationCode = "RUTTOAPP" });
            }

            screensBearer = request.Headers.Authorization?.Parameter;
            return Json(HttpStatusCode.OK, new { applicationId = AppId, screens = new[] { new { route = "Incidencias" } } });
        });
        var session = new AuthSessionService(CreateApi(handler));
        SetSession(session, Token(DateTimeOffset.UtcNow.AddSeconds(20)), "old-refresh", AppId, "registro-jornada");

        var isValid = await session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));

        Assert.True(isValid);
        Assert.Equal("old-refresh", sentRefreshToken);
        Assert.Equal("RUTTOAPP", refreshApplicationCode);
        Assert.Equal("rotated-refresh", GetPrivateField<string>(session, "_refreshToken"));
        Assert.Equal(GetPrivateField<string>(session, "_accessToken"), screensBearer);
        Assert.True(session.IsAllowed("incidencias"));
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task Session_DoesNotRefreshWhenAccessTokenIsStillFresh()
    {
        var requestCount = 0;
        var session = new AuthSessionService(CreateApi(new StubHandler(_ =>
        {
            requestCount++;
            return Task.FromResult(new HttpResponseMessage(HttpStatusCode.Unauthorized));
        })));
        SetSession(session, Token(DateTimeOffset.UtcNow.AddMinutes(10)), "fake-refresh", AppId, "registro-jornada");

        var isValid = await session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));

        Assert.True(isValid);
        Assert.Equal(0, requestCount);
        Assert.True(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task Session_ClearsAuthorizationWhenRefreshIsRejected()
    {
        var handler = new StubHandler(_ => Task.FromResult(new HttpResponseMessage(HttpStatusCode.Unauthorized)));
        var session = new AuthSessionService(CreateApi(handler));
        SetSession(session, Token(DateTimeOffset.UtcNow.AddSeconds(20)), "revoked-refresh", AppId, "registro-jornada");

        var isValid = await session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));

        Assert.False(isValid);
        Assert.False(session.IsAuthenticated);
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public void NewSessionStartsUnauthenticated()
    {
        var session = new AuthSessionService(CreateApi(new StubHandler(_ => Task.FromResult(new HttpResponseMessage(HttpStatusCode.Unauthorized)))));

        Assert.False(session.IsAuthenticated);
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Theory]
    [InlineData("//login/registro-jornada", true)]
    [InlineData("/incidencias?from=tab", false)]
    [InlineData("jornadas-registradas", false)]
    [InlineData("/incidencias-extra", false)]
    [InlineData("/unknown", false)]
    public void RoutePolicyRequiresExactAuthenticatedPermission(string location, bool canEnter)
    {
        var canNavigate = AuthRoutePolicy.CanNavigate(location, true, route => route == "registro-jornada");

        Assert.Equal(canEnter, canNavigate);
    }

    [Fact]
    public void RoutePolicyKeepsLoginPublicOnlyForAnonymousSession()
    {
        Assert.True(AuthRoutePolicy.CanNavigate("//login", false, _ => false));
        Assert.False(AuthRoutePolicy.CanNavigate("//login", true, _ => true));
    }

    private static AuthApiService CreateApi(HttpMessageHandler handler) => new(
        new HttpClient(handler), new AuthApiOptions(), NullLogger<AuthApiService>.Instance);

    private static HttpResponseMessage Json<T>(HttpStatusCode code, T value) => new(code)
    { Content = JsonContent.Create(value) };

    private static string Token(DateTimeOffset? expiresAt = null)
    {
        static string Encode(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');
        var header = Encode(Encoding.UTF8.GetBytes("{\"alg\":\"none\",\"typ\":\"JWT\"}"));
        var payload = Encode(Encoding.UTF8.GetBytes("{\"exp\":" + (expiresAt ?? DateTimeOffset.UtcNow.AddMinutes(10)).ToUnixTimeSeconds() + "}"));
        return header + "." + payload + ".signature";
    }

    private static void SetSession(AuthSessionService session, string token, string refreshToken, string applicationId, params string[] routes)
    {
        SetPrivateField(session, "_accessToken", token);
        SetPrivateField(session, "_refreshToken", refreshToken);
        SetPrivateField(session, "_applicationId", applicationId);
        SetPrivateField(session, "_routes", new HashSet<string>(routes, StringComparer.Ordinal));
    }

    private static void SetPrivateField<T>(AuthSessionService session, string name, T value) =>
        typeof(AuthSessionService).GetField(name, System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic)!.SetValue(session, value);

    private static T? GetPrivateField<T>(AuthSessionService session, string name) =>
        (T?)typeof(AuthSessionService).GetField(name, System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic)!.GetValue(session);

    private sealed class StubHandler(Func<HttpRequestMessage, Task<HttpResponseMessage>> responder) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) => responder(request);
    }
}
