-- SPEC09. Destino verificado para DEV; aplicar solo después de resolver jornadas duplicadas.
DECLARE @ExpectedDatabase sysname = N'MarVirtualDb_Dev';
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
    THROW 51300, N'La migración 004 debe ejecutarse fuera de una transacción externa.', 1;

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
    THROW 51301, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @LockResult int;
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RUTTO:migration:001',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 5000;
    IF @LockResult < 0
        THROW 51302, N'No se obtuvo el bloqueo de migraciones RUTTO.', 1;

    DECLARE @JornadaId int = OBJECT_ID(N'RUTTO.Jornada', N'U');
    IF @JornadaId IS NULL OR NOT EXISTS (
        SELECT 1 FROM sys.extended_properties
        WHERE class = 1 AND major_id = @JornadaId AND minor_id = 0
          AND name = N'RUTTO.MigrationOwner' AND value = N'001_rutto_schema'
    )
        THROW 51303, N'RUTTO.Jornada no coincide con la migración 001 esperada.', 1;

    IF EXISTS (
        SELECT 1 FROM [RUTTO].[Jornada]
        WHERE [FinEn] IS NULL
        GROUP BY [CompanyId], [OperadorId]
        HAVING COUNT_BIG(*) > 1
    )
        THROW 51304, N'Hay más de una jornada abierta para un operador; se requiere conciliación manual.', 1;

    IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = @JornadaId AND name = N'UX_Jornada_Company_Operador_Open')
        THROW 51305, N'El nombre UX_Jornada_Company_Operador_Open ya está ocupado por un objeto no conciliado.', 1;

    CREATE UNIQUE INDEX [UX_Jornada_Company_Operador_Open]
        ON [RUTTO].[Jornada] ([CompanyId], [OperadorId])
        WHERE [FinEn] IS NULL;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
