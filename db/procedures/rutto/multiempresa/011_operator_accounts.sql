SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE RUTTO.Catalog_Operador_UsuariosDisponibles
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier,
    @OperadorId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC RUTTO.Catalog_RequireOperatorLink @CompanyId,@UserId,@ApplicationId;
    IF @OperadorId IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM RUTTO.Operador WHERE CompanyId=@CompanyId AND OperadorId=@OperadorId
    ) THROW 52003, N'NOT_FOUND', 1;
    SELECT u.Id, COALESCE(NULLIF(u.Name,N''),NULLIF(u.UserName,N''),u.Email) AS Nombre, u.Email
    FROM security.UserCompanyApplications m
    JOIN security.Applications a ON a.Id=m.ApplicationId AND a.Code=N'RUTTOAPP' AND a.IsActive=1
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=a.Id AND ca.IsActive=1
    JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.UserId=m.UserId AND au.IsActive=1
    JOIN security.Users u ON u.Id=m.UserId
    WHERE m.GeneralCompanyId=@CompanyId AND m.IsActive=1
      AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
      AND EXISTS (SELECT 1 FROM security.UserRoles ur JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=ur.ApplicationId
          WHERE ur.UserId=u.Id AND ur.ApplicationId=a.Id AND r.Name COLLATE Latin1_General_100_CI_AS=N'Operador')
      AND NOT EXISTS (SELECT 1 FROM RUTTO.Operador o WHERE o.CompanyId=@CompanyId AND o.UserId=u.Id
          AND (@OperadorId IS NULL OR o.OperadorId<>@OperadorId))
    ORDER BY Nombre,u.Email,u.Id;
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Catalog_Operador_List
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier,
    @Search nvarchar(max)=NULL, @Estado nvarchar(max)=NULL, @Id bigint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(@CompanyId,@UserId,@ApplicationId))
        EXEC RUTTO.Catalog_RequireAdministrator @CompanyId,@UserId,@ApplicationId;
    SET @Estado=COALESCE(@Estado,N'all');
    SET @Search=NULLIF(TRIM(@Search),N'');
    IF @Estado NOT IN (N'all',N'activo',N'inactivo') OR DATALENGTH(@Search)>8000 THROW 52001,N'INVALID_REQUEST',1;
    SELECT CONVERT(nvarchar(20),o.OperadorId) AS Id, o.CodigoOperador AS Codigo, o.NombreCompleto, o.Telefono, o.Activo,
        visible.Id AS UsuarioId, visible.Nombre AS UsuarioNombre, visible.Email AS UsuarioEmail,
        CONVERT(bit,CASE WHEN o.UserId IS NULL THEN 0 ELSE 1 END) AS TieneVinculo
    FROM RUTTO.Operador o
    OUTER APPLY (
        SELECT u.Id,COALESCE(NULLIF(u.Name,N''),NULLIF(u.UserName,N''),u.Email) AS Nombre,u.Email
        FROM security.Users u
        JOIN security.UserCompanyApplications m ON m.UserId=u.Id AND m.GeneralCompanyId=o.CompanyId AND m.IsActive=1
        JOIN security.Applications a ON a.Id=m.ApplicationId AND a.Code=N'RUTTOAPP' AND a.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=a.Id AND ca.IsActive=1
        JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.UserId=u.Id AND au.IsActive=1
        WHERE u.Id=o.UserId AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0
          AND u.EmailActivated=1 AND u.SalesActivationStatus=1
          AND EXISTS (SELECT 1 FROM security.UserRoles ur JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=ur.ApplicationId
              WHERE ur.UserId=u.Id AND ur.ApplicationId=a.Id AND r.Name COLLATE Latin1_General_100_CI_AS=N'Operador')
    ) visible
    WHERE o.CompanyId=@CompanyId AND (@Id IS NULL OR o.OperadorId=@Id)
      AND (@Estado=N'all' OR o.Activo=CASE WHEN @Estado=N'activo' THEN 1 ELSE 0 END)
      AND (@Search IS NULL OR CHARINDEX(@Search,o.CodigoOperador)>0 OR CHARINDEX(@Search,o.NombreCompleto)>0 OR CHARINDEX(@Search,o.Telefono)>0)
    ORDER BY o.CodigoOperador,o.OperadorId;
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Catalog_Operador_Save
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier,
    @Id bigint, @CodigoOperador nvarchar(max), @NombreCompleto nvarchar(max), @Telefono nvarchar(max),
    @Activo bit, @OperatorUserId uniqueidentifier=NULL, @LinkMode tinyint=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET @CodigoOperador=NULLIF(TRIM(@CodigoOperador),N'');
    SET @NombreCompleto=NULLIF(TRIM(@NombreCompleto),N'');
    SET @Telefono=NULLIF(TRIM(@Telefono),N'');
    DECLARE @InitialTranCount int=@@TRANCOUNT;
    BEGIN TRY
        IF @InitialTranCount=0 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION OperatorSave;
        IF @LinkMode<>0
            EXEC RUTTO.Catalog_RequireOperatorLink @CompanyId,@UserId,@ApplicationId;
        DECLARE @IsAdmin bit=0;
        IF EXISTS (
            SELECT 1 FROM security.UserRoles ur
            JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=ur.ApplicationId
            WHERE ur.UserId=@UserId AND ur.ApplicationId=@ApplicationId
              AND r.Name COLLATE Latin1_General_100_CI_AS=N'Administrador'
        )
        BEGIN
            EXEC RUTTO.Catalog_RequireAdministrator @CompanyId,@UserId,@ApplicationId;
            SET @IsAdmin=1;
        END
        ELSE
        BEGIN
            EXEC RUTTO.Catalog_RequireOperatorLink @CompanyId,@UserId,@ApplicationId;
            IF @Id IS NULL OR @LinkMode=0 THROW 52002,N'FORBIDDEN',1;
        END;
        IF @CodigoOperador IS NULL OR DATALENGTH(@CodigoOperador)>100
          OR @NombreCompleto IS NULL OR DATALENGTH(@NombreCompleto)>400 OR DATALENGTH(@Telefono)>64
          OR @LinkMode IS NULL OR @LinkMode NOT IN (0,1,3)
          OR (@Id IS NULL AND @Activo=0)
          OR (@LinkMode=1 AND @OperatorUserId IS NULL)
          OR (@LinkMode IN (0,3) AND @OperatorUserId IS NOT NULL)
            THROW 52001,N'INVALID_REQUEST',1;
        DECLARE @CurrentActive bit, @TargetUser uniqueidentifier=@OperatorUserId, @MobileApp uniqueidentifier;
        IF @Id IS NOT NULL
        BEGIN
            SELECT @CurrentActive=Activo FROM RUTTO.Operador WITH (UPDLOCK,HOLDLOCK)
            WHERE CompanyId=@CompanyId AND OperadorId=@Id;
            IF @CurrentActive IS NULL THROW 52003,N'NOT_FOUND',1;
            IF @IsAdmin=0 AND EXISTS (
                SELECT @CodigoOperador COLLATE Latin1_General_100_BIN2,
                       @NombreCompleto COLLATE Latin1_General_100_BIN2,
                       @Telefono COLLATE Latin1_General_100_BIN2, COALESCE(@Activo,@CurrentActive)
                EXCEPT
                SELECT CodigoOperador COLLATE Latin1_General_100_BIN2,
                       NombreCompleto COLLATE Latin1_General_100_BIN2,
                       Telefono COLLATE Latin1_General_100_BIN2, Activo
                FROM RUTTO.Operador WITH (UPDLOCK,HOLDLOCK)
                WHERE CompanyId=@CompanyId AND OperadorId=@Id
            ) THROW 52002,N'FORBIDDEN',1;
            IF @CurrentActive=1 AND @Activo=0 THROW 52001,N'INVALID_REQUEST',1;
        END;
        IF @LinkMode=1
        BEGIN
            IF (SELECT COUNT_BIG(*) FROM security.Applications WITH (HOLDLOCK) WHERE Code=N'RUTTOAPP' AND IsActive=1)<>1
                THROW 52002,N'FORBIDDEN',1;
            SELECT @MobileApp=Id FROM security.Applications WITH (HOLDLOCK) WHERE Code=N'RUTTOAPP' AND IsActive=1;
            IF NOT EXISTS (SELECT 1 FROM security.CompanyApplications WITH (UPDLOCK,HOLDLOCK)
                WHERE GeneralCompanyId=@CompanyId AND ApplicationId=@MobileApp AND IsActive=1)
                THROW 52002,N'FORBIDDEN',1;
            IF NOT EXISTS (
                SELECT 1 FROM security.Users u WITH (HOLDLOCK)
                JOIN security.ApplicationUsers au WITH (HOLDLOCK) ON au.UserId=u.Id AND au.ApplicationId=@MobileApp AND au.IsActive=1
                JOIN security.UserRoles ur WITH (HOLDLOCK) ON ur.UserId=u.Id AND ur.ApplicationId=@MobileApp
                JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=@MobileApp
                WHERE u.Id=@TargetUser AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0
                  AND u.EmailActivated=1 AND u.SalesActivationStatus=1
                  AND r.Name COLLATE Latin1_General_100_CI_AS=N'Operador'
            ) THROW 52006,N'ACCOUNT_UNAVAILABLE',1;
            IF EXISTS (SELECT 1 FROM RUTTO.Operador WITH (UPDLOCK,HOLDLOCK)
                WHERE CompanyId=@CompanyId AND UserId=@TargetUser AND (@Id IS NULL OR OperadorId<>@Id))
                THROW 52007,N'ACCOUNT_ASSIGNED',1;
            IF EXISTS (SELECT 1 FROM security.UserCompanyApplications WITH (UPDLOCK,HOLDLOCK)
                WHERE GeneralCompanyId=@CompanyId AND ApplicationId=@MobileApp AND UserId=@TargetUser AND IsActive=0)
                THROW 52006,N'ACCOUNT_UNAVAILABLE',1;
            IF NOT EXISTS (SELECT 1 FROM security.UserCompanyApplications WITH (HOLDLOCK)
                WHERE GeneralCompanyId=@CompanyId AND ApplicationId=@MobileApp AND UserId=@TargetUser AND IsActive=1)
                THROW 52006,N'ACCOUNT_UNAVAILABLE',1;
        END;
        IF @Id IS NULL
        BEGIN
            INSERT RUTTO.Operador(CompanyId,CodigoOperador,NombreCompleto,Telefono,Activo,UserId)
            VALUES (@CompanyId,@CodigoOperador,@NombreCompleto,@Telefono,1,CASE WHEN @LinkMode=1 THEN @TargetUser ELSE NULL END);
            SET @Id=CONVERT(bigint,SCOPE_IDENTITY());
        END
        ELSE IF @IsAdmin=0
            UPDATE RUTTO.Operador SET UserId=CASE WHEN @LinkMode=1 THEN @TargetUser ELSE NULL END
            WHERE CompanyId=@CompanyId AND OperadorId=@Id;
        ELSE
            UPDATE RUTTO.Operador SET CodigoOperador=@CodigoOperador,NombreCompleto=@NombreCompleto,
                Telefono=@Telefono,Activo=COALESCE(@Activo,@CurrentActive),
                UserId=CASE WHEN @LinkMode=1 THEN @TargetUser WHEN @LinkMode=3 THEN NULL ELSE UserId END
            WHERE CompanyId=@CompanyId AND OperadorId=@Id;
        EXEC RUTTO.Catalog_Operador_List @CompanyId,@UserId,@ApplicationId,NULL,N'all',@Id;
        IF @InitialTranCount=0 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @InitialTranCount=0 AND XACT_STATE()<>0 ROLLBACK TRANSACTION;
        ELSE IF @InitialTranCount>0 AND XACT_STATE()=1 ROLLBACK TRANSACTION OperatorSave;
        IF ERROR_NUMBER() IN (2601,2627) THROW 52004,N'DUPLICATE_CODE',1;
        THROW;
    END CATCH
END;
GO
