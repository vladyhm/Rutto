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
          <> 0xC916DCD77FFF2BA44D4A3FA3C96537E6925EB932FDB331CA140655704B2A08E4
        THROW 52102, N'Definition mismatch: RUTTO.Mobile_RequireOperator', 1;
    IF OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Mobile_ResolveCompanyForOperator',N'P')) IS NULL
       OR HASHBYTES('SHA2_256',CONVERT(varbinary(max),OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Mobile_ResolveCompanyForOperator',N'P'))))
          <> 0x3DEF989307C31CDB0483ED2CDD155B0304A203C00E01F3128893EDB1DDE62333
        THROW 52102, N'Definition mismatch: RUTTO.Mobile_ResolveCompanyForOperator', 1;
    EXEC sys.sp_executesql N'-- SPEC09 T014 rev3. MarVirtualDb_Dev only. Apply through guarded runner.
ALTER PROCEDURE [RUTTO].[Mobile_RequireOperator]
    @CompanyId uniqueidentifier,
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @CompanyId IS NULL OR @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N''INVALID_REQUEST'', 1;

    -- The token identifies the mobile app. No web-user membership is required.
    IF NOT EXISTS (
        SELECT 1
        FROM security.Applications a
        JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.IsActive=1
        JOIN security.Users u ON u.Id=au.UserId
        JOIN security.UserRoles ur ON ur.UserId=u.Id AND ur.ApplicationId=a.Id
        JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=a.Id
        WHERE a.Id=@ApplicationId AND a.Code=N''RUTTOAPP'' AND a.IsActive=1
          AND u.Id=@UserId AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0
          AND u.EmailActivated=1 AND u.SalesActivationStatus=1
          AND r.Name COLLATE Latin1_General_100_CI_AS=N''Operador''
    ) THROW 52002, N''FORBIDDEN'', 1;

    -- Resolve only an unambiguous active operator/company in canonical RUTTO.
    IF (SELECT COUNT_BIG(*) FROM security.Applications
        WHERE Code=N''RUTTO'' AND IsActive=1) <> 1
        THROW 52002, N''FORBIDDEN'', 1;
    IF (SELECT COUNT_BIG(*)
        FROM RUTTO.Operador o
        JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
        JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N''RUTTO'' AND a.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1) <> 1
        THROW 52002, N''FORBIDDEN'', 1;
    IF NOT EXISTS (
        SELECT 1 FROM RUTTO.Operador o
        JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
        JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
        JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N''RUTTO'' AND a.IsActive=1
        WHERE o.UserId=@UserId AND o.Activo=1 AND o.CompanyId=@CompanyId
    ) THROW 52002, N''FORBIDDEN'', 1;
END;';
    EXEC sys.sp_executesql N'ALTER PROCEDURE [RUTTO].[Mobile_ResolveCompanyForOperator]
    @UserId uniqueidentifier,
    @ApplicationId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @UserId IS NULL OR @ApplicationId IS NULL
        THROW 52001, N''INVALID_REQUEST'', 1;
    DECLARE @CompanyId uniqueidentifier;
    SELECT @CompanyId=MIN(CONVERT(char(36),o.CompanyId))
    FROM RUTTO.Operador o
    JOIN security.GeneralCompanies c ON c.Id=o.CompanyId AND c.IsActive=1
    JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=c.Id AND ca.IsActive=1
    JOIN security.Applications a ON a.Id=ca.ApplicationId AND a.Code=N''RUTTO'' AND a.IsActive=1
    WHERE o.UserId=@UserId AND o.Activo=1
    HAVING COUNT_BIG(*)=1;
    IF @CompanyId IS NULL THROW 52002, N''FORBIDDEN'', 1;
    EXEC RUTTO.Mobile_RequireOperator @CompanyId, @UserId, @ApplicationId;
    SELECT @CompanyId AS CompanyId, @ApplicationId AS ApplicationId;
END;';
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
