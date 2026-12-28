-- Solo ejecutar dentro de una transacción externa que siempre haga ROLLBACK.
-- Fixture sintético temporal para MarVirtualDb_Dev. No contiene credenciales utilizables.
SET NOCOUNT ON;
IF DB_NAME()<>N'MarVirtualDb_Dev' OR @@TRANCOUNT=0 THROW 52110,N'Invalid smoke context',1;
IF EXISTS (SELECT 1 FROM sys.triggers WHERE is_disabled=0 AND parent_id IN
    (OBJECT_ID(N'security.Users'),OBJECT_ID(N'security.GeneralCompanies'),OBJECT_ID(N'security.ApplicationUsers'),
     OBJECT_ID(N'security.CompanyApplications'),OBJECT_ID(N'security.UserRoles'),OBJECT_ID(N'RUTTO.Operador'),
     OBJECT_ID(N'security.UserCompanyApplications')))
    THROW 52111,N'Enabled triggers require review',1;
DECLARE @web uniqueidentifier=(SELECT Id FROM security.Applications WHERE Code=N'RUTTO' AND IsActive=1),
        @mobile uniqueidentifier=(SELECT Id FROM security.Applications WHERE Code=N'RUTTOAPP' AND IsActive=1),
        @adminRole int, @operatorRole int,
        @c1 uniqueidentifier=NEWID(), @c2 uniqueidentifier=NEWID(),
        @admin uniqueidentifier=NEWID(), @op1 uniqueidentifier=NEWID(), @op2 uniqueidentifier=NEWID(),
        @suffix nvarchar(24)=LEFT(REPLACE(CONVERT(nvarchar(36),NEWID()),N'-',N''),20);
SELECT @adminRole=Id FROM security.Roles WHERE ApplicationId=@web AND Name=N'Administrador';
SELECT @operatorRole=Id FROM security.Roles WHERE ApplicationId=@mobile AND Name=N'Operador';
IF @web IS NULL OR @mobile IS NULL OR @adminRole IS NULL OR @operatorRole IS NULL
    THROW 52112,N'Missing application roles',1;
INSERT security.GeneralCompanies(Id,Code,Name,IsActive)
VALUES (@c1,N'Q1'+@suffix,N'SPEC10 QA A '+@suffix,1),(@c2,N'Q2'+@suffix,N'SPEC10 QA B '+@suffix,1);
INSERT security.Users(Id,UserName,Email,PasswordHash,PasswordSalt,IsActive,IsDeleted,IsBlocked,EmailActivated,SalesActivationStatus)
VALUES (@admin,N'qa-admin-'+@suffix,N'qa-admin-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1),
       (@op1,N'qa-op1-'+@suffix,N'qa-op1-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1),
       (@op2,N'qa-op2-'+@suffix,N'qa-op2-'+@suffix+N'@example.invalid',CRYPT_GEN_RANDOM(32),CRYPT_GEN_RANDOM(16),1,0,0,1,1);
INSERT security.ApplicationUsers(ApplicationId,UserId) VALUES (@web,@admin),(@mobile,@op1),(@mobile,@op2);
INSERT security.CompanyApplications(GeneralCompanyId,ApplicationId) VALUES (@c1,@web),(@c1,@mobile),(@c2,@web),(@c2,@mobile);
INSERT security.UserRoles(UserId,ApplicationId,RoleId) VALUES (@admin,@web,@adminRole),(@op1,@mobile,@operatorRole),(@op2,@mobile,@operatorRole);
INSERT security.UserCompanyApplications(GeneralCompanyId,ApplicationId,UserId,CreatedByUserId)
VALUES (@c1,@web,@admin,@admin),(@c2,@web,@admin,@admin),(@c1,@mobile,@op1,@admin),(@c2,@mobile,@op2,@admin);
DECLARE @companies TABLE(Id uniqueidentifier,Name nvarchar(512));
INSERT @companies EXEC RUTTO.Access_Companies_List @admin,@web;
IF (SELECT COUNT(*) FROM @companies)<>2 THROW 52118,N'Company selection failed',1;
DELETE FROM @companies;
INSERT @companies EXEC RUTTO.Access_Companies_List @op1,@mobile;
IF (SELECT COUNT(*) FROM @companies)<>1 OR NOT EXISTS(SELECT 1 FROM @companies WHERE Id=@c1)
    THROW 52119,N'Mobile company isolation failed',1;
DECLARE @available TABLE(Id uniqueidentifier,Nombre nvarchar(512),Email nvarchar(512));
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @c1,@admin,@web,NULL;
IF (SELECT COUNT(*) FROM @available WHERE Id=@op1)<>1 OR EXISTS(SELECT 1 FROM @available WHERE Id=@op2)
    THROW 52113,N'Company filtering failed',1;
DECLARE @code nvarchar(50)=N'QA-'+@suffix;
EXEC RUTTO.Catalog_Operador_Save @c1,@admin,@web,NULL,@code,N'Operador sintético',NULL,NULL,@op1,1;
DECLARE @id bigint=(SELECT OperadorId FROM RUTTO.Operador WHERE CompanyId=@c1 AND UserId=@op1);
IF @id IS NULL THROW 52114,N'Link missing',1;
DELETE FROM @available;
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @c1,@admin,@web,NULL;
IF EXISTS(SELECT 1 FROM @available WHERE Id=@op1) THROW 52115,N'Assigned account still available',1;
DELETE FROM @available;
INSERT @available EXEC RUTTO.Catalog_Operador_UsuariosDisponibles @c1,@admin,@web,@id;
IF NOT EXISTS(SELECT 1 FROM @available WHERE Id=@op1) THROW 52116,N'Current link missing in edit',1;
EXEC RUTTO.Mobile_RequireOperator @c1,@op1,@mobile;
EXEC RUTTO.Catalog_Operador_Save @c1,@admin,@web,@id,@code,N'Operador sintético',NULL,1,NULL,3;
IF EXISTS(SELECT 1 FROM RUTTO.Operador WHERE CompanyId=@c1 AND UserId=@op1) THROW 52117,N'Unlink failed',1;
PRINT N'Synthetic scope, link, edit availability and unlink verified';
