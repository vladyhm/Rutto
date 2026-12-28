-- Solo lectura en DEV. La pantalla existente usa Code=Operadores y Route=/Operadores.
SET NOCOUNT ON;
IF DB_NAME()<>N'MarVirtualDb_Dev' THROW 52100,N'Unexpected database',1;
SELECT a.Code AS ApplicationCode,s.Id AS ScreenId,s.Code,s.Route,s.Title,s.IsActive,
       COUNT(DISTINCT CASE WHEN r.ApplicationId=a.Id THEN rs.RoleId END) AS GrantedRoles,
       COUNT(DISTINCT CASE WHEN r.ApplicationId<>a.Id THEN rs.RoleId END) AS CrossApplicationRoles
FROM security.Screens s
JOIN security.Applications a ON a.Id=s.ApplicationId
LEFT JOIN security.RoleScreens rs ON rs.ScreenId=s.Id
LEFT JOIN security.Roles r ON r.Id=rs.RoleId
WHERE a.Code=N'RUTTO' AND s.Code=N'Operadores'
GROUP BY a.Code,s.Id,s.Code,s.Route,s.Title,s.IsActive;
