-- Keep this SET batch and the module batches on the same SQL connection.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Ruta_List]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Search nvarchar(max) = NULL,
    @Estado nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;

    SET @Estado = COALESCE(@Estado, N'all');
    SET @Search = NULLIF(TRIM(@Search), N'');
    IF @Estado NOT IN (N'all', N'activo', N'inactivo') OR DATALENGTH(@Search) > 8000
        THROW 52001, N'INVALID_REQUEST', 1;

    SELECT CONVERT(nvarchar(20), x.RutaId) AS Id,
           x.CodigoRuta AS Codigo,
           CONVERT(nvarchar(20), x.OrigenUbicacionId) AS OrigenUbicacionId,
           origen.Nombre AS OrigenNombre,
           CONVERT(nvarchar(20), x.DestinoUbicacionId) AS DestinoUbicacionId,
           destino.Nombre AS DestinoNombre,
           x.DistanciaEstimadaKm,
           x.DuracionEstimadaMinutos,
           x.Activa
    FROM [RUTTO].[Ruta] x
    JOIN [RUTTO].[Ubicacion] origen
      ON origen.CompanyId = x.CompanyId AND origen.UbicacionId = x.OrigenUbicacionId
    JOIN [RUTTO].[Ubicacion] destino
      ON destino.CompanyId = x.CompanyId AND destino.UbicacionId = x.DestinoUbicacionId
    WHERE x.CompanyId = @CompanyId
      AND (@Estado = N'all' OR x.Activa = CASE WHEN @Estado = N'activo' THEN 1 ELSE 0 END)
      AND (@Search IS NULL
        OR CHARINDEX(@Search, x.CodigoRuta) > 0
        OR CHARINDEX(@Search, origen.Nombre) > 0
        OR CHARINDEX(@Search, destino.Nombre) > 0)
    ORDER BY x.CodigoRuta, x.RutaId;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Ruta_Save]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Id bigint,
    @CodigoRuta nvarchar(max),
    @OrigenUbicacionId bigint,
    @DestinoUbicacionId bigint,
    @DistanciaEstimadaKm decimal(38,18),
    @DuracionEstimadaMinutos int,
    @Activa bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @CodigoRuta = NULLIF(TRIM(@CodigoRuta), N'');
    DECLARE @Saved TABLE (
        Id nvarchar(24),
        Codigo nvarchar(50),
        OrigenUbicacionId nvarchar(24),
        OrigenNombre nvarchar(200),
        DestinoUbicacionId nvarchar(24),
        DestinoNombre nvarchar(200),
        DistanciaEstimadaKm decimal(12,3),
        DuracionEstimadaMinutos int,
        Activa bit
    );

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;
        IF @CodigoRuta IS NULL
           OR DATALENGTH(@CodigoRuta) > 100
           OR @OrigenUbicacionId IS NULL
           OR @DestinoUbicacionId IS NULL
           OR @OrigenUbicacionId <= 0
           OR @DestinoUbicacionId <= 0
           OR @OrigenUbicacionId = @DestinoUbicacionId
           OR @DuracionEstimadaMinutos <= 0
           OR ROUND(@DistanciaEstimadaKm, 3) <= 0
           OR ROUND(@DistanciaEstimadaKm, 3) >= 1000000000
           OR (@Id IS NULL AND @Activa = 0)
            THROW 52001, N'INVALID_REQUEST', 1;

        DECLARE @LockResult int;
        DECLARE @LockResource nvarchar(255) = N'RUTTO.Catalog.LocationRoute.' + CONVERT(nvarchar(36), @CompanyId);
        EXEC @LockResult = sys.sp_getapplock
            @Resource = @LockResource, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @LockResult < 0
            THROW 52006, N'UNAVAILABLE', 1;

        DECLARE @CurrentActive bit;
        IF @Id IS NOT NULL
        BEGIN
            SELECT @CurrentActive = Activa FROM [RUTTO].[Ruta] WITH (UPDLOCK, HOLDLOCK)
            WHERE CompanyId = @CompanyId AND RutaId = @Id;
            IF @CurrentActive IS NULL
                THROW 52003, N'NOT_FOUND', 1;
            IF @CurrentActive = 1 AND @Activa = 0
                THROW 52001, N'INVALID_REQUEST', 1;
        END;

        IF (SELECT COUNT_BIG(*)
            FROM [RUTTO].[Ubicacion] WITH (UPDLOCK, HOLDLOCK)
            WHERE CompanyId = @CompanyId AND Activa = 1
              AND UbicacionId IN (@OrigenUbicacionId, @DestinoUbicacionId)) <> 2
            THROW 52001, N'INVALID_REQUEST', 1;

        IF @Id IS NULL
        BEGIN
            INSERT [RUTTO].[Ruta] (CompanyId, CodigoRuta, OrigenUbicacionId, DestinoUbicacionId, DistanciaEstimadaKm, DuracionEstimadaMinutos, Activa)
            VALUES (@CompanyId, @CodigoRuta, @OrigenUbicacionId, @DestinoUbicacionId, @DistanciaEstimadaKm, @DuracionEstimadaMinutos, 1);
            SET @Id = CONVERT(bigint, SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE [RUTTO].[Ruta]
            SET CodigoRuta = @CodigoRuta,
                OrigenUbicacionId = @OrigenUbicacionId,
                DestinoUbicacionId = @DestinoUbicacionId,
                DistanciaEstimadaKm = @DistanciaEstimadaKm,
                DuracionEstimadaMinutos = @DuracionEstimadaMinutos,
                Activa = COALESCE(@Activa, @CurrentActive)
            WHERE CompanyId = @CompanyId AND RutaId = @Id;
        END;

        INSERT @Saved
        SELECT CONVERT(nvarchar(20), x.RutaId) AS Id,
               x.CodigoRuta AS Codigo,
               CONVERT(nvarchar(20), x.OrigenUbicacionId) AS OrigenUbicacionId,
               origen.Nombre AS OrigenNombre,
               CONVERT(nvarchar(20), x.DestinoUbicacionId) AS DestinoUbicacionId,
               destino.Nombre AS DestinoNombre,
               x.DistanciaEstimadaKm,
               x.DuracionEstimadaMinutos,
               x.Activa
        FROM [RUTTO].[Ruta] x
        JOIN [RUTTO].[Ubicacion] origen
          ON origen.CompanyId = x.CompanyId AND origen.UbicacionId = x.OrigenUbicacionId
        JOIN [RUTTO].[Ubicacion] destino
          ON destino.CompanyId = x.CompanyId AND destino.UbicacionId = x.DestinoUbicacionId
        WHERE x.CompanyId = @CompanyId AND x.RutaId = @Id;

        COMMIT TRANSACTION;
        SELECT Id, Codigo, OrigenUbicacionId, OrigenNombre, DestinoUbicacionId, DestinoNombre, DistanciaEstimadaKm, DuracionEstimadaMinutos, Activa FROM @Saved;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 52004, N'DUPLICATE_CODE', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Ruta_Deactivate]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Id bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;

        DECLARE @LockResult int;
        DECLARE @LockResource nvarchar(255) = N'RUTTO.Catalog.LocationRoute.' + CONVERT(nvarchar(36), @CompanyId);
        EXEC @LockResult = sys.sp_getapplock
            @Resource = @LockResource, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @LockResult < 0
            THROW 52006, N'UNAVAILABLE', 1;

        DECLARE @CurrentActive bit;
        SELECT @CurrentActive = Activa FROM [RUTTO].[Ruta] WITH (UPDLOCK, HOLDLOCK)
        WHERE CompanyId = @CompanyId AND RutaId = @Id;
        IF @CurrentActive IS NULL
            THROW 52003, N'NOT_FOUND', 1;

        IF @CurrentActive = 1
            UPDATE [RUTTO].[Ruta] SET Activa = 0
            WHERE CompanyId = @CompanyId AND RutaId = @Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
