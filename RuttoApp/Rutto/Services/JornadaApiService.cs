using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Rutto.Models;

namespace Rutto.Services;

public enum JornadaApiFailure { None, Unauthorized, Forbidden, NotFound, InvalidRequest, Conflict, Unavailable, Server, Network, InvalidResponse }

public sealed record JornadaApiResult<T>(T? Value, JornadaApiFailure Failure)
{
    public bool IsSuccess => Failure == JornadaApiFailure.None && Value is not null;
    public static JornadaApiResult<T> Success(T value) => new(value, JornadaApiFailure.None);
    public static JornadaApiResult<T> Fail(JornadaApiFailure failure) => new(default, failure);
}

/// <summary>Client for the proposed SPEC09 contract. Paths remain provisional until T003.</summary>
public sealed class JornadaApiService(HttpClient client, AuthApiOptions options)
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    public const string CurrentJourneyPath = "rutto/mobile/jornada/actual";
    public static string ActionPath(string jornadaId) => $"rutto/mobile/jornadas/{Uri.EscapeDataString(jornadaId)}/actions";

    public Task<JornadaApiResult<JornadaActualResponse>> GetCurrentAsync(string accessToken, CancellationToken cancellationToken = default) =>
        SendAsync<JornadaActualResponse>(HttpMethod.Get, CurrentJourneyPath, accessToken, null, cancellationToken);

    public async Task<JornadaApiResult<JornadaActualResponse>> GetCurrentAsync(AuthSessionService session, CancellationToken cancellationToken = default)
    {
        var token = await session.GetValidAccessTokenForJornadaAsync(cancellationToken);
        return string.IsNullOrWhiteSpace(token)
            ? JornadaApiResult<JornadaActualResponse>.Fail(JornadaApiFailure.Unauthorized)
            : await GetCurrentAsync(token, cancellationToken);
    }

    public Task<JornadaApiResult<JornadaActionResponse>> PostActionAsync(string jornadaId, string accessToken, JornadaActionRequest body, CancellationToken cancellationToken = default) =>
        SendAsync<JornadaActionResponse>(HttpMethod.Post, ActionPath(jornadaId), accessToken, body, cancellationToken);

    public async Task<JornadaApiResult<JornadaActionResponse>> PostActionAsync(string jornadaId, AuthSessionService session, JornadaActionRequest body, CancellationToken cancellationToken = default)
    {
        var token = await session.GetValidAccessTokenForJornadaAsync(cancellationToken);
        return string.IsNullOrWhiteSpace(token)
            ? JornadaApiResult<JornadaActionResponse>.Fail(JornadaApiFailure.Unauthorized)
            : await PostActionAsync(jornadaId, token, body, cancellationToken);
    }

    private async Task<JornadaApiResult<T>> SendAsync<T>(HttpMethod method, string path, string accessToken, object? body, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(accessToken)) return JornadaApiResult<T>.Fail(JornadaApiFailure.Unauthorized);
        try
        {
            using var request = new HttpRequestMessage(method, new Uri(options.BaseAddress, path));
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
            if (body is not null) request.Content = JsonContent.Create(body, options: JsonOptions);
            using var response = await client.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode) return JornadaApiResult<T>.Fail(Map(response.StatusCode));
            var payload = await response.Content.ReadFromJsonAsync<T>(JsonOptions, cancellationToken);
            return payload is null ? JornadaApiResult<T>.Fail(JornadaApiFailure.InvalidResponse) : JornadaApiResult<T>.Success(payload);
        }
        catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested) { return JornadaApiResult<T>.Fail(JornadaApiFailure.Network); }
        catch (HttpRequestException) { return JornadaApiResult<T>.Fail(JornadaApiFailure.Network); }
        catch (JsonException) { return JornadaApiResult<T>.Fail(JornadaApiFailure.InvalidResponse); }
    }

    public static JornadaApiFailure Map(HttpStatusCode status) => status switch
    {
        HttpStatusCode.Unauthorized => JornadaApiFailure.Unauthorized,
        HttpStatusCode.Forbidden => JornadaApiFailure.Forbidden,
        HttpStatusCode.NotFound => JornadaApiFailure.NotFound,
        HttpStatusCode.BadRequest => JornadaApiFailure.InvalidRequest,
        HttpStatusCode.Conflict => JornadaApiFailure.Conflict,
        HttpStatusCode.RequestTimeout => JornadaApiFailure.Unavailable,
        HttpStatusCode.TooManyRequests => JornadaApiFailure.Unavailable,
        HttpStatusCode.ServiceUnavailable => JornadaApiFailure.Unavailable,
        _ when (int)status >= 500 => JornadaApiFailure.Server,
        _ when (status == HttpStatusCode.OK) => JornadaApiFailure.None,
        _ => JornadaApiFailure.Server
    };
}
