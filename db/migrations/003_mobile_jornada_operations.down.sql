-- SPEC09 rollback. Destino verificado para esta migración en DEV.
-- Revertir API primero. No eliminar claves de idempotencia ya usadas.
DECLARE @ExpectedDatabase sysname = N'MarVirtualDb_Dev';
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
    THROW 51210, N'El rollback 003 debe ejecutarse fuera de una transacción externa.', 1;

SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

IF @ExpectedDatabase IS NULL
    OR DATALENGTH(@ExpectedDatabase) <> DATALENGTH(DB_NAME())
    OR @ExpectedDatabase COLLATE Latin1_General_100_BIN2 <> DB_NAME() COLLATE Latin1_General_100_BIN2
    THROW 51211, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @LockResult int;
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RUTTO:migration:001',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 5000;

    IF @LockResult < 0
        THROW 51212, N'No se obtuvo el bloqueo de migraciones RUTTO.', 1;

    DECLARE @EventoJornadaId int = OBJECT_ID(N'RUTTO.EventoJornada', N'U');
    DECLARE @JornadaId int = OBJECT_ID(N'RUTTO.Jornada', N'U');

    IF @EventoJornadaId IS NOT NULL AND COL_LENGTH(N'RUTTO.EventoJornada', N'OperationId') IS NOT NULL
       AND EXISTS (SELECT 1 FROM [RUTTO].[EventoJornada] WHERE [OperationId] IS NOT NULL)
        THROW 51213, N'El rollback requiere conservar OperationId porque ya hay operaciones registradas.', 1;

    IF @EventoJornadaId IS NOT NULL AND EXISTS (
        SELECT 1 FROM sys.indexes WHERE object_id = @EventoJornadaId AND name = N'UX_EventoJornada_Company_OperationId'
    )
        DROP INDEX [UX_EventoJornada_Company_OperationId] ON [RUTTO].[EventoJornada];

    IF @EventoJornadaId IS NOT NULL AND COL_LENGTH(N'RUTTO.EventoJornada', N'OperationId') IS NOT NULL
    BEGIN
        DECLARE @PropertyId int = (
            SELECT ep.class
            FROM sys.extended_properties ep
            JOIN sys.columns c ON c.object_id = ep.major_id AND c.column_id = ep.minor_id
            WHERE ep.class = 1 AND ep.major_id = @EventoJornadaId
              AND ep.name = N'RUTTO.MigrationOwner' AND ep.value = N'003_mobile_jornada_operations'
              AND c.name = N'OperationId'
        );
        IF @PropertyId IS NOT NULL
            EXEC sys.sp_dropextendedproperty
                @name = N'RUTTO.MigrationOwner',
                @level0type = N'SCHEMA', @level0name = N'RUTTO',
                @level1type = N'TABLE', @level1name = N'EventoJornada',
                @level2type = N'COLUMN', @level2name = N'OperationId';

        ALTER TABLE [RUTTO].[EventoJornada] DROP COLUMN [OperationId];
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
