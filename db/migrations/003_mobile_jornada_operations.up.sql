-- SPEC09. Destino verificado para esta migración en DEV.
DECLARE @ExpectedDatabase sysname = N'MarVirtualDb_Dev';
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
    THROW 51200, N'La migración 003 debe ejecutarse fuera de una transacción externa.', 1;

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
    THROW 51201, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @LockResult int;
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RUTTO:migration:001',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 5000;

    IF @LockResult < 0
        THROW 51202, N'No se obtuvo el bloqueo de migraciones RUTTO.', 1;

    DECLARE @JornadaId int = OBJECT_ID(N'RUTTO.Jornada', N'U');
    DECLARE @EventoJornadaId int = OBJECT_ID(N'RUTTO.EventoJornada', N'U');
    IF @JornadaId IS NULL OR @EventoJornadaId IS NULL
        THROW 51203, N'Faltan las tablas RUTTO requeridas por SPEC09.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM sys.extended_properties
        WHERE class = 1 AND major_id = @JornadaId AND minor_id = 0
          AND name = N'RUTTO.MigrationOwner' AND value = N'001_rutto_schema'
    ) OR NOT EXISTS (
        SELECT 1 FROM sys.extended_properties
        WHERE class = 1 AND major_id = @EventoJornadaId AND minor_id = 0
          AND name = N'RUTTO.MigrationOwner' AND value = N'001_rutto_schema'
    )
        THROW 51204, N'Las tablas RUTTO no pertenecen a la migración 001 esperada.', 1;

    IF COL_LENGTH(N'RUTTO.EventoJornada', N'OperationId') IS NULL
    BEGIN
        ALTER TABLE [RUTTO].[EventoJornada] ADD [OperationId] uniqueidentifier NULL;
        EXEC sys.sp_addextendedproperty
            @name = N'RUTTO.MigrationOwner', @value = N'003_mobile_jornada_operations',
            @level0type = N'SCHEMA', @level0name = N'RUTTO',
            @level1type = N'TABLE', @level1name = N'EventoJornada',
            @level2type = N'COLUMN', @level2name = N'OperationId';
    END
    ELSE IF NOT EXISTS (
        SELECT 1 FROM sys.columns c
        WHERE c.object_id = @EventoJornadaId AND c.name = N'OperationId'
          AND c.user_type_id = TYPE_ID(N'uniqueidentifier') AND c.is_nullable = 1
    )
        THROW 51206, N'EventoJornada.OperationId existe con un tipo o nulabilidad inesperados.', 1;
    ELSE IF NOT EXISTS (
        SELECT 1 FROM sys.extended_properties ep
        JOIN sys.columns c ON c.object_id = ep.major_id AND c.column_id = ep.minor_id
        WHERE ep.class = 1 AND ep.major_id = @EventoJornadaId
          AND ep.name = N'RUTTO.MigrationOwner' AND ep.value = N'003_mobile_jornada_operations'
          AND c.name = N'OperationId'
    )
        THROW 51207, N'EventoJornada.OperationId preexiste sin propiedad de esta migración.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = @EventoJornadaId AND name = N'UX_EventoJornada_Company_OperationId'
    )
        EXEC sys.sp_executesql N'CREATE UNIQUE INDEX [UX_EventoJornada_Company_OperationId]
            ON [RUTTO].[EventoJornada] ([CompanyId], [OperationId])
            WHERE [OperationId] IS NOT NULL;';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
