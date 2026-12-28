-- SPEC 010. Aplicar tras revisar el catálogo de seguridad y las asignaciones iniciales.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() <> N'MarVirtualDb_Dev' THROW 52100, N'Unexpected database', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    IF OBJECT_ID(N'security.UserCompanyApplications', N'U') IS NOT NULL
        THROW 52101, N'Relation already exists', 1;
    CREATE TABLE security.UserCompanyApplications (
        GeneralCompanyId uniqueidentifier NOT NULL,
        ApplicationId uniqueidentifier NOT NULL,
        UserId uniqueidentifier NOT NULL,
        IsActive bit NOT NULL CONSTRAINT DF_UserCompanyApplications_IsActive DEFAULT (1),
        CreatedAt datetime2(3) NOT NULL CONSTRAINT DF_UserCompanyApplications_CreatedAt DEFAULT SYSUTCDATETIME(),
        CreatedByUserId uniqueidentifier NOT NULL,
        UpdatedAt datetime2(3) NULL,
        CONSTRAINT PK_UserCompanyApplications PRIMARY KEY (GeneralCompanyId, ApplicationId, UserId),
        CONSTRAINT FK_UserCompanyApplications_CompanyApp FOREIGN KEY (GeneralCompanyId, ApplicationId)
            REFERENCES security.CompanyApplications (GeneralCompanyId, ApplicationId),
        CONSTRAINT FK_UserCompanyApplications_UserApp FOREIGN KEY (ApplicationId, UserId)
            REFERENCES security.ApplicationUsers (ApplicationId, UserId),
        CONSTRAINT FK_UserCompanyApplications_Creator FOREIGN KEY (CreatedByUserId)
            REFERENCES security.Users (Id)
    );
    CREATE INDEX IX_UserCompanyApplications_User
        ON security.UserCompanyApplications (UserId, ApplicationId, IsActive, GeneralCompanyId);
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
