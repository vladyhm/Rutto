SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Operacion_Jornada_List]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Search nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;
    SET @Search = NULLIF(TRIM(@Search), N'');
    IF DATALENGTH(@Search) > 8000 THROW 52001, N'INVALID_REQUEST', 1;

    SELECT CONVERT(nvarchar(20), j.JornadaId) AS Id,
           CAST(NULL AS nvarchar(50)) AS Codigo,
           j.Estado,
           CONVERT(nvarchar(20), j.OperadorId) AS OperadorId,
           o.NombreCompleto AS OperadorNombre,
           o.CodigoOperador AS OperadorCodigo,
           CONVERT(nvarchar(20), j.UnidadId) AS UnidadId,
           u.CodigoUnidad AS UnidadCodigo,
           CONCAT(u.Marca, N' ', u.Modelo, N' · ', u.Placas) AS UnidadEtiqueta,
           j.InicioEn,
           j.FinEn,
           CONVERT(nvarchar(20), v.ViajeId) AS ViajeId,
           CAST(NULL AS nvarchar(50)) AS ViajeCodigo
    FROM [RUTTO].[Jornada] j
    JOIN [RUTTO].[Operador] o ON o.CompanyId = j.CompanyId AND o.OperadorId = j.OperadorId
    JOIN [RUTTO].[Unidad] u ON u.CompanyId = j.CompanyId AND u.UnidadId = j.UnidadId
    OUTER APPLY (
        SELECT TOP (1) trip.ViajeId
        FROM [RUTTO].[Viaje] trip
        WHERE trip.CompanyId = j.CompanyId AND trip.JornadaId = j.JornadaId
        ORDER BY trip.InicioProgramadoEn, trip.ViajeId
    ) v
    WHERE j.CompanyId = @CompanyId
      AND (@Search IS NULL OR CHARINDEX(@Search, o.NombreCompleto) > 0
        OR CHARINDEX(@Search, u.CodigoUnidad) > 0 OR CHARINDEX(@Search, CONVERT(nvarchar(20), j.JornadaId)) > 0)
    ORDER BY j.InicioEn, j.JornadaId;
END;
GO
