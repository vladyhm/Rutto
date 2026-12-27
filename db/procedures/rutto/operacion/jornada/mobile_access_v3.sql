-- SPEC09 T014 rev3. MarVirtualDb_Dev only. Apply through guarded runner.
ALTER PROCEDURE [RUTTO].[Mobile_RequireOperator]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @CompanyId IS NULL OR @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N'INVALID_REQUEST', 1;

    -- The token identifies the mobile app. No web-user membership is required.
    IF NOT EXISTS (
        SELECT 1
        FROM security.Applications a
        JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.IsActive=1
        JOIN security.Users u ON u.Id=au.UserId
        JOIN security.UserRoles ur ON ur.UserId=u.Id AND ur.ApplicationId=a.Id
        JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=a.Id
        WHERE a.Id=@ApplicationId AND a.Code=N'RUTTOAPP' AND a.IsActive=1
          AND u.Id=@UserId AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0
          AND u.EmailActivated=1 AND u.SalesActivationStatus=1
          AND r.Name COLLATE Latin1_General_100_CI_AS=N'Operador'
    ) THROW 52002, N'FORBIDDEN', 1;

    -- Resolve only an unambiguous active operator/company in canonical RUTTO.
    IF (SELECT COUNT_BIG(*) FROM security.Applications
        WHERE Code=N'RUTTO' AND IsActive=1) <> 1
        THROW 52002, N'FORBIDDEN', 1;
    IF (SELECT COUNT_BIG(*)
        FROM RUTTO.Operador o
        JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
        JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1) <> 1
        THROW 52002, N'FORBIDDEN', 1;
    IF NOT EXISTS (
        SELECT 1 FROM RUTTO.Operador o
        JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
        JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1 AND o.CompanyId=@CompanyId
    ) THROW 52002, N'FORBIDDEN', 1;
END;
GO
ALTER PROCEDURE [RUTTO].[Mobile_ResolveCompanyForOperator]
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N'INVALID_REQUEST', 1;
    DECLARE @CompanyId uniqueidentifier;
    SELECT @CompanyId=MIN(CONVERT(char(36),o.CompanyId))
    FROM RUTTO.Operador o
    JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
    JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
    WHERE o.UserId=@UserId AND o.Activo=1
    HAVING COUNT_BIG(*)=1;
    IF @CompanyId IS NULL THROW 52002, N'FORBIDDEN', 1;
    EXEC RUTTO.Mobile_RequireOperator @CompanyId, @UserId, @ApplicationId;
    SELECT @CompanyId AS CompanyId, @ApplicationId AS ApplicationId;
END;
GO
