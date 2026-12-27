using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Net;
using System.Text.Json;
using Microsoft.Extensions.Logging.Abstractions;
using Rutto.Models;
using Rutto.Services;
using Xunit;

namespace RuttoApp.Tests;

public sealed class JornadaApiServiceTests
{
    [Fact]
    public async Task CurrentJourney_SendsBearerOnRequestMessage()
    {
        AuthenticationHeaderValue? authorization = null;
        var client = new HttpClient(new StubHandler(request =>
        {
            authorization = request.Headers.Authorization;
            return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK) { Content = JsonContent.Create(new JornadaActualResponse()) });
        }));
        var service = new JornadaApiService(client, new AuthApiOptions());

        await service.GetCurrentAsync("synthetic-access-token");

        Assert.Equal("Bearer", authorization?.Scheme);
        Assert.Equal("synthetic-access-token", authorization?.Parameter);
    }

    [Fact]
    public async Task CurrentJourney_ParsesEmptyAssignmentFromProposedContract()
    {
        var client = new HttpClient(new StubHandler(_ => Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
        {
            Content = JsonContent.Create(new JornadaActualResponse
            {
                Assignment = null,
                AllowedActions = []
            })
        })));
        var service = new JornadaApiService(client, new AuthApiOptions());

        var result = await service.GetCurrentAsync("synthetic-access-token");

        Assert.True(result.IsSuccess);
        Assert.Null(result.Value?.Assignment);
        Assert.Empty(result.Value?.AllowedActions ?? []);
    }

    [Fact]
    public async Task CurrentJourney_MapsUnavailableHttpResponse()
    {
        var client = new HttpClient(new StubHandler(_ => Task.FromResult(new HttpResponseMessage(HttpStatusCode.ServiceUnavailable))));
        var service = new JornadaApiService(client, new AuthApiOptions());

        var result = await service.GetCurrentAsync("synthetic-access-token");

        Assert.Equal(JornadaApiFailure.Unavailable, result.Failure);
    }

    [Fact]
    public void OfflineScopeUsesStableSubjectClaimAndDoesNotFallBackToMissingIdentity()
    {
        Assert.Equal("operator-123", AuthSessionService.ExtractOfflineScopeId(CreateToken("{\"sub\":\"operator-123\"}")));
        Assert.Null(AuthSessionService.ExtractOfflineScopeId(CreateToken("{\"role\":\"operator\"}")));
        Assert.Null(AuthSessionService.ExtractOfflineScopeId("not-a-jwt"));
    }

    [Fact]
    public async Task CurrentJourneySessionOverloadRefreshesSessionGuardAndSendsBearer()
    {
        var applicationId = Guid.NewGuid().ToString();
        var accessToken = CreateToken($"{{\"sub\":\"operator-123\",\"exp\":{DateTimeOffset.UtcNow.AddHours(1).ToUnixTimeSeconds()}}}");
        AuthenticationHeaderValue? requestAuthorization = null;
        var client = new HttpClient(new StubHandler(request =>
        {
            var path = request.RequestUri!.AbsolutePath;
            if (path.EndsWith("/Auth/login", StringComparison.OrdinalIgnoreCase))
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new LoginResponse { AccessToken = accessToken, RefreshToken = "synthetic-refresh", ApplicationCode = "RUTTOAPP", ApplicationId = applicationId })
                });
            if (path.EndsWith("/Auth/my-screens", StringComparison.OrdinalIgnoreCase))
                return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new MyScreensResponse { ApplicationId = applicationId, Screens = [new AuthorizedScreen { Route = "registro-jornada" }] })
                });
            requestAuthorization = request.Headers.Authorization;
            return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK) { Content = JsonContent.Create(new JornadaActualResponse()) });
        }));
        var options = new AuthApiOptions();
        var authApi = new AuthApiService(client, options, NullLogger<AuthApiService>.Instance);
        var session = new AuthSessionService(authApi);
        Assert.Equal(AuthFailure.None, await session.SignInAsync("demo", "demo"));
        var jornadaApi = new JornadaApiService(client, options);

        var result = await jornadaApi.GetCurrentAsync(session);

        Assert.True(result.IsSuccess);
        Assert.Equal("Bearer", requestAuthorization?.Scheme);
        Assert.Equal(accessToken, requestAuthorization?.Parameter);
        Assert.Equal("operator-123", session.GetOfflineScopeId());
    }

    [Fact]
    public async Task PostActionSessionOverloadRefreshesBearerAndPreservesOperationId()
    {
        var applicationId = Guid.NewGuid().ToString();
        var oldAccessToken = CreateToken($"{{\"sub\":\"operator-123\",\"exp\":{DateTimeOffset.UtcNow.AddSeconds(30).ToUnixTimeSeconds()}}}");
        var newAccessToken = CreateToken($"{{\"sub\":\"operator-123\",\"exp\":{DateTimeOffset.UtcNow.AddHours(1).ToUnixTimeSeconds()}}}");
        AuthenticationHeaderValue? actionAuthorization = null;
        string? actionBody = null;
        var client = new HttpClient(new StubHandler(async request =>
        {
            var path = request.RequestUri!.AbsolutePath;
            if (path.EndsWith("/Auth/login", StringComparison.OrdinalIgnoreCase))
                return new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new LoginResponse { AccessToken = oldAccessToken, RefreshToken = "synthetic-refresh-1", ApplicationCode = "RUTTOAPP", ApplicationId = applicationId })
                };
            if (path.EndsWith("/Auth/my-screens", StringComparison.OrdinalIgnoreCase))
                return new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new MyScreensResponse { ApplicationId = applicationId, Screens = [new AuthorizedScreen { Route = "registro-jornada" }] })
                };
            if (path.EndsWith("/Auth/refresh", StringComparison.OrdinalIgnoreCase))
                return new HttpResponseMessage(HttpStatusCode.OK)
                {
                    Content = JsonContent.Create(new LoginResponse { AccessToken = newAccessToken, RefreshToken = "synthetic-refresh-2", ApplicationCode = "RUTTOAPP", ApplicationId = applicationId })
                };

            actionAuthorization = request.Headers.Authorization;
            actionBody = await request.Content!.ReadAsStringAsync();
            return new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = JsonContent.Create(new JornadaActionResponse
                {
                    OperationId = Guid.Parse("f57e5d10-567b-4c12-b4a0-74d0b77f971f"),
                    Event = JsonDocument.Parse("{}").RootElement,
                    FlowState = "active"
                })
            };
        }));
        var options = new AuthApiOptions();
        var session = new AuthSessionService(new AuthApiService(client, options, NullLogger<AuthApiService>.Instance));
        Assert.Equal(AuthFailure.None, await session.SignInAsync("demo", "demo"));
        var jornadaApi = new JornadaApiService(client, options);
        var requestBody = new JornadaActionRequest
        {
            OperationId = Guid.Parse("f57e5d10-567b-4c12-b4a0-74d0b77f971f"),
            Action = JornadaAction.InicioJornada,
            OccurredAt = DateTimeOffset.UtcNow
        };

        var result = await jornadaApi.PostActionAsync("DEMO-J-001", session, requestBody);

        Assert.True(result.IsSuccess);
        Assert.Equal("Bearer", actionAuthorization?.Scheme);
        Assert.Equal(newAccessToken, actionAuthorization?.Parameter);
        Assert.Contains("f57e5d10-567b-4c12-b4a0-74d0b77f971f", actionBody);
        Assert.Equal(requestBody.OperationId, result.Value?.OperationId);
        Assert.Equal("operator-123", session.GetOfflineScopeId());
    }

    private static string CreateToken(string payload)
    {
        static string Encode(string value) => Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(value)).TrimEnd('=').Replace('+', '-').Replace('/', '_');
        return $"{Encode("{}")}.{Encode(payload)}.synthetic";
    }

    [Theory]
    [InlineData(HttpStatusCode.Unauthorized, JornadaApiFailure.Unauthorized)]
    [InlineData(HttpStatusCode.Forbidden, JornadaApiFailure.Forbidden)]
    [InlineData(HttpStatusCode.NotFound, JornadaApiFailure.NotFound)]
    [InlineData(HttpStatusCode.BadRequest, JornadaApiFailure.InvalidRequest)]
    [InlineData(HttpStatusCode.Conflict, JornadaApiFailure.Conflict)]
    [InlineData(HttpStatusCode.ServiceUnavailable, JornadaApiFailure.Unavailable)]
    public void MapsContractStatuses(HttpStatusCode status, JornadaApiFailure expected) => Assert.Equal(expected, JornadaApiService.Map(status));

    private sealed class StubHandler(Func<HttpRequestMessage, Task<HttpResponseMessage>> responder) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) => responder(request);
    }
}


