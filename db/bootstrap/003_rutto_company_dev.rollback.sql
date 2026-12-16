-- Bind @ExpectedDatabase and @ExpectedEnabledAt by the client before this batch.
-- Roll back only the association inserted during DEV-CONFIG for SPEC 03.
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF @ExpectedDatabase IS NULL OR DB_NAME() <> @ExpectedDatabase OR DB_NAME() NOT LIKE N'%[_]Dev'
    THROW 51860, N'La reversión de compañía solo está autorizada en la base DEV confirmada.', 1;

IF @ExpectedEnabledAt IS NULL
    THROW 51861, N'Falta la marca privada de la asociación creada.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @CompanyName nvarchar(100) = N'Transportes El Minero';
    DECLARE @CompanyId uniqueidentifier;
    DECLARE @ApplicationId uniqueidentifier;

    SELECT @CompanyId = Id
    FROM security.GeneralCompanies WITH (UPDLOCK, HOLDLOCK)
    WHERE Name COLLATE Latin1_General_100_BIN2 = @CompanyName COLLATE Latin1_General_100_BIN2
      AND DATALENGTH(Name) = DATALENGTH(@CompanyName);

    IF @@ROWCOUNT <> 1
        THROW 51862, N'No se identificó una compañía única para revertir.', 1;

    SELECT @ApplicationId = Id
    FROM security.Applications WITH (UPDLOCK, HOLDLOCK)
    WHERE Code = N'RUTTO';

    IF @@ROWCOUNT <> 1
        THROW 51863, N'No se identificó una aplicación RUTTO única para revertir.', 1;

    DELETE FROM security.CompanyApplications
    WHERE GeneralCompanyId = @CompanyId
      AND ApplicationId = @ApplicationId
      AND IsActive = 1
      AND EnabledAt = @ExpectedEnabledAt;

    IF @@ROWCOUNT <> 1
        THROW 51864, N'La asociación no coincide con la fila creada por SPEC 03.', 1;

    COMMIT TRANSACTION;

    SELECT CAST(1 AS bit) AS AssociationRemoved;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
