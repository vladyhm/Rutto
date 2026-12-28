-- Tester SPEC010 retest corregido. Ejecutar solo en MarVirtualDb_Dev; transacción sintética con rollback.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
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

DECLARE @adminScreen int=(SELECT COUNT(*) FROM security.RoleScreens rs JOIN security.Screens sc ON sc.Id=rs.ScreenId
 WHERE rs.RoleId=@adminRole AND sc.ApplicationId=@web AND sc.Code=N'Operadores' AND sc.IsActive=1);
DECLARE @adminAccess int=(SELECT COUNT(*) FROM RUTTO.OperatorScreen_Access(@company,@admin,@web));
DECLARE @actorAccess int=(SELECT COUNT(*) FROM RUTTO.OperatorScreen_Access(@company,@actor,@web));
DECLARE @foreignAccess int=(SELECT COUNT(*) FROM RUTTO.OperatorScreen_Access(@other,@admin,@web));

IF @adminScreen<>0 OR @adminAccess<>0 OR @actorAccess<>1 OR @foreignAccess<>0
    THROW 52221,N'Unexpected screen authorization',1;
DECLARE @foreignTarget uniqueidentifier=NEWID();
INSERT security.Users(Id,UserName,Email,PasswordHash,PasswordSalt,IsActive,IsDeleted,IsBlocked,EmailActivated,SalesActivationStatus)
VALUES (@foreignTarget,N'qa-other-'+@suffix,N'qa-other-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1);
INSERT security.ApplicationUsers(ApplicationId,UserId) VALUES (@mobile,@foreignTarget);
INSERT security.CompanyApplications(GeneralCompanyId,ApplicationId) VALUES (@other,@mobile);
INSERT security.UserRoles(UserId,ApplicationId,RoleId) VALUES (@foreignTarget,@mobile,@mobileRole);
INSERT security.UserCompanyApplications(GeneralCompanyId,ApplicationId,UserId,CreatedByUserId)
VALUES (@other,@mobile,@foreignTarget,@admin);
DECLARE @available TABLE(Id uniqueidentifier,Nombre nvarchar(512),Email nvarchar(512));
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @company,@actor,@web,NULL;
DECLARE @foreignOption int=(SELECT COUNT(*) FROM @available WHERE Id=@foreignTarget);
DECLARE @eligible int=(SELECT COUNT(*) FROM @available WHERE Id=@target);
IF @foreignOption<>0 OR @eligible<>1 THROW 52222,N'Unexpected selector scope',1;
DELETE security.UserRoles WHERE UserId=@actor AND ApplicationId=@web AND RoleId=@screenRole;
DECLARE @revoked int=(SELECT COUNT(*) FROM RUTTO.OperatorScreen_Access(@company,@actor,@web));
IF @revoked<>0 THROW 52223,N'Revocation failed',1;
ROLLBACK TRANSACTION;
SELECT CONCAT('definition_hash=',CONVERT(varchar(64),HASHBYTES('SHA2_256',OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.OperatorScreen_Access',N'IF'))),2),';admin_screen=',@adminScreen,';admin_access=',@adminAccess,';screen_role_access=',@actorAccess,
 ';foreign_access=',@foreignAccess,';foreign_option=',@foreignOption,';eligible=',@eligible,';revoked_access=',@revoked);
