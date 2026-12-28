-- Solo dentro de una transacción externa en MarVirtualDb_Dev. Datos sintéticos.
SET NOCOUNT ON;
IF DB_NAME()<>N'MarVirtualDb_Dev' OR @@TRANCOUNT=0 THROW 52200,N'Invalid smoke context',1;
IF EXISTS (SELECT 1 FROM sys.triggers WHERE is_disabled=0 AND parent_id IN
    (OBJECT_ID(N'security.Users'),OBJECT_ID(N'security.GeneralCompanies'),OBJECT_ID(N'security.ApplicationUsers'),
     OBJECT_ID(N'security.CompanyApplications'),OBJECT_ID(N'security.UserRoles'),OBJECT_ID(N'RUTTO.Operador'),
     OBJECT_ID(N'security.UserCompanyApplications'))) THROW 52201,N'Triggers require review',1;
DECLARE @web uniqueidentifier=(SELECT Id FROM security.Applications WHERE Code=N'RUTTO' AND IsActive=1),
        @mobile uniqueidentifier=(SELECT Id FROM security.Applications WHERE Code=N'RUTTOAPP' AND IsActive=1),
        @adminRole int, @screenRole int, @mobileRole int,
        @company uniqueidentifier=NEWID(), @other uniqueidentifier=NEWID(),
        @admin uniqueidentifier=NEWID(), @actor uniqueidentifier=NEWID(), @target uniqueidentifier=NEWID(),
        @suffix nvarchar(20)=LEFT(REPLACE(CONVERT(nvarchar(36),NEWID()),N'-',N''),20);
SELECT @adminRole=Id FROM security.Roles WHERE ApplicationId=@web AND Name=N'Administrador';
SELECT @mobileRole=Id FROM security.Roles WHERE ApplicationId=@mobile AND Name=N'Operador';
SELECT TOP (1) @screenRole=r.Id FROM security.Roles r
JOIN security.RoleScreens rs ON rs.RoleId=r.Id JOIN security.Screens sc ON sc.Id=rs.ScreenId AND sc.ApplicationId=r.ApplicationId
WHERE r.ApplicationId=@web AND sc.Code=N'Operadores' AND sc.IsActive=1 AND r.Name<>N'Administrador' ORDER BY r.Id;
IF @web IS NULL OR @mobile IS NULL OR @adminRole IS NULL OR @mobileRole IS NULL OR @screenRole IS NULL
    THROW 52202,N'Missing synthetic fixture role',1;
