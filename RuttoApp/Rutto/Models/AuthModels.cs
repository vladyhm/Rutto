using System.Text.Json.Serialization;

namespace Rutto.Models;

public sealed record LoginRequest(
    [property: JsonPropertyName("userName")] string UserName,
    [property: JsonPropertyName("password")] string Password,
    [property: JsonPropertyName("applicationCode")] string ApplicationCode);

public sealed class LoginResponse
{
    [JsonPropertyName("accessToken")] public string? AccessToken { get; init; }
    [JsonPropertyName("token")] public string? Token { get; init; }
    [JsonPropertyName("refreshToken")] public string? RefreshToken { get; init; }
    [JsonPropertyName("applicationCode")] public string? ApplicationCode { get; init; }
    [JsonPropertyName("applicationId")] public string? ApplicationId { get; init; }
    [JsonIgnore] public string? EffectiveAccessToken => string.IsNullOrWhiteSpace(AccessToken) ? Token : AccessToken;
}

public sealed record RefreshRequest(
    [property: JsonPropertyName("refreshToken")] string RefreshToken,
    [property: JsonPropertyName("applicationCode")] string ApplicationCode);

public sealed class MyScreensResponse
{
    [JsonPropertyName("applicationId")] public string? ApplicationId { get; init; }
    [JsonPropertyName("screens")] public IReadOnlyList<AuthorizedScreen>? Screens { get; init; }
}

public sealed class AuthorizedScreen
{
    [JsonPropertyName("route")] public string? Route { get; init; }
}

public enum AuthFailure { None, InvalidCredentials, Unauthorized, Network, InvalidResponse, Server }

public sealed record AuthResult<T>(T? Value, AuthFailure Failure)
{
    public bool IsSuccess => Failure == AuthFailure.None && Value is not null;
    public static AuthResult<T> Success(T value) => new(value, AuthFailure.None);
    public static AuthResult<T> Fail(AuthFailure failure) => new(default, failure);
}
