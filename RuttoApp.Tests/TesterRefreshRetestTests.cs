using System.Net;
using System.Net.Http.Json;
using System.Text;
using Microsoft.Extensions.Logging.Abstractions;
using Rutto.Models;
using Rutto.Services;
using Xunit;

namespace RuttoApp.Tests;

// Independent Tester retests. Only in-memory handlers and synthetic JWT/refresh values are used.
public sealed class TesterRefreshRetestTests
{
    private static readonly string AppId = "740fa573-12b2-4cde-86c9-9a06d471b304";

    [Fact]
    public async Task TesterRetest_NearExpiryRefreshRotatesTokensAndReloadsScreens()
    {
        string? refreshBodyToken = null;
        string? screensBearer = null;
        var handler = new RetestHandler(async request =>
        {
            if (request.RequestUri!.AbsolutePath.EndsWith("/refresh", StringComparison.OrdinalIgnoreCase))
            {
                var body = await request.Content!.ReadFromJsonAsync<RefreshRequest>();
                refreshBodyToken = body?.RefreshToken;
                Assert.Equal("RUTTOAPP", body?.ApplicationCode);
                return Json(HttpStatusCode.OK, new
                {
                    accessToken = Jwt(DateTimeOffset.UtcNow.AddMinutes(10)),
                    refreshToken = "tester-rotated-refresh",
                    applicationCode = "RUTTOAPP"
                });
            }

            Assert.EndsWith("/Auth/my-screens", request.RequestUri!.AbsolutePath, StringComparison.OrdinalIgnoreCase);
            screensBearer = request.Headers.Authorization?.Parameter;
            return Json(HttpStatusCode.OK, new
            {
                applicationId = AppId,
                screens = new[] { new { route = "incidencias" } }
            });
        });
        var session = CreateSession(handler);
        Seed(session, Jwt(DateTimeOffset.UtcNow.AddSeconds(15)), "tester-old-refresh", "registro-jornada");

        var result = await session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));

        Assert.True(result);
        Assert.Equal("tester-old-refresh", refreshBodyToken);
        Assert.Equal("tester-rotated-refresh", Field<string>(session, "_refreshToken"));
        Assert.Equal(Field<string>(session, "_accessToken"), screensBearer);
        Assert.True(session.IsAllowed("incidencias"));
        Assert.False(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task TesterRetest_FreshAccessTokenDoesNotCallRefreshOrScreens()
    {
        var requestCount = 0;
        var session = CreateSession(new RetestHandler(_ =>
        {
            requestCount++;
            return Task.FromResult(new HttpResponseMessage(HttpStatusCode.Unauthorized));
        }));
        Seed(session, Jwt(DateTimeOffset.UtcNow.AddMinutes(15)), "tester-unused-refresh", "registro-jornada");

        var result = await session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));

        Assert.True(result);
        Assert.Equal(0, requestCount);
        Assert.True(session.IsAllowed("registro-jornada"));
    }

    [Fact]
    public async Task TesterRetest_RefreshUnauthorizedClearsSessionAndRoutes()
    {
        var requestCount = 0;
        var handler = new RetestHandler(request =>
        {
            requestCount++;
            Assert.EndsWith("/Auth/refresh", request.RequestUri!.AbsolutePath, StringComparison.OrdinalIgnoreCase);
            return Task.FromResult(new HttpResponseMessage(HttpStatusCode.Unauthorized));
        });
        var session = CreateSession(handler);
        Seed(session, Jwt(DateTimeOffset.UtcNow.AddSeconds(15)), "tester-revoked-refresh", "registro-jornada", "incidencias");

        var result = await session.RefreshIfNeededAsync(TimeSpan.FromMinutes(2));

        Assert.False(result);
        Assert.Equal(1, requestCount);
        Assert.False(session.IsAuthenticated);
        Assert.Empty(session.AuthorizedRoutes);
        Assert.False(session.IsAllowed("registro-jornada"));
        Assert.False(session.IsAllowed("incidencias"));
    }

    private static AuthSessionService CreateSession(HttpMessageHandler handler) => new(
        new AuthApiService(new HttpClient(handler), new AuthApiOptions(), NullLogger<AuthApiService>.Instance));

    private static HttpResponseMessage Json<T>(HttpStatusCode status, T body) => new(status)
    { Content = JsonContent.Create(body) };

    private static string Jwt(DateTimeOffset? expiry = null)
    {
        static string Encode(string text) => Convert.ToBase64String(Encoding.UTF8.GetBytes(text))
            .TrimEnd('=').Replace('+', '-').Replace('/', '_');
        var header = Encode("{\"alg\":\"none\",\"typ\":\"JWT\"}");
        var payload = Encode("{\"exp\":" + (expiry ?? DateTimeOffset.UtcNow.AddMinutes(10)).ToUnixTimeSeconds() + "}");
        return header + "." + payload + ".synthetic";
    }

    private static void Seed(AuthSessionService session, string token, string refresh, params string[] routes)
    {
        Set(session, "_accessToken", token);
        Set(session, "_refreshToken", refresh);
        Set(session, "_applicationId", AppId);
        Set(session, "_routes", new HashSet<string>(routes, StringComparer.Ordinal));
    }

    private static void Set(AuthSessionService session, string name, object value) =>
        typeof(AuthSessionService).GetField(name, System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic)!
            .SetValue(session, value);

    private static T? Field<T>(AuthSessionService session, string name) =>
        (T?)typeof(AuthSessionService).GetField(name, System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic)!
            .GetValue(session);

    private sealed class RetestHandler(Func<HttpRequestMessage, Task<HttpResponseMessage>> respond) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) => respond(request);
    }
}
