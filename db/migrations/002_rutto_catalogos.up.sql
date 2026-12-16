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

    IF EXISTS (
        SELECT 1
        FROM @Catalogs AS e
        JOIN sys.tables AS t ON t.schema_id = @SchemaId AND t.name = e.TableName
        WHERE NOT EXISTS (
            SELECT 1 FROM sys.columns AS c
            WHERE c.object_id = t.object_id AND c.name = N'CompanyId'
                AND c.user_type_id = TYPE_ID(N'uniqueidentifier') AND c.is_nullable = 0
        ) OR NOT EXISTS (
            SELECT 1 FROM sys.columns AS c
            JOIN sys.indexes AS i ON i.object_id = c.object_id
                AND i.is_primary_key = 1 AND i.is_disabled = 0
            JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
                AND ic.column_id = c.column_id AND ic.key_ordinal = 1
            WHERE c.object_id = t.object_id AND c.name = e.IdName
                AND c.user_type_id = TYPE_ID(N'bigint') AND c.is_identity = 1 AND c.is_nullable = 0
                AND NOT EXISTS (
                    SELECT 1 FROM sys.index_columns AS extra
                    WHERE extra.object_id = i.object_id AND extra.index_id = i.index_id AND extra.key_ordinal > 1
                )
        ) OR (e.CodeName IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM sys.columns AS c
            WHERE c.object_id = t.object_id AND c.name = e.CodeName
                AND c.user_type_id = TYPE_ID(N'nvarchar') AND c.max_length = 100
                AND c.is_nullable = 0 AND c.is_computed = 0
        )) OR NOT EXISTS (
            SELECT 1
            FROM sys.foreign_keys AS fk
            JOIN sys.foreign_key_columns AS fc ON fc.constraint_object_id = fk.object_id
            WHERE fk.parent_object_id = t.object_id
                AND fk.referenced_object_id = OBJECT_ID(N'security.GeneralCompanies', N'U')
                AND fk.is_disabled = 0 AND fk.is_not_trusted = 0
                AND COL_NAME(t.object_id, fc.parent_column_id) = N'CompanyId'
                AND COL_NAME(fk.referenced_object_id, fc.referenced_column_id) = N'Id'
                AND NOT EXISTS (
                    SELECT 1 FROM sys.foreign_key_columns AS extra
                    WHERE extra.constraint_object_id = fk.object_id AND extra.constraint_column_id > 1
                )
        )
    )
        THROW 51103, N'La estructura de claves y códigos RUTTO no coincide con 001.', 1;

    IF EXISTS (
        SELECT 1
        FROM (VALUES (N'OrigenUbicacionId'), (N'DestinoUbicacionId')) AS expected(RouteColumn)
        WHERE NOT EXISTS (
            SELECT 1
            FROM sys.foreign_keys AS fk
            JOIN sys.foreign_key_columns AS company ON company.constraint_object_id = fk.object_id
                AND company.constraint_column_id = 1
            JOIN sys.foreign_key_columns AS location ON location.constraint_object_id = fk.object_id
                AND location.constraint_column_id = 2
            WHERE fk.parent_object_id = @RouteId AND fk.referenced_object_id = @LocationId
                AND fk.is_disabled = 0 AND fk.is_not_trusted = 0
                AND COL_NAME(@RouteId, company.parent_column_id) = N'CompanyId'
                AND COL_NAME(@LocationId, company.referenced_column_id) = N'CompanyId'
                AND COL_NAME(@RouteId, location.parent_column_id) = expected.RouteColumn
                AND COL_NAME(@LocationId, location.referenced_column_id) = N'UbicacionId'
                AND NOT EXISTS (
                    SELECT 1 FROM sys.foreign_key_columns AS extra
                    WHERE extra.constraint_object_id = fk.object_id AND extra.constraint_column_id > 2
                )
        )
    )
        THROW 51103, N'Las relaciones compuestas de Ruta y Ubicacion no coinciden con 001.', 1;

    IF COL_LENGTH(N'RUTTO.Ubicacion', N'Activa') IS NOT NULL
        OR OBJECT_ID(N'RUTTO.DF_Ubicacion_Activa', N'D') IS NOT NULL
        OR EXISTS (
            SELECT 1
            FROM @Catalogs AS e
            JOIN sys.tables AS t ON t.schema_id = @SchemaId AND t.name = e.TableName
            JOIN sys.indexes AS i ON i.object_id = t.object_id
            JOIN sys.index_columns AS company
                ON company.object_id = i.object_id AND company.index_id = i.index_id AND company.key_ordinal = 1
            WHERE e.IndexName IS NOT NULL AND (
                i.name = e.IndexName
                OR (
                    i.is_unique = 1
                    AND COL_NAME(t.object_id, company.column_id) IN (N'CompanyId', e.CodeName)
                    AND EXISTS (
                        SELECT 1 FROM sys.index_columns AS code
                        WHERE code.object_id = i.object_id AND code.index_id = i.index_id AND code.key_ordinal = 2
                            AND COL_NAME(t.object_id, code.column_id) = CASE
                                WHEN COL_NAME(t.object_id, company.column_id) = N'CompanyId' THEN e.CodeName
                                ELSE N'CompanyId'
                            END
                    )
                    AND NOT EXISTS (
                        SELECT 1 FROM sys.index_columns AS extra
                        WHERE extra.object_id = i.object_id AND extra.index_id = i.index_id AND extra.key_ordinal > 2
                    )
                )
            )
        )
        THROW 51104, N'Ya existen objetos de la migración 002 o índices equivalentes.', 1;

    EXEC sys.sp_executesql N'
        IF EXISTS (
            SELECT 1 FROM RUTTO.Operador
            GROUP BY CompanyId, CodigoOperador HAVING COUNT_BIG(*) > 1
        )
            THROW 51105, N''Hay códigos de Operador duplicados por compañía.'', 1;
        IF EXISTS (
            SELECT 1 FROM RUTTO.Unidad
            GROUP BY CompanyId, CodigoUnidad HAVING COUNT_BIG(*) > 1
        )
            THROW 51105, N''Hay códigos de Unidad duplicados por compañía.'', 1;
        IF EXISTS (
            SELECT 1 FROM RUTTO.Ruta
            GROUP BY CompanyId, CodigoRuta HAVING COUNT_BIG(*) > 1
        )
            THROW 51105, N''Hay códigos de Ruta duplicados por compañía.'', 1;
    ';

    EXEC sys.sp_executesql N'
        ALTER TABLE RUTTO.Ubicacion
            ADD Activa bit NOT NULL CONSTRAINT DF_Ubicacion_Activa DEFAULT (1) WITH VALUES;
        CREATE UNIQUE INDEX UX_Operador_Company_Codigo ON RUTTO.Operador (CompanyId, CodigoOperador);
        CREATE UNIQUE INDEX UX_Unidad_Company_Codigo ON RUTTO.Unidad (CompanyId, CodigoUnidad);
        CREATE UNIQUE INDEX UX_Ruta_Company_Codigo ON RUTTO.Ruta (CompanyId, CodigoRuta);
    ';

    EXEC sys.sp_addextendedproperty
        @name = N'RUTTO.MigrationOwner', @value = N'002_rutto_catalogos',
        @level0type = N'SCHEMA', @level0name = N'RUTTO',
        @level1type = N'TABLE', @level1name = N'Ubicacion',
        @level2type = N'COLUMN', @level2name = N'Activa';

    DECLARE @TableName sysname;
    DECLARE @IndexName sysname;
    DECLARE indexes CURSOR LOCAL FAST_FORWARD FOR
        SELECT TableName, IndexName FROM @Catalogs WHERE IndexName IS NOT NULL;

    OPEN indexes;
    FETCH NEXT FROM indexes INTO @TableName, @IndexName;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC sys.sp_addextendedproperty
            @name = N'RUTTO.MigrationOwner', @value = N'002_rutto_catalogos',
            @level0type = N'SCHEMA', @level0name = N'RUTTO',
            @level1type = N'TABLE', @level1name = @TableName,
            @level2type = N'INDEX', @level2name = @IndexName;
        FETCH NEXT FROM indexes INTO @TableName, @IndexName;
    END;
    CLOSE indexes;
    DEALLOCATE indexes;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
