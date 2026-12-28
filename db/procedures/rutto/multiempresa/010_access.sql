SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE RUTTO.Access_Company_Require
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier,
    @RoleName nvarchar(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (
        SELECT 1 FROM security.UserCompanyApplications m
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=m.ApplicationId
        JOIN security.GeneralCompanies c ON c.Id=m.GeneralCompanyId
        JOIN security.ApplicationUsers au ON au.ApplicationId=m.ApplicationId AND au.UserId=m.UserId
        JOIN security.Applications a ON a.Id=m.ApplicationId
        JOIN security.Users u ON u.Id=m.UserId
        JOIN security.UserRoles ur ON ur.ApplicationId=m.ApplicationId AND ur.UserId=m.UserId
        JOIN security.Roles r ON r.ApplicationId=ur.ApplicationId AND r.Id=ur.RoleId
        WHERE m.GeneralCompanyId=@CompanyId AND m.UserId=@UserId AND m.ApplicationId=@ApplicationId
          AND m.IsActive=1 AND ca.IsActive=1 AND c.IsActive=1 AND au.IsActive=1 AND a.IsActive=1
          AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
          AND r.Name COLLATE Latin1_General_100_CI_AS=@RoleName
    ) THROW 52002, N'FORBIDDEN', 1;
END;
GO
-- El permiso de pantalla se combina con la pertenencia vigente por compañía.
CREATE OR ALTER FUNCTION RUTTO.OperatorScreen_Access
    (@CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier)
RETURNS TABLE
AS RETURN
(
    SELECT DISTINCT m.UserId
    FROM security.UserCompanyApplications m
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=m.ApplicationId
    JOIN security.GeneralCompanies c ON c.Id=m.GeneralCompanyId
    JOIN security.ApplicationUsers au ON au.ApplicationId=m.ApplicationId AND au.UserId=m.UserId
    JOIN security.Applications a ON a.Id=m.ApplicationId
    JOIN security.Users u ON u.Id=m.UserId
    JOIN security.UserRoles ur ON ur.UserId=m.UserId AND ur.ApplicationId=m.ApplicationId
    JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=ur.ApplicationId
    LEFT JOIN security.Screens sc ON sc.ApplicationId=a.Id AND sc.Code=N'Operadores' AND sc.IsActive=1
    LEFT JOIN security.RoleScreens rs ON rs.RoleId=r.Id AND rs.ScreenId=sc.Id
    WHERE m.GeneralCompanyId=@CompanyId AND m.UserId=@UserId AND m.ApplicationId=@ApplicationId
      AND a.Code=N'RUTTO' AND sc.Id IS NOT NULL
      AND (r.Name COLLATE Latin1_General_100_CI_AS=N'Administrador' OR rs.RoleId IS NOT NULL)
      AND m.IsActive=1 AND ca.IsActive=1 AND c.IsActive=1 AND au.IsActive=1 AND a.IsActive=1
      AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
);
GO
CREATE OR ALTER PROCEDURE RUTTO.Access_WebOperator_Permission
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CONVERT(bit, CASE WHEN EXISTS (
        SELECT 1 FROM RUTTO.OperatorScreen_Access(@CompanyId,@UserId,@ApplicationId)
    ) THEN 1 ELSE 0 END);
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Catalog_RequireOperatorLink
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(@CompanyId,@UserId,@ApplicationId))
        THROW 52002,N'FORBIDDEN',1;
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Access_Companies_List
    @UserId uniqueidentifier, @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.Id, c.Name
    FROM security.UserCompanyApplications m
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=m.ApplicationId
    JOIN security.GeneralCompanies c ON c.Id=m.GeneralCompanyId
    JOIN security.ApplicationUsers au ON au.ApplicationId=m.ApplicationId AND au.UserId=m.UserId
    JOIN security.Applications a ON a.Id=m.ApplicationId
    JOIN security.Users u ON u.Id=m.UserId
    WHERE m.UserId=@UserId AND m.ApplicationId=@ApplicationId AND a.Code IN (N'RUTTO',N'RUTTOAPP')
      AND m.IsActive=1 AND ca.IsActive=1 AND c.IsActive=1 AND au.IsActive=1 AND a.IsActive=1
      AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
      AND EXISTS (SELECT 1 FROM security.UserRoles ur JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=ur.ApplicationId
          WHERE ur.UserId=m.UserId AND ur.ApplicationId=m.ApplicationId
            AND ((a.Code=N'RUTTO' AND (r.Name COLLATE Latin1_General_100_CI_AS=N'Administrador' OR EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(m.GeneralCompanyId,m.UserId,m.ApplicationId))))
              OR (a.Code=N'RUTTOAPP' AND r.Name COLLATE Latin1_General_100_CI_AS=N'Operador')))
    ORDER BY c.Name,c.Id;
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Catalog_RequireAdministrator
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM security.Applications WHERE Id=@ApplicationId AND Code=N'RUTTO' AND IsActive=1)
        THROW 52002, N'FORBIDDEN', 1;
    EXEC RUTTO.Access_Company_Require @CompanyId,@UserId,@ApplicationId,N'Administrador';
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Mobile_RequireOperator
    @CompanyId uniqueidentifier, @UserId uniqueidentifier, @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM security.Applications WHERE Id=@ApplicationId AND Code=N'RUTTOAPP' AND IsActive=1)
        THROW 52002, N'FORBIDDEN', 1;
    EXEC RUTTO.Access_Company_Require @CompanyId,@UserId,@ApplicationId,N'Operador';
    IF (SELECT COUNT_BIG(*) FROM RUTTO.Operador WHERE CompanyId=@CompanyId AND UserId=@UserId AND Activo=1) <> 1
        THROW 52002, N'FORBIDDEN', 1;
