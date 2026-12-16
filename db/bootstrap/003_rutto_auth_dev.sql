-- Bootstrap de seguridad RUTTO para DEV únicamente.
-- No incluye credenciales ni altera contraseña, CompanyId o estado de Users.
-- Ejecutar conectado a MarVirtualDb_Dev; el guard de DB_NAME evita otro destino.
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ExpectedDatabase sysname = N'MarVirtualDb_Dev';
DECLARE @ApplicationCode nvarchar(50) = N'RUTTO';
DECLARE @ApplicationName nvarchar(100) = N'RUTTO';
-- Supply the authorized DEV account transiently via sqlcmd -v BootstrapEmail=<value>.
-- Never commit a real email or expose the value in command output/logs.
DECLARE @BootstrapEmail nvarchar(256) = NULLIF(N'$(BootstrapEmail)', N'');
DECLARE @ApplicationId uniqueidentifier;
DECLARE @UserId uniqueidentifier;
DECLARE @UserName nvarchar(100);
DECLARE @RoleId int;
DECLARE @UserCount int;

IF DB_NAME() <> @ExpectedDatabase
BEGIN
    ;THROW 51300, N'Database name does not match the approved RUTTO DEV target.', 1;
END;

IF @BootstrapEmail IS NULL
BEGIN
    ;THROW 51305, N'BootstrapEmail must be supplied through a protected DEV invocation.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    SELECT @UserCount = COUNT(*)
    FROM security.Users WITH (UPDLOCK, HOLDLOCK)
    WHERE Email = @BootstrapEmail AND IsDeleted = 0;

    IF @UserCount <> 1
    BEGIN
        THROW 51301, N'Expected exactly one non-deleted bootstrap user.', 1;
    END;

    SELECT @UserId = Id, @UserName = UserName
    FROM security.Users WITH (UPDLOCK, HOLDLOCK)
    WHERE Email = @BootstrapEmail AND IsDeleted = 0;

    IF NOT EXISTS
    (
        SELECT 1 FROM security.Users
        WHERE Id = @UserId AND IsActive = 1 AND SalesActivationStatus = 1
          AND EmailActivated = 1 AND IsBlocked = 0 AND IsDeleted = 0
    )
    BEGIN
        THROW 51304, N'Bootstrap user is not eligible for RUTTO login.', 1;
    END;

    SELECT @ApplicationId = Id
    FROM security.Applications WITH (UPDLOCK, HOLDLOCK)
    WHERE Code = @ApplicationCode;

    IF @ApplicationId IS NULL
    BEGIN
        SET @ApplicationId = NEWID();
        INSERT INTO security.Applications (Id, Code, Name, IsActive, CreatedAt)
        VALUES (@ApplicationId, @ApplicationCode, @ApplicationName, 1, SYSUTCDATETIME());
    END;

    IF NOT EXISTS
    (
        SELECT 1 FROM security.Applications
        WHERE Id = @ApplicationId AND IsActive = 1
    )
    BEGIN
        THROW 51302, N'RUTTO application exists but is not active.', 1;
    END;

    IF NOT EXISTS
    (
        SELECT 1 FROM security.ApplicationUsers WITH (UPDLOCK, HOLDLOCK)
        WHERE ApplicationId = @ApplicationId AND UserId = @UserId AND IsActive = 1
    )
    BEGIN
        IF EXISTS
        (
            SELECT 1 FROM security.ApplicationUsers WITH (UPDLOCK, HOLDLOCK)
            WHERE ApplicationId = @ApplicationId AND UserId = @UserId
        )
            UPDATE security.ApplicationUsers
            SET IsActive = 1
            WHERE ApplicationId = @ApplicationId AND UserId = @UserId;
        ELSE
            INSERT INTO security.ApplicationUsers (ApplicationId, UserId, IsActive, JoinedAt)
            VALUES (@ApplicationId, @UserId, 1, SYSUTCDATETIME());
    END;

    DECLARE @RoleNames TABLE (Name nvarchar(50) NOT NULL PRIMARY KEY, Description nvarchar(200) NOT NULL);
    INSERT INTO @RoleNames (Name, Description)
    VALUES (N'Administrador', N'Acceso administrador inicial de RUTTO'),
           (N'Operador', N'Acceso operador de RUTTO');

    DECLARE role_cursor CURSOR LOCAL FAST_FORWARD FOR
        SELECT Name, Description FROM @RoleNames ORDER BY Name;
    DECLARE @RoleName nvarchar(50), @RoleDescription nvarchar(200);
    OPEN role_cursor;
    FETCH NEXT FROM role_cursor INTO @RoleName, @RoleDescription;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @RoleId = Id
        FROM security.Roles WITH (UPDLOCK, HOLDLOCK)
        WHERE ApplicationId = @ApplicationId AND Name = @RoleName;

        IF @RoleId IS NULL
        BEGIN
            INSERT INTO security.Roles (Name, Description, ApplicationId)
            VALUES (@RoleName, @RoleDescription, @ApplicationId);
            SET @RoleId = CONVERT(int, SCOPE_IDENTITY());
        END;

        IF @RoleName = N'Administrador' AND NOT EXISTS
        (
            SELECT 1 FROM security.UserRoles WITH (UPDLOCK, HOLDLOCK)
            WHERE ApplicationId = @ApplicationId AND UserId = @UserId AND RoleId = @RoleId
        )
            INSERT INTO security.UserRoles (ApplicationId, UserId, RoleId, AssignedAt)
            VALUES (@ApplicationId, @UserId, @RoleId, SYSUTCDATETIME());

        SET @RoleId = NULL;
        FETCH NEXT FROM role_cursor INTO @RoleName, @RoleDescription;
    END;
    CLOSE role_cursor;
    DEALLOCATE role_cursor;

    IF NOT EXISTS
    (
        SELECT 1
        FROM security.UserRoles ur
        JOIN security.Roles r ON r.Id = ur.RoleId AND r.ApplicationId = ur.ApplicationId
        WHERE ur.ApplicationId = @ApplicationId AND ur.UserId = @UserId AND r.Name = N'Administrador'
    )
    BEGIN
        THROW 51303, N'Administrator role assignment did not verify.', 1;
    END;

    COMMIT TRANSACTION;

    SELECT N'RUTTO_DEV_BOOTSTRAP_OK' AS Result,
           CONVERT(bit, 1) AS ApplicationActive,
           CONVERT(bit, 1) AS MembershipActive,
           CONVERT(bit, 1) AS AdministratorAssigned,
           CONVERT(bit, CASE WHEN EXISTS
           (
               SELECT 1 FROM security.Roles
               WHERE ApplicationId = @ApplicationId AND Name = N'Operador'
           ) THEN 1 ELSE 0 END) AS OperatorRoleAvailable,
           CONVERT(bit, CASE WHEN EXISTS
           (
               SELECT 1 FROM security.UserRoles ur
               JOIN security.Roles r ON r.Id = ur.RoleId AND r.ApplicationId = ur.ApplicationId
               WHERE ur.ApplicationId = @ApplicationId AND ur.UserId = @UserId AND r.Name = N'Operador'
           ) THEN 1 ELSE 0 END) AS OperatorAssigned;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
