namespace Rutto.Services;

public sealed class AuthApiOptions
{
    public Uri BaseAddress { get; init; } = new("https://api-dev-rutto.mar-virtual.com:8443/api/");
    public string ApplicationCode { get; init; } = "RUTTOAPP";
}