END;
GO
CREATE OR ALTER PROCEDURE RUTTO.Access_GoogleCompany_Resolve
    @ApplicationId uniqueidentifier, @ProviderSubject nvarchar(512), @InvitationCodeHash varbinary(32)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserId uniqueidentifier;
    SELECT @UserId=UserId FROM security.UserExternalIdentities
    WHERE Provider=N'Google' AND ProviderSubject=@ProviderSubject;
    IF @UserId IS NULL AND @InvitationCodeHash IS NOT NULL
        SELECT @UserId=UserId FROM security.GoogleLoginInvitations
        WHERE CodeHash=@InvitationCodeHash AND ApplicationId=@ApplicationId
          AND ConsumedAt IS NULL AND ExpiresAt>SYSUTCDATETIME();
    SELECT TOP (1) m.GeneralCompanyId
    FROM security.UserCompanyApplications m
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=m.ApplicationId AND ca.IsActive=1
    JOIN security.GeneralCompanies c ON c.Id=m.GeneralCompanyId AND c.IsActive=1
    JOIN security.ApplicationUsers au ON au.UserId=m.UserId AND au.ApplicationId=m.ApplicationId AND au.IsActive=1
    JOIN security.Applications a ON a.Id=m.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
    JOIN security.Users u ON u.Id=m.UserId
    JOIN security.UserRoles ur ON ur.UserId=m.UserId AND ur.ApplicationId=m.ApplicationId
    JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=ur.ApplicationId
    WHERE m.UserId=@UserId AND m.ApplicationId=@ApplicationId AND m.IsActive=1
      AND (r.Name COLLATE Latin1_General_100_CI_AS=N'Administrador' OR EXISTS (SELECT 1 FROM RUTTO.OperatorScreen_Access(m.GeneralCompanyId,m.UserId,m.ApplicationId)))
      AND ca.IsActive=1 AND c.IsActive=1 AND au.IsActive=1 AND u.IsActive=1 AND u.IsDeleted=0
      AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
    ORDER BY m.GeneralCompanyId;
END;
GO
