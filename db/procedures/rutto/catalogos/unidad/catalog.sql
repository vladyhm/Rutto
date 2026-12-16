-- Keep this SET batch and the module batches on the same SQL connection.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Unidad_List]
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

    SELECT CONVERT(nvarchar(20), x.UnidadId) AS Id,
           x.CodigoUnidad AS Codigo,
           x.Placas,
           x.Marca,
           x.Modelo,
           x.Activa
    FROM [RUTTO].[Unidad] x
    WHERE x.CompanyId = @CompanyId
      AND (@Estado = N'all' OR x.Activa = CASE WHEN @Estado = N'activo' THEN 1 ELSE 0 END)
      AND (@Search IS NULL
        OR CHARINDEX(@Search, x.CodigoUnidad) > 0
        OR CHARINDEX(@Search, x.Placas) > 0
        OR CHARINDEX(@Search, x.Marca) > 0
        OR CHARINDEX(@Search, x.Modelo) > 0)
    ORDER BY x.CodigoUnidad, x.UnidadId;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Unidad_Save]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Id bigint,
    @CodigoUnidad nvarchar(max),
    @Placas nvarchar(max),
    @Marca nvarchar(max),
    @Modelo nvarchar(max),
    @Activa bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @CodigoUnidad = NULLIF(TRIM(@CodigoUnidad), N'');
    SET @Placas = NULLIF(TRIM(@Placas), N'');
    SET @Marca = NULLIF(TRIM(@Marca), N'');
    SET @Modelo = NULLIF(TRIM(@Modelo), N'');
    DECLARE @Saved TABLE (
        Id nvarchar(24),
        Codigo nvarchar(50),
        Placas nvarchar(max),
        Marca nvarchar(max),
        Modelo nvarchar(max),
        Activa bit
    );

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;
        IF @CodigoUnidad IS NULL
           OR DATALENGTH(@CodigoUnidad) > 100
           OR @Placas IS NULL
           OR DATALENGTH(@Placas) > 64
           OR DATALENGTH(@Marca) > 200
           OR DATALENGTH(@Modelo) > 200
           OR (@Id IS NULL AND @Activa = 0)
            THROW 52001, N'INVALID_REQUEST', 1;

        DECLARE @CurrentActive bit;
        IF @Id IS NOT NULL
        BEGIN
            SELECT @CurrentActive = Activa FROM [RUTTO].[Unidad] WITH (UPDLOCK, HOLDLOCK)
            WHERE CompanyId = @CompanyId AND UnidadId = @Id;
            IF @CurrentActive IS NULL
                THROW 52003, N'NOT_FOUND', 1;
            IF @CurrentActive = 1 AND @Activa = 0
                THROW 52001, N'INVALID_REQUEST', 1;
        END;

        IF @Id IS NULL
        BEGIN
            INSERT [RUTTO].[Unidad] (CompanyId, CodigoUnidad, Placas, Marca, Modelo, Activa)
            VALUES (@CompanyId, @CodigoUnidad, @Placas, @Marca, @Modelo, 1);
            SET @Id = CONVERT(bigint, SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE [RUTTO].[Unidad]
            SET CodigoUnidad = @CodigoUnidad,
                Placas = @Placas,
                Marca = @Marca,
                Modelo = @Modelo,
                Activa = COALESCE(@Activa, @CurrentActive)
            WHERE CompanyId = @CompanyId AND UnidadId = @Id;
        END;

        INSERT @Saved
        SELECT CONVERT(nvarchar(20), x.UnidadId) AS Id,
               x.CodigoUnidad AS Codigo,
               x.Placas,
               x.Marca,
               x.Modelo,
               x.Activa
        FROM [RUTTO].[Unidad] x
        WHERE x.CompanyId = @CompanyId AND x.UnidadId = @Id;

        COMMIT TRANSACTION;
        SELECT Id, Codigo, Placas, Marca, Modelo, Activa FROM @Saved;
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

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Unidad_Deactivate]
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

        DECLARE @CurrentActive bit;
        SELECT @CurrentActive = Activa FROM [RUTTO].[Unidad] WITH (UPDLOCK, HOLDLOCK)
        WHERE CompanyId = @CompanyId AND UnidadId = @Id;
        IF @CurrentActive IS NULL
            THROW 52003, N'NOT_FOUND', 1;

        IF @CurrentActive = 1
            UPDATE [RUTTO].[Unidad] SET Activa = 0
            WHERE CompanyId = @CompanyId AND UnidadId = @Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
