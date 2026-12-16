-- Bind @ExpectedDatabase from SECRET in the same SQL batch before running this file.
-- Verify the authenticated DEV database before submitting the batch.
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
BEGIN
    RAISERROR(N'La migración 002 debe ejecutarse fuera de una transacción externa.', 16, 1);
    RETURN;
END;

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
    THROW 51100, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @LockResult int;
    -- Share the schema migration lock with 001 to avoid concurrent apply/revert.
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RUTTO:migration:001',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 5000;

    IF @LockResult < 0
        THROW 51101, N'No se obtuvo el bloqueo de migraciones RUTTO.', 1;

    DECLARE @SchemaId int = SCHEMA_ID(N'RUTTO');
    DECLARE @Catalogs table (
        TableName sysname PRIMARY KEY,
        IdName sysname NOT NULL,
        CodeName sysname NULL,
        IndexName sysname NULL
    );

    INSERT @Catalogs (TableName, IdName, CodeName, IndexName)
    VALUES (N'Operador', N'OperadorId', N'CodigoOperador', N'UX_Operador_Company_Codigo'),
           (N'Unidad', N'UnidadId', N'CodigoUnidad', N'UX_Unidad_Company_Codigo'),
           (N'Ubicacion', N'UbicacionId', NULL, NULL),
           (N'Ruta', N'RutaId', N'CodigoRuta', N'UX_Ruta_Company_Codigo');

    IF @SchemaId IS NULL OR EXISTS (
        SELECT 1
        FROM @Catalogs AS e
        WHERE NOT EXISTS (
            SELECT 1
            FROM sys.tables AS t
            JOIN sys.extended_properties AS p
                ON p.class = 1 AND p.major_id = t.object_id AND p.minor_id = 0
            WHERE t.schema_id = @SchemaId AND t.name = e.TableName
                AND p.name = N'RUTTO.MigrationOwner' AND p.value = N'001_rutto_schema'
        )
    )
        THROW 51102, N'Faltan catálogos o sus marcas de propiedad de la migración 001.', 1;

    -- 001 marks the schema only when it created it.
    IF EXISTS (
        SELECT 1 FROM sys.extended_properties
        WHERE class = 3 AND major_id = @SchemaId AND minor_id = 0
            AND name = N'RUTTO.MigrationOwner' AND value <> N'001_rutto_schema'
    )
        THROW 51102, N'La marca de propiedad del esquema RUTTO no coincide con 001.', 1;

    DECLARE @LockProbe bigint;
    EXEC sys.sp_executesql N'
        SELECT TOP (1) @Probe = OperadorId FROM RUTTO.Operador WITH (TABLOCKX, HOLDLOCK);
        SELECT TOP (1) @Probe = RutaId FROM RUTTO.Ruta WITH (TABLOCKX, HOLDLOCK);
        SELECT TOP (1) @Probe = UbicacionId FROM RUTTO.Ubicacion WITH (TABLOCKX, HOLDLOCK);
        SELECT TOP (1) @Probe = UnidadId FROM RUTTO.Unidad WITH (TABLOCKX, HOLDLOCK);
    ', N'@Probe bigint OUTPUT', @Probe = @LockProbe OUTPUT;

    DECLARE @LocationId int = OBJECT_ID(N'RUTTO.Ubicacion', N'U');
    DECLARE @RouteId int = OBJECT_ID(N'RUTTO.Ruta', N'U');

    IF ISNULL(HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'VIEW DEFINITION'), 0) <> 1
        THROW 51106, N'La reversión requiere visibilidad de las dependencias de la base.', 1;

    DECLARE @ActiveColumnId int = COLUMNPROPERTY(@LocationId, N'Activa', 'ColumnId');
    IF NOT EXISTS (
        SELECT 1
        FROM sys.columns AS c
        JOIN sys.default_constraints AS d ON d.object_id = c.default_object_id
            AND d.parent_object_id = c.object_id AND d.parent_column_id = c.column_id
        JOIN sys.extended_properties AS p ON p.class = 1 AND p.major_id = c.object_id
            AND p.minor_id = c.column_id
        WHERE c.object_id = @LocationId AND c.column_id = @ActiveColumnId
            AND c.user_type_id = TYPE_ID(N'bit') AND c.is_nullable = 0 AND c.is_computed = 0
            AND d.name = N'DF_Ubicacion_Activa'
            AND REPLACE(REPLACE(REPLACE(d.definition, N'(', N''), N')', N''), N' ', N'') = N'1'
            AND p.name = N'RUTTO.MigrationOwner' AND p.value = N'002_rutto_catalogos'
    )
        THROW 51107, N'La columna de estado no coincide con la migración 002.', 1;

    IF EXISTS (
        SELECT 1 FROM @Catalogs AS e
        JOIN sys.tables AS t ON t.schema_id = @SchemaId AND t.name = e.TableName
        WHERE e.IndexName IS NOT NULL AND NOT EXISTS (
            SELECT 1
            FROM sys.indexes AS i
            JOIN sys.extended_properties AS p ON p.class = 7
                AND p.major_id = i.object_id AND p.minor_id = i.index_id
            JOIN sys.index_columns AS company ON company.object_id = i.object_id
                AND company.index_id = i.index_id AND company.key_ordinal = 1
            JOIN sys.index_columns AS code ON code.object_id = i.object_id
                AND code.index_id = i.index_id AND code.key_ordinal = 2
            WHERE i.object_id = t.object_id AND i.name = e.IndexName
                AND i.type = 2 AND i.is_unique = 1 AND i.has_filter = 0 AND i.is_disabled = 0
                AND i.is_primary_key = 0 AND i.is_unique_constraint = 0 AND i.ignore_dup_key = 0
                AND COL_NAME(t.object_id, company.column_id) = N'CompanyId'
                AND COL_NAME(t.object_id, code.column_id) = e.CodeName
                AND p.name = N'RUTTO.MigrationOwner' AND p.value = N'002_rutto_catalogos'
                AND NOT EXISTS (
                    SELECT 1 FROM sys.index_columns AS extra
                    WHERE extra.object_id = i.object_id AND extra.index_id = i.index_id
                        AND (extra.key_ordinal > 2 OR extra.is_included_column = 1)
                )
        )
    )
        THROW 51107, N'Los índices no coinciden con la migración 002.', 1;

    EXEC sys.sp_executesql N'
        IF EXISTS (SELECT 1 FROM RUTTO.Ubicacion WHERE Activa = 0)
            THROW 51108, N''Hay ubicaciones inactivas. Se conserva su estado.'', 1;
    ';

    IF EXISTS (
        SELECT 1
        FROM sys.sql_expression_dependencies AS d
        WHERE d.referenced_id = @LocationId
            AND d.referencing_id <> OBJECT_ID(N'RUTTO.DF_Ubicacion_Activa', N'D')
            AND (
                d.referenced_minor_id = @ActiveColumnId
                OR (d.referenced_minor_id = 0 AND OBJECTPROPERTY(d.referencing_id, 'IsProcedure') = 1)
            )
    )
        THROW 51109, N'Hay objetos SQL dependientes del estado de Ubicacion.', 1;

    EXEC sys.sp_executesql N'
        DROP INDEX UX_Operador_Company_Codigo ON RUTTO.Operador;
        DROP INDEX UX_Unidad_Company_Codigo ON RUTTO.Unidad;
        DROP INDEX UX_Ruta_Company_Codigo ON RUTTO.Ruta;
        ALTER TABLE RUTTO.Ubicacion DROP CONSTRAINT DF_Ubicacion_Activa;
        ALTER TABLE RUTTO.Ubicacion DROP COLUMN Activa;
    ';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
