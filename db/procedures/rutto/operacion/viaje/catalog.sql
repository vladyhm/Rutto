-- Procedures for SPEC 06; execute only after DEV schema identity and target are verified.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Operacion_Viaje_Confirm]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @OperadorId bigint,
    @UnidadId bigint,
    @RutaId bigint,
    @InicioProgramadoEn datetime2(3),
    @FinProgramadoEn datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;

        IF @OperadorId IS NULL OR @OperadorId <= 0 OR @UnidadId IS NULL OR @UnidadId <= 0
           OR @RutaId IS NULL OR @RutaId <= 0 OR @InicioProgramadoEn IS NULL
           OR @FinProgramadoEn IS NULL OR @FinProgramadoEn <= @InicioProgramadoEn
            THROW 52001, N'INVALID_REQUEST', 1;

        DECLARE @LockResult int;
        DECLARE @LockResource nvarchar(255) = N'RUTTO.Operacion.Viaje.' + CONVERT(nvarchar(36), @CompanyId);
        EXEC @LockResult = sys.sp_getapplock
            @Resource = @LockResource, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @LockResult < 0
            THROW 52005, N'UNAVAILABLE', 1;

        IF NOT EXISTS (SELECT 1 FROM [RUTTO].[Operador] WITH (UPDLOCK, HOLDLOCK)
                       WHERE CompanyId = @CompanyId AND OperadorId = @OperadorId AND Activo = 1)
           OR NOT EXISTS (SELECT 1 FROM [RUTTO].[Unidad] WITH (UPDLOCK, HOLDLOCK)
                          WHERE CompanyId = @CompanyId AND UnidadId = @UnidadId AND Activa = 1)
           OR NOT EXISTS (SELECT 1 FROM [RUTTO].[Ruta] WITH (UPDLOCK, HOLDLOCK)
                          WHERE CompanyId = @CompanyId AND RutaId = @RutaId AND Activa = 1)
            THROW 52003, N'NOT_FOUND', 1;

        DECLARE @JornadaId bigint;
        DECLARE @ViajeId bigint;
        DECLARE @Created bit = 0;

        SELECT TOP (1) @JornadaId = j.JornadaId, @ViajeId = v.ViajeId
        FROM [RUTTO].[Jornada] j WITH (UPDLOCK, HOLDLOCK)
        JOIN [RUTTO].[Viaje] v WITH (UPDLOCK, HOLDLOCK)
          ON v.CompanyId = j.CompanyId AND v.JornadaId = j.JornadaId
        WHERE j.CompanyId = @CompanyId AND j.OperadorId = @OperadorId AND j.UnidadId = @UnidadId
          AND v.RutaId = @RutaId AND v.InicioProgramadoEn = @InicioProgramadoEn
          AND v.FinProgramadoEn = @FinProgramadoEn AND j.InicioEn = @InicioProgramadoEn
        ORDER BY v.ViajeId;

        IF @ViajeId IS NULL
        BEGIN
            IF EXISTS (
                SELECT 1
                FROM [RUTTO].[Viaje] v WITH (UPDLOCK, HOLDLOCK)
                JOIN [RUTTO].[Jornada] j WITH (UPDLOCK, HOLDLOCK)
                  ON j.CompanyId = v.CompanyId AND j.JornadaId = v.JornadaId
                WHERE v.CompanyId = @CompanyId
                  AND (j.OperadorId = @OperadorId OR j.UnidadId = @UnidadId)
                  AND @InicioProgramadoEn < v.FinProgramadoEn
                  AND @FinProgramadoEn > v.InicioProgramadoEn
            )
                THROW 52004, N'CONFLICT', 1;

            INSERT [RUTTO].[Jornada] (CompanyId, OperadorId, UnidadId, InicioEn, FinEn, Estado)
            VALUES (@CompanyId, @OperadorId, @UnidadId, @InicioProgramadoEn, NULL, N'Abierta');
            SET @JornadaId = CONVERT(bigint, SCOPE_IDENTITY());

            INSERT [RUTTO].[Viaje] (CompanyId, JornadaId, RutaId, Estado, InicioProgramadoEn, FinProgramadoEn, InicioRealEn, FinRealEn)
            VALUES (@CompanyId, @JornadaId, @RutaId, N'Programado', @InicioProgramadoEn, @FinProgramadoEn, NULL, NULL);
            SET @ViajeId = CONVERT(bigint, SCOPE_IDENTITY());
            SET @Created = 1;
        END;

        COMMIT TRANSACTION;

        SELECT CONVERT(nvarchar(20), JornadaId) AS Id,
               CONVERT(nvarchar(20), OperadorId) AS OperadorId,
               CONVERT(nvarchar(20), UnidadId) AS UnidadId,
               InicioEn, FinEn, Estado
        FROM [RUTTO].[Jornada] WHERE CompanyId = @CompanyId AND JornadaId = @JornadaId;

        SELECT CONVERT(nvarchar(20), ViajeId) AS Id,
               CONVERT(nvarchar(20), JornadaId) AS JornadaId,
               CONVERT(nvarchar(20), RutaId) AS RutaId,
               InicioProgramadoEn, FinProgramadoEn, InicioRealEn, FinRealEn, Estado
        FROM [RUTTO].[Viaje] WHERE CompanyId = @CompanyId AND ViajeId = @ViajeId;

        SELECT @Created AS Created;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Operacion_Viaje_List]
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

    SELECT CONVERT(nvarchar(20), v.ViajeId) AS Id,
           CAST(NULL AS nvarchar(50)) AS Codigo,
           CONVERT(nvarchar(20), r.RutaId) AS RutaId,
           r.CodigoRuta AS RutaCodigo,
           origen.Nombre AS OrigenNombre,
           destino.Nombre AS DestinoNombre,
           CONVERT(nvarchar(20), j.OperadorId) AS OperadorId,
           o.NombreCompleto AS OperadorNombre,
           o.CodigoOperador AS OperadorCodigo,
           CONVERT(nvarchar(20), j.UnidadId) AS UnidadId,
           u.CodigoUnidad AS UnidadCodigo,
           u.Placas AS UnidadPlacas,
           v.InicioProgramadoEn,
           v.FinProgramadoEn,
           v.InicioRealEn,
           v.FinRealEn,
           r.DistanciaEstimadaKm,
           r.DuracionEstimadaMinutos,
           v.Estado
    FROM [RUTTO].[Viaje] v
    JOIN [RUTTO].[Jornada] j ON j.CompanyId = v.CompanyId AND j.JornadaId = v.JornadaId
    JOIN [RUTTO].[Operador] o ON o.CompanyId = j.CompanyId AND o.OperadorId = j.OperadorId
    JOIN [RUTTO].[Unidad] u ON u.CompanyId = j.CompanyId AND u.UnidadId = j.UnidadId
    JOIN [RUTTO].[Ruta] r ON r.CompanyId = v.CompanyId AND r.RutaId = v.RutaId
    JOIN [RUTTO].[Ubicacion] origen ON origen.CompanyId = r.CompanyId AND origen.UbicacionId = r.OrigenUbicacionId
    JOIN [RUTTO].[Ubicacion] destino ON destino.CompanyId = r.CompanyId AND destino.UbicacionId = r.DestinoUbicacionId
    WHERE v.CompanyId = @CompanyId
      AND (@Search IS NULL OR CHARINDEX(@Search, r.CodigoRuta) > 0
        OR CHARINDEX(@Search, o.NombreCompleto) > 0 OR CHARINDEX(@Search, u.CodigoUnidad) > 0
        OR CHARINDEX(@Search, CONVERT(nvarchar(20), v.ViajeId)) > 0)
    ORDER BY v.InicioProgramadoEn, v.ViajeId;
END;
GO
