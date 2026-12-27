-- SPEC09 rollback de unicidad. No modifica datos de jornadas.
DECLARE @ExpectedDatabase sysname = N'MarVirtualDb_Dev';
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
    THROW 51310, N'El rollback 004 debe ejecutarse fuera de una transacción externa.', 1;

SET XACT_ABORT ON;

IF @ExpectedDatabase IS NULL
    OR DATALENGTH(@ExpectedDatabase) <> DATALENGTH(DB_NAME())
    OR @ExpectedDatabase COLLATE Latin1_General_100_BIN2 <> DB_NAME() COLLATE Latin1_General_100_BIN2
    THROW 51311, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @LockResult int;
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RUTTO:migration:001',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 5000;
    IF @LockResult < 0
        THROW 51312, N'No se obtuvo el bloqueo de migraciones RUTTO.', 1;

    IF EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'RUTTO.Jornada', N'U')
          AND name = N'UX_Jornada_Company_Operador_Open'
    )
        DROP INDEX [UX_Jornada_Company_Operador_Open] ON [RUTTO].[Jornada];

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
