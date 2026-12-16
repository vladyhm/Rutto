-- Keep this SET batch and the module batches on the same SQL connection.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE [RUTTO].[Catalog_RequireAdministrator]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM security.Applications a
        JOIN security.ApplicationUsers au ON au.ApplicationId = a.Id AND au.IsActive = 1
        JOIN security.Users u ON u.Id = au.UserId
        JOIN security.UserRoles ur ON ur.UserId = u.Id AND ur.ApplicationId = a.Id
        JOIN security.Roles r ON r.Id = ur.RoleId AND r.ApplicationId = a.Id
        JOIN security.CompanyApplications ca ON ca.ApplicationId = a.Id AND ca.IsActive = 1
        JOIN security.GeneralCompanies c ON c.Id = ca.GeneralCompanyId AND c.IsActive = 1
        WHERE a.Id = @ApplicationId AND a.Code = N'RUTTO' AND a.IsActive = 1
          AND u.Id = @UserId AND u.IsActive = 1 AND u.IsDeleted = 0 AND u.IsBlocked = 0
          AND u.EmailActivated = 1 AND u.SalesActivationStatus = 1
          AND r.Name COLLATE Latin1_General_100_CI_AS = N'Administrador'
          AND c.Id = @CompanyId
    )
        THROW 52002, N'FORBIDDEN', 1;
END;
GO