INSERT security.GeneralCompanies(Id,Code,Name,IsActive)
VALUES (@company,N'Q1'+@suffix,N'SPEC10 QA A '+@suffix,1),(@other,N'Q2'+@suffix,N'SPEC10 QA B '+@suffix,1);
INSERT security.Users(Id,UserName,Email,PasswordHash,PasswordSalt,IsActive,IsDeleted,IsBlocked,EmailActivated,SalesActivationStatus)
VALUES (@admin,N'qa-adm-'+@suffix,N'qa-adm-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1),
       (@actor,N'qa-act-'+@suffix,N'qa-act-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1),
       (@target,N'qa-tgt-'+@suffix,N'qa-tgt-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1);
INSERT security.ApplicationUsers(ApplicationId,UserId) VALUES (@web,@admin),(@web,@actor),(@mobile,@target);
INSERT security.CompanyApplications(GeneralCompanyId,ApplicationId) VALUES (@company,@web),(@company,@mobile),(@other,@web);
INSERT security.UserRoles(UserId,ApplicationId,RoleId) VALUES (@admin,@web,@adminRole),(@actor,@web,@screenRole),(@target,@mobile,@mobileRole);
INSERT security.UserCompanyApplications(GeneralCompanyId,ApplicationId,UserId,CreatedByUserId)
VALUES (@company,@web,@admin,@admin),(@company,@web,@actor,@admin),(@company,@mobile,@target,@admin);
IF NOT EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(@company,@actor,@web)) OR
   EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(@other,@actor,@web))
    THROW 52203,N'Screen scope failed',1;
DECLARE @companies TABLE(Id uniqueidentifier,Name nvarchar(512));
INSERT @companies EXEC RUTTO.Access_Companies_List @actor,@web;
IF (SELECT COUNT(*) FROM @companies)<>1 OR NOT EXISTS (SELECT 1 FROM @companies WHERE Id=@company)
    THROW 52209,N'Screen login scope failed',1;
DECLARE @code nvarchar(50)=N'QA-'+@suffix;
EXEC sys.sp_executesql N'EXEC RUTTO.Catalog_Operador_Save @c,@a,@w,@id,@code,@name,NULL,@active,@target,@mode',
    N'@c uniqueidentifier,@a uniqueidentifier,@w uniqueidentifier,@id bigint,@code nvarchar(50),@name nvarchar(200),@active bit,@target uniqueidentifier,@mode tinyint',
    @company,@admin,@web,NULL,@code,N'Operador sintético',NULL,NULL,0;
DECLARE @id bigint=(SELECT OperadorId FROM RUTTO.Operador WHERE CompanyId=@company AND CodigoOperador=@code);
IF @id IS NULL THROW 52204,N'Fixture operator missing',1;
DECLARE @available TABLE(Id uniqueidentifier,Nombre nvarchar(512),Email nvarchar(512));
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @company,@actor,@web,@id;
IF NOT EXISTS (SELECT 1 FROM @available WHERE Id=@target) THROW 52211,N'Eligible account missing',1;
EXEC sys.sp_executesql N'EXEC RUTTO.Catalog_Operador_Save @c,@a,@w,@id,@code,@name,NULL,@active,@target,@mode',
    N'@c uniqueidentifier,@a uniqueidentifier,@w uniqueidentifier,@id bigint,@code nvarchar(50),@name nvarchar(200),@active bit,@target uniqueidentifier,@mode tinyint',
    @company,@actor,@web,@id,@code,N'Operador sintético',1,@target,1;
IF NOT EXISTS (SELECT 1 FROM RUTTO.Operador WHERE OperadorId=@id AND UserId=@target AND CompanyId=@company)
    THROW 52205,N'Screen link failed',1;
EXEC RUTTO.Mobile_RequireOperator @company,@target,@mobile;
DELETE FROM @available;
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @company,@actor,@web,NULL;
IF EXISTS (SELECT 1 FROM @available WHERE Id=@target) THROW 52212,N'Assigned account still available',1;
DELETE FROM @available;
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @company,@actor,@web,@id;
IF NOT EXISTS (SELECT 1 FROM @available WHERE Id=@target) THROW 52213,N'Current link missing',1;
EXEC sys.sp_executesql N'EXEC RUTTO.Catalog_Operador_Save @c,@a,@w,@id,@code,@name,NULL,@active,@target,@mode',
    N'@c uniqueidentifier,@a uniqueidentifier,@w uniqueidentifier,@id bigint,@code nvarchar(50),@name nvarchar(200),@active bit,@target uniqueidentifier,@mode tinyint',
    @company,@actor,@web,@id,@code,N'Operador sintético',1,NULL,3;
IF EXISTS (SELECT 1 FROM RUTTO.Operador WHERE OperadorId=@id AND UserId IS NOT NULL) OR
   NOT EXISTS (SELECT 1 FROM security.UserCompanyApplications WHERE GeneralCompanyId=@company AND ApplicationId=@mobile AND UserId=@target AND IsActive=1)
    THROW 52206,N'Unlink changed membership',1;
DELETE security.UserRoles WHERE UserId=@actor AND ApplicationId=@web AND RoleId=@screenRole;
IF EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(@company,@actor,@web))
    THROW 52207,N'Revoked screen still allowed',1;
DELETE FROM @companies;
INSERT @companies EXEC RUTTO.Access_Companies_List @actor,@web;
IF EXISTS (SELECT 1 FROM @companies) THROW 52210,N'Revoked login scope still allowed',1;
INSERT security.UserRoles(UserId,ApplicationId,RoleId) VALUES (@actor,@web,@screenRole);
-- La última operación debe rechazar el cambio mixto y revertir la transacción.
BEGIN TRY
    EXEC sys.sp_executesql N'EXEC RUTTO.Catalog_Operador_Save @c,@a,@w,@id,@code,@name,NULL,@active,@target,@mode',
        N'@c uniqueidentifier,@a uniqueidentifier,@w uniqueidentifier,@id bigint,@code nvarchar(50),@name nvarchar(200),@active bit,@target uniqueidentifier,@mode tinyint',
        @company,@actor,@web,@id,@code,N'Nombre no autorizado',1,@target,1;
    THROW 52208,N'Mixed update unexpectedly allowed',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52002 THROW;
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
END CATCH;
