-- SPEC010. Acceso efectivo a Operadores y Unidades en DEV.
-- Mantiene las asignaciones existentes de roles y pantallas.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET LOCK_TIMEOUT 3000;
IF DB_NAME()<>N'MarVirtualDb_Dev' THROW 52100,N'Unexpected database',1;
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @current nvarchar(max)=OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.OperatorScreen_Access',N'IF'));
    IF @current IS NULL OR HASHBYTES('SHA2_256',@current) NOT IN (0x31D6C117F49F29A98041F02F015852F690ECA9FBD7375399C83620791B2601A7,0xF2608ED2D1F861B71E9ED624B615C5660FB6231931B9302F7AA8A54C725AA126)
        THROW 52104,N'Unexpected function definition',1;
    DECLARE @definition nvarchar(max)=N'CREATE OR ALTER FUNCTION RUTTO.OperatorScreen_Access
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
    LEFT JOIN security.Screens sc ON sc.ApplicationId=a.Id AND sc.Code=N''Operadores'' AND sc.IsActive=1
    LEFT JOIN security.RoleScreens rs ON rs.RoleId=r.Id AND rs.ScreenId=sc.Id
    WHERE m.GeneralCompanyId=@CompanyId AND m.UserId=@UserId AND m.ApplicationId=@ApplicationId
      AND a.Code=N''RUTTO'' AND sc.Id IS NOT NULL
      AND (r.Name COLLATE Latin1_General_100_CI_AS=N''Administrador'' OR rs.RoleId IS NOT NULL)
      AND m.IsActive=1 AND ca.IsActive=1 AND c.IsActive=1 AND au.IsActive=1 AND a.IsActive=1
      AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
);
';
    EXEC sys.sp_executesql @definition;
    IF HASHBYTES('SHA2_256',OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.OperatorScreen_Access',N'IF')))<>0x241020FE92565200C1FD531666C6636C67F1CCF1BFE7FF674DACC806FEBBD7A7
        THROW 52105,N'Unexpected resulting definition',1;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
