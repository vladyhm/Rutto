-- Keep this SET batch and the module batches on the same SQL connection.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Ubicacion_List]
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

    SELECT CONVERT(nvarchar(20), x.UbicacionId) AS Id,
           CONVERT(nvarchar(24), CONCAT(N'UBI-', CASE WHEN x.UbicacionId < 10 THEN N'0' ELSE N'' END, x.UbicacionId)) AS Clave,
           x.Nombre,
           x.Tipo,
           x.Latitud,
           x.Longitud,
           x.Activa
    FROM [RUTTO].[Ubicacion] x
    WHERE x.CompanyId = @CompanyId
      AND (@Estado = N'all' OR x.Activa = CASE WHEN @Estado = N'activo' THEN 1 ELSE 0 END)
      AND (@Search IS NULL
        OR CHARINDEX(@Search, x.Nombre) > 0
        OR CHARINDEX(@Search, x.Tipo) > 0
        OR CHARINDEX(@Search, CONVERT(nvarchar(24), CONCAT(N'UBI-', CASE WHEN x.UbicacionId < 10 THEN N'0' ELSE N'' END, x.UbicacionId))) > 0)
    ORDER BY x.UbicacionId;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Ubicacion_Save]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Id bigint,
    @Nombre nvarchar(max),
    @Tipo nvarchar(max),
    @Latitud decimal(38,18),
    @Longitud decimal(38,18),
    @Activa bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Nombre = NULLIF(TRIM(@Nombre), N'');
    SET @Tipo = NULLIF(TRIM(@Tipo), N'');
    DECLARE @Saved TABLE (
        Id nvarchar(24),
        Clave nvarchar(24),
        Nombre nvarchar(max),
        Tipo nvarchar(max),
        Latitud decimal(9,6),
        Longitud decimal(9,6),
        Activa bit
    );

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;
        IF @Nombre IS NULL
           OR DATALENGTH(@Nombre) > 400
           OR @Tipo IS NULL
           OR DATALENGTH(@Tipo) > 100
           OR @Latitud IS NULL
           OR @Longitud IS NULL
           OR @Latitud NOT BETWEEN -90 AND 90
           OR @Longitud NOT BETWEEN -180 AND 180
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
            SELECT @CurrentActive = Activa FROM [RUTTO].[Ubicacion] WITH (UPDLOCK, HOLDLOCK)
            WHERE CompanyId = @CompanyId AND UbicacionId = @Id;
            IF @CurrentActive IS NULL
                THROW 52003, N'NOT_FOUND', 1;
            IF @CurrentActive = 1 AND @Activa = 0
                THROW 52001, N'INVALID_REQUEST', 1;
        END;

        IF @Id IS NULL
        BEGIN
            INSERT [RUTTO].[Ubicacion] (CompanyId, Nombre, Tipo, Latitud, Longitud, Activa)
            VALUES (@CompanyId, @Nombre, @Tipo, @Latitud, @Longitud, 1);
            SET @Id = CONVERT(bigint, SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE [RUTTO].[Ubicacion]
            SET Nombre = @Nombre,
                Tipo = @Tipo,
                Latitud = @Latitud,
                Longitud = @Longitud,
                Activa = COALESCE(@Activa, @CurrentActive)
            WHERE CompanyId = @CompanyId AND UbicacionId = @Id;
        END;

        INSERT @Saved
        SELECT CONVERT(nvarchar(20), x.UbicacionId) AS Id,
               CONVERT(nvarchar(24), CONCAT(N'UBI-', CASE WHEN x.UbicacionId < 10 THEN N'0' ELSE N'' END, x.UbicacionId)) AS Clave,
               x.Nombre,
               x.Tipo,
               x.Latitud,
               x.Longitud,
               x.Activa
        FROM [RUTTO].[Ubicacion] x
        WHERE x.CompanyId = @CompanyId AND x.UbicacionId = @Id;

        COMMIT TRANSACTION;
        SELECT Id, Clave, Nombre, Tipo, Latitud, Longitud, Activa FROM @Saved;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Ubicacion_Deactivate]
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
        SELECT @CurrentActive = Activa FROM [RUTTO].[Ubicacion] WITH (UPDLOCK, HOLDLOCK)
        WHERE CompanyId = @CompanyId AND UbicacionId = @Id;
        IF @CurrentActive IS NULL
            THROW 52003, N'NOT_FOUND', 1;

        IF EXISTS (
            SELECT 1 FROM [RUTTO].[Ruta]
            WHERE CompanyId = @CompanyId AND Activa = 1
              AND (OrigenUbicacionId = @Id OR DestinoUbicacionId = @Id)
        )
            THROW 52005, N'IN_USE', 1;

        IF @CurrentActive = 1
            UPDATE [RUTTO].[Ubicacion] SET Activa = 0
            WHERE CompanyId = @CompanyId AND UbicacionId = @Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
