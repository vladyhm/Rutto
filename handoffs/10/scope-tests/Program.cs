using System.Security.Claims;
using Mantarraya.Auth.Api.Models.RuttoCatalog;

var company = Guid.NewGuid();
var user = Guid.NewGuid();
var application = Guid.NewGuid();
ClaimsPrincipal Principal(string app = "RUTTO", bool companyClaim = true, bool admin = false)
{
    var claims = new List<Claim> {
        new("applicationCode", app), new("applicationId", application.ToString()),
        new(ClaimTypes.NameIdentifier, user.ToString())
    };
    if (companyClaim) claims.Add(new Claim("companyId", company.ToString()));
    if (admin) claims.Add(new Claim(ClaimTypes.Role, "Administrador"));
    return new ClaimsPrincipal(new ClaimsIdentity(claims, "test"));
}
void Check(bool result, string name)
{
    if (!result) throw new Exception("FAIL " + name);
    Console.WriteLine("PASS " + name);
}
Check(CatalogScope.FromIdentity(Principal()) is not null, "operator identity");
Check(CatalogScope.FromClaims(Principal()) is null, "no general admin access");
Check(CatalogScope.FromClaims(Principal(admin: true)) is not null, "admin scope");
Check(CatalogScope.FromIdentity(Principal("RUTTOAPP")) is null, "reject mobile application");
Check(CatalogScope.FromIdentity(Principal(companyClaim: false)) is null, "reject missing company");
