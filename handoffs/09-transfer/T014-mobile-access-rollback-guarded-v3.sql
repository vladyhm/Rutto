-- SPEC09 T014. Ejecutar únicamente en MarVirtualDb_Dev mediante canal SQL autorizado.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET LOCK_TIMEOUT 5000;
IF DB_NAME() <> N'MarVirtualDb_Dev' THROW 52100, N'Unexpected database', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @lockResult int;
    EXEC @lockResult=sys.sp_getapplock @Resource=N'SPEC09-Mobile-ResolveCompany',
        @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=0;
    IF @lockResult < 0 THROW 52101, N'Concurrent deployment', 1;
    IF OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Mobile_RequireOperator',N'P')) IS NULL
       OR HASHBYTES('SHA2_256',CONVERT(varbinary(max),OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Mobile_RequireOperator',N'P'))))
          <> 0xB7C113051DDA7B9927370B2B1936CA3562700A51A9315034D8597AA746704EB5
        THROW 52102, N'Definition mismatch: RUTTO.Mobile_RequireOperator', 1;
    IF OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Mobile_ResolveCompanyForOperator',N'P')) IS NULL
       OR HASHBYTES('SHA2_256',CONVERT(varbinary(max),OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Mobile_ResolveCompanyForOperator',N'P'))))
          <> 0xD21A8B693EF1FF646B4C9003CF76ACA8388876E2E984853351E318BF73D94E5B
        THROW 52102, N'Definition mismatch: RUTTO.Mobile_ResolveCompanyForOperator', 1;
    EXEC sys.sp_executesql N'-- Restore exact prior mobile definitions. Guard current hashes before execution.
ALTER PROCEDURE [RUTTO].[Mobile_RequireOperator]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @CompanyId IS NULL OR @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N''INVALID_REQUEST'', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM [security].[Applications] a
        JOIN [security].[ApplicationUsers] au ON au.ApplicationId = a.Id AND au.IsActive = 1
        JOIN [security].[Users] u ON u.Id = au.UserId
        JOIN [security].[UserRoles] ur ON ur.UserId = u.Id AND ur.ApplicationId = a.Id
        JOIN [security].[Roles] r ON r.Id = ur.RoleId AND r.ApplicationId = a.Id
        JOIN [security].[CompanyApplications] ca ON ca.ApplicationId = a.Id AND ca.IsActive = 1
        JOIN [security].[GeneralCompanies] c ON c.Id = ca.GeneralCompanyId AND c.IsActive = 1
        WHERE a.Id = @ApplicationId AND a.Code = N''RUTTO'' AND a.IsActive = 1
          AND u.Id = @UserId AND u.IsActive = 1 AND u.IsDeleted = 0 AND u.IsBlocked = 0
          AND u.EmailActivated = 1 AND u.SalesActivationStatus = 1
          AND r.Name COLLATE Latin1_General_100_CI_AS = N''Operador''
          AND c.Id = @CompanyId
    )
        THROW 52002, N''FORBIDDEN'', 1;
END;';
    EXEC sys.sp_executesql N'ALTER PROCEDURE [RUTTO].[Mobile_ResolveCompanyForOperator]
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N''INVALID_REQUEST'', 1;

    -- The token application must be RUTTOAPP with an active operator role.
    IF NOT EXISTS (
        SELECT 1 FROM security.Applications a
        JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.UserId=@UserId AND au.IsActive=1
        JOIN security.Users u ON u.Id=au.UserId
        JOIN security.UserRoles ur ON ur.UserId=u.Id AND ur.ApplicationId=a.Id
        JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=a.Id
        WHERE a.Id=@ApplicationId AND a.Code=N''RUTTOAPP'' AND a.IsActive=1
          AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0
          AND u.EmailActivated=1 AND u.SalesActivationStatus=1
          AND r.Name COLLATE Latin1_General_100_CI_AS=N''Operador''
    ) THROW 52002, N''FORBIDDEN'', 1;

    -- Existing operation procedures require the canonical RUTTO application.
    DECLARE @RuttoId uniqueidentifier;
    IF (SELECT COUNT_BIG(*) FROM security.Applications WHERE Code=N''RUTTO'' AND IsActive=1) <> 1
        THROW 52002, N''FORBIDDEN'', 1;
    SELECT @RuttoId=Id FROM security.Applications WHERE Code=N''RUTTO'' AND IsActive=1;
    IF NOT EXISTS (
        SELECT 1 FROM security.ApplicationUsers au
        JOIN security.UserRoles ur ON ur.UserId=au.UserId AND ur.ApplicationId=au.ApplicationId
        JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=au.ApplicationId
        WHERE au.UserId=@UserId AND au.ApplicationId=@RuttoId AND au.IsActive=1
          AND r.Name COLLATE Latin1_General_100_CI_AS=N''Operador''
    ) THROW 52002, N''FORBIDDEN'', 1;
    DECLARE @CompanyId uniqueidentifier;
    IF (SELECT COUNT_BIG(*) FROM RUTTO.Operador o
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=o.CompanyId AND ca.ApplicationId=@RuttoId AND ca.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1) <> 1
        THROW 52002, N''FORBIDDEN'', 1;
    SELECT @CompanyId=o.CompanyId FROM RUTTO.Operador o
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=o.CompanyId AND ca.ApplicationId=@RuttoId AND ca.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1;
    IF @CompanyId IS NULL THROW 52002, N''FORBIDDEN'', 1;
    SELECT @CompanyId AS CompanyId, @RuttoId AS ApplicationId;
END;';
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
