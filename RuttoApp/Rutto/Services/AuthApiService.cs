using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Logging;
using Rutto.Models;

namespace Rutto.Services;

public sealed class AuthApiService(HttpClient client, AuthApiOptions options, ILogger<AuthApiService> logger)
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    internal string ApplicationCode => options.ApplicationCode;

    public async Task<AuthResult<LoginResponse>> LoginAsync(string userName, string password, CancellationToken cancellationToken = default)
    {
        try
        {
            using var response = await client.PostAsJsonAsync(new Uri(options.BaseAddress, "Auth/login"),
                new LoginRequest(userName, password, options.ApplicationCode), JsonOptions, cancellationToken);
            logger.LogInformation("Auth/login responded with HTTP {StatusCode}.", (int)response.StatusCode);
            if (response.StatusCode is HttpStatusCode.BadRequest or HttpStatusCode.Unauthorized)
                return AuthResult<LoginResponse>.Fail(AuthFailure.InvalidCredentials);
            if (!response.IsSuccessStatusCode) return AuthResult<LoginResponse>.Fail(AuthFailure.Server);
            var payload = await response.Content.ReadFromJsonAsync<LoginResponse>(JsonOptions, cancellationToken);
            return payload is not null && !string.IsNullOrWhiteSpace(payload.EffectiveAccessToken)
                ? AuthResult<LoginResponse>.Success(payload) : AuthResult<LoginResponse>.Fail(AuthFailure.InvalidResponse);
        }
        catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested) { return AuthResult<LoginResponse>.Fail(AuthFailure.Network); }
        catch (HttpRequestException) { return AuthResult<LoginResponse>.Fail(AuthFailure.Network); }
        catch (JsonException) { return AuthResult<LoginResponse>.Fail(AuthFailure.InvalidResponse); }
    }

    public async Task<AuthResult<MyScreensResponse>> GetMyScreensAsync(string accessToken, CancellationToken cancellationToken = default)
    {
        try
        {
            using var request = new HttpRequestMessage(HttpMethod.Get, new Uri(options.BaseAddress, "Auth/my-screens"));
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
            using var response = await client.SendAsync(request, cancellationToken);
            logger.LogInformation("Auth/my-screens responded with HTTP {StatusCode}.", (int)response.StatusCode);
            if (response.StatusCode == HttpStatusCode.Unauthorized) return AuthResult<MyScreensResponse>.Fail(AuthFailure.Unauthorized);
            if (!response.IsSuccessStatusCode) return AuthResult<MyScreensResponse>.Fail(AuthFailure.Server);
            var payload = await response.Content.ReadFromJsonAsync<MyScreensResponse>(JsonOptions, cancellationToken);
            return payload?.Screens is not null ? AuthResult<MyScreensResponse>.Success(payload) : AuthResult<MyScreensResponse>.Fail(AuthFailure.InvalidResponse);
        }
        catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested) { return AuthResult<MyScreensResponse>.Fail(AuthFailure.Network); }
        catch (HttpRequestException) { return AuthResult<MyScreensResponse>.Fail(AuthFailure.Network); }
        catch (JsonException) { return AuthResult<MyScreensResponse>.Fail(AuthFailure.InvalidResponse); }
    }

    public async Task<AuthResult<LoginResponse>> RefreshAsync(string refreshToken, CancellationToken cancellationToken = default)
    {
        try
        {
            using var response = await client.PostAsJsonAsync(new Uri(options.BaseAddress, "Auth/refresh"),
                new RefreshRequest(refreshToken, options.ApplicationCode), JsonOptions, cancellationToken);
            if (response.StatusCode == HttpStatusCode.Unauthorized) return AuthResult<LoginResponse>.Fail(AuthFailure.Unauthorized);
            if (!response.IsSuccessStatusCode) return AuthResult<LoginResponse>.Fail(AuthFailure.Server);
            var payload = await response.Content.ReadFromJsonAsync<LoginResponse>(JsonOptions, cancellationToken);
            return payload is not null && !string.IsNullOrWhiteSpace(payload.EffectiveAccessToken) && !string.IsNullOrWhiteSpace(payload.RefreshToken)
                ? AuthResult<LoginResponse>.Success(payload) : AuthResult<LoginResponse>.Fail(AuthFailure.InvalidResponse);
        }
        catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested) { return AuthResult<LoginResponse>.Fail(AuthFailure.Network); }
        catch (HttpRequestException) { return AuthResult<LoginResponse>.Fail(AuthFailure.Network); }
        catch (JsonException) { return AuthResult<LoginResponse>.Fail(AuthFailure.InvalidResponse); }
    }

    public async Task LogoutAsync(string? refreshToken, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(refreshToken)) return;
        try
        {
            using var response = await client.PostAsJsonAsync(new Uri(options.BaseAddress, "Auth/logout"),
                new RefreshRequest(refreshToken, options.ApplicationCode), JsonOptions, cancellationToken);
            logger.LogInformation("Auth/logout responded with HTTP {StatusCode}.", (int)response.StatusCode);
        }
        catch (HttpRequestException) { logger.LogInformation("Auth/logout failed at transport level."); }
        catch (OperationCanceledException) { logger.LogInformation("Auth/logout was cancelled."); }
    }
}
