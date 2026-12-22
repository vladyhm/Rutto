SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Operacion_EventoJornada_List]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @JornadaId bigint
AS
BEGIN
    SET NOCOUNT ON;
    EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;
    IF @JornadaId IS NULL OR @JornadaId <= 0 THROW 52001, N'INVALID_REQUEST', 1;
    IF NOT EXISTS (SELECT 1 FROM [RUTTO].[Jornada] WHERE CompanyId = @CompanyId AND JornadaId = @JornadaId)
        THROW 52003, N'NOT_FOUND', 1;

    SELECT CONVERT(nvarchar(20), e.EventoId) AS Id,
           e.OcurridoEn,
           e.RecibidoEn,
           e.TipoEvento,
           CONVERT(nvarchar(20), e.ViajeId) AS ViajeId,
           CAST(NULL AS nvarchar(50)) AS ViajeCodigo,
           e.Latitud,
           e.Longitud,
           e.Observacion
    FROM [RUTTO].[EventoJornada] e
    WHERE e.CompanyId = @CompanyId AND e.JornadaId = @JornadaId
    ORDER BY e.OcurridoEn, e.EventoId;
END;
GO
