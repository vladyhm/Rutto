-- Inventario agregado, solo lectura. No habilita cuentas ni compañías.
SET NOCOUNT ON;
IF DB_NAME()<>N'MarVirtualDb_Dev' THROW 52100,N'Unexpected database',1;
SELECT c.Id AS GeneralCompanyId,c.Name,a.Code AS ApplicationCode,
       COUNT(DISTINCT o.UserId) AS OperadoresConCuenta
FROM security.GeneralCompanies c
JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code IN (N'RUTTO',N'RUTTOAPP') AND a.IsActive=1
LEFT JOIN RUTTO.Operador o ON o.CompanyId=c.Id AND o.Activo=1 AND a.Code=N'RUTTOAPP'
WHERE c.IsActive=1
GROUP BY c.Id,c.Name,a.Code ORDER BY c.Name,a.Code;
-- Los administradores web requieren asignación explícita por compañía.
-- No inferir acceso web a partir de un operador ni habilitar todas las cuentas.
