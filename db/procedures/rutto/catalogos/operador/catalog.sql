-- Keep this SET batch and the module batches on the same SQL connection.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Operador_List]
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

    SELECT CONVERT(nvarchar(20), x.OperadorId) AS Id,
           x.CodigoOperador AS Codigo,
           x.NombreCompleto,
           x.Telefono,
           x.Activo
    FROM [RUTTO].[Operador] x
    WHERE x.CompanyId = @CompanyId
      AND (@Estado = N'all' OR x.Activo = CASE WHEN @Estado = N'activo' THEN 1 ELSE 0 END)
      AND (@Search IS NULL
        OR CHARINDEX(@Search, x.CodigoOperador) > 0
        OR CHARINDEX(@Search, x.NombreCompleto) > 0
        OR CHARINDEX(@Search, x.Telefono) > 0)
    ORDER BY x.CodigoOperador, x.OperadorId;
END;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Operador_Save]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Id bigint,
    @CodigoOperador nvarchar(max),
    @NombreCompleto nvarchar(max),
    @Telefono nvarchar(max),
    @Activo bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- Required when writing to Operador, which has a filtered index.
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;

    SET @CodigoOperador = NULLIF(TRIM(@CodigoOperador), N'');
    SET @NombreCompleto = NULLIF(TRIM(@NombreCompleto), N'');
    SET @Telefono = NULLIF(TRIM(@Telefono), N'');
    DECLARE @Saved TABLE (
        Id nvarchar(24),
        Codigo nvarchar(50),
        NombreCompleto nvarchar(max),
        Telefono nvarchar(max),
        Activo bit
    );

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;
        IF @CodigoOperador IS NULL
           OR DATALENGTH(@CodigoOperador) > 100
           OR @NombreCompleto IS NULL
           OR DATALENGTH(@NombreCompleto) > 400
           OR DATALENGTH(@Telefono) > 64
           OR (@Id IS NULL AND @Activo = 0)
            THROW 52001, N'INVALID_REQUEST', 1;

        DECLARE @CurrentActive bit;
        IF @Id IS NOT NULL
        BEGIN
            SELECT @CurrentActive = Activo FROM [RUTTO].[Operador] WITH (UPDLOCK, HOLDLOCK)
            WHERE CompanyId = @CompanyId AND OperadorId = @Id;
            IF @CurrentActive IS NULL
                THROW 52003, N'NOT_FOUND', 1;
            IF @CurrentActive = 1 AND @Activo = 0
                THROW 52001, N'INVALID_REQUEST', 1;
        END;

        IF @Id IS NULL
        BEGIN
            INSERT [RUTTO].[Operador] (CompanyId, CodigoOperador, NombreCompleto, Telefono, Activo)
            VALUES (@CompanyId, @CodigoOperador, @NombreCompleto, @Telefono, 1);
            SET @Id = CONVERT(bigint, SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE [RUTTO].[Operador]
            SET CodigoOperador = @CodigoOperador,
                NombreCompleto = @NombreCompleto,
                Telefono = @Telefono,
                Activo = COALESCE(@Activo, @CurrentActive)
            WHERE CompanyId = @CompanyId AND OperadorId = @Id;
        END;

        INSERT @Saved
        SELECT CONVERT(nvarchar(20), x.OperadorId) AS Id,
               x.CodigoOperador AS Codigo,
               x.NombreCompleto,
               x.Telefono,
               x.Activo
        FROM [RUTTO].[Operador] x
        WHERE x.CompanyId = @CompanyId AND x.OperadorId = @Id;

        COMMIT TRANSACTION;
        SELECT Id, Codigo, NombreCompleto, Telefono, Activo FROM @Saved;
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

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_Operador_Deactivate]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier,
    @Id bigint
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- Required when writing to Operador, which has a filtered index.
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;

    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;

        DECLARE @CurrentActive bit;
        SELECT @CurrentActive = Activo FROM [RUTTO].[Operador] WITH (UPDLOCK, HOLDLOCK)
        WHERE CompanyId = @CompanyId AND OperadorId = @Id;
        IF @CurrentActive IS NULL
            THROW 52003, N'NOT_FOUND', 1;

        IF @CurrentActive = 1
            UPDATE [RUTTO].[Operador] SET Activo = 0
            WHERE CompanyId = @CompanyId AND OperadorId = @Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
