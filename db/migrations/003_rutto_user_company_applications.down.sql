-- Ejecutar después de revertir los consumidores. Una tabla con asignaciones requiere revisión de rollback.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() <> N'MarVirtualDb_Dev' THROW 52100, N'Unexpected database', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    IF OBJECT_ID(N'security.UserCompanyApplications', N'U') IS NULL
        THROW 52102, N'Relation missing', 1;
    IF EXISTS (SELECT 1 FROM security.UserCompanyApplications WITH (TABLOCKX, HOLDLOCK))
        THROW 52103, N'Relation contains assignments', 1;
    DROP TABLE security.UserCompanyApplications;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
