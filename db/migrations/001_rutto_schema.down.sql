-- Bind @ExpectedDatabase from SECRET in the same SQL batch before running this file.
-- The deployment client must verify the authenticated database before executing DDL.
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
BEGIN
    RAISERROR(N'La reversión RUTTO debe ejecutarse fuera de una transacción externa.', 16, 1);
    RETURN;
END;

SET XACT_ABORT ON;

IF @ExpectedDatabase IS NULL OR @ExpectedDatabase COLLATE Latin1_General_100_BIN2 <> DB_NAME() COLLATE Latin1_General_100_BIN2
    THROW 51000, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

IF ISNULL(HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'VIEW DEFINITION'), 0) <> 1
    THROW 51010, N'La reversión requiere visibilidad de las dependencias de la base.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @LockResult int;
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RUTTO:migration:001',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 5000;

    IF @LockResult < 0
        THROW 51002, N'No se obtuvo el bloqueo de la migración RUTTO.', 1;

    DECLARE @SchemaId int = SCHEMA_ID(N'RUTTO');
    DECLARE @Tables table (TableName sysname PRIMARY KEY, ObjectId int NULL);

    INSERT INTO @Tables (TableName)
    VALUES (N'Operador'), (N'Unidad'), (N'Ubicacion'), (N'Ruta'),
        (N'Jornada'), (N'Viaje'), (N'EventoJornada');

    UPDATE expected
    SET ObjectId = t.object_id
    FROM @Tables AS expected
    JOIN sys.tables AS t ON t.schema_id = @SchemaId AND t.name = expected.TableName
    JOIN sys.extended_properties AS p
        ON p.class = 1 AND p.major_id = t.object_id AND p.minor_id = 0
        AND p.name = N'RUTTO.MigrationOwner' AND p.value = N'001_rutto_schema';

    IF EXISTS (SELECT 1 FROM @Tables WHERE ObjectId IS NULL)
        THROW 51011, N'Faltan tablas o marcas de propiedad de la migración RUTTO.', 1;

    DECLARE @OwnsSchema bit = 0;
    IF EXISTS (
        SELECT 1 FROM sys.extended_properties
        WHERE class = 3 AND major_id = @SchemaId AND minor_id = 0
            AND name = N'RUTTO.MigrationOwner' AND value = N'001_rutto_schema'
    )
        SET @OwnsSchema = 1;

    -- Exclusive table locks hold the empty check through commit or rollback.
    -- Dynamic SQL lets a failed ownership check exit before resolving table names.
    EXEC sys.sp_executesql N'
        IF EXISTS (SELECT 1 FROM [RUTTO].[Operador] WITH (TABLOCKX, HOLDLOCK))
            OR EXISTS (SELECT 1 FROM [RUTTO].[Unidad] WITH (TABLOCKX, HOLDLOCK))
            OR EXISTS (SELECT 1 FROM [RUTTO].[Ubicacion] WITH (TABLOCKX, HOLDLOCK))
            OR EXISTS (SELECT 1 FROM [RUTTO].[Ruta] WITH (TABLOCKX, HOLDLOCK))
            OR EXISTS (SELECT 1 FROM [RUTTO].[Jornada] WITH (TABLOCKX, HOLDLOCK))
            OR EXISTS (SELECT 1 FROM [RUTTO].[Viaje] WITH (TABLOCKX, HOLDLOCK))
            OR EXISTS (SELECT 1 FROM [RUTTO].[EventoJornada] WITH (TABLOCKX, HOLDLOCK))
            THROW 51012, N''La reversión requiere tablas RUTTO vacías.'', 1;
    ';

    IF EXISTS (
        SELECT 1
        FROM sys.foreign_keys AS f
        JOIN @Tables AS target ON target.ObjectId = f.referenced_object_id
        WHERE NOT EXISTS (SELECT 1 FROM @Tables WHERE ObjectId = f.parent_object_id)
    )
        THROW 51013, N'Hay claves foráneas externas hacia las tablas RUTTO.', 1;

    IF EXISTS (
        SELECT 1
        FROM sys.sql_expression_dependencies AS d
        JOIN @Tables AS target
            ON d.referenced_id = target.ObjectId
            OR (
                d.referenced_id IS NULL AND d.referenced_server_name IS NULL
                AND (d.referenced_database_name IS NULL OR d.referenced_database_name = DB_NAME())
                AND d.referenced_schema_name = N'RUTTO' AND d.referenced_entity_name = target.TableName
            )
        WHERE NOT EXISTS (SELECT 1 FROM @Tables WHERE ObjectId = d.referencing_id)
    )
        THROW 51014, N'Hay objetos SQL externos con dependencias hacia las tablas RUTTO.', 1;

    IF EXISTS (
        SELECT 1
        FROM sys.synonyms AS s
        JOIN @Tables AS target ON PARSENAME(s.base_object_name, 1) = target.TableName
        WHERE PARSENAME(s.base_object_name, 2) = N'RUTTO'
            AND (PARSENAME(s.base_object_name, 3) IS NULL OR PARSENAME(s.base_object_name, 3) = DB_NAME())
    )
        THROW 51015, N'Hay sinónimos hacia las tablas RUTTO.', 1;

    EXEC(N'
        DROP TABLE [RUTTO].[EventoJornada];
        DROP TABLE [RUTTO].[Viaje];
        DROP TABLE [RUTTO].[Jornada];
        DROP TABLE [RUTTO].[Ruta];
        DROP TABLE [RUTTO].[Ubicacion];
        DROP TABLE [RUTTO].[Unidad];
        DROP TABLE [RUTTO].[Operador];
    ');

    IF @OwnsSchema = 1
    BEGIN
        IF EXISTS (SELECT 1 FROM sys.objects WHERE schema_id = @SchemaId)
            OR EXISTS (SELECT 1 FROM sys.types WHERE schema_id = @SchemaId)
            OR EXISTS (SELECT 1 FROM sys.xml_schema_collections WHERE schema_id = @SchemaId)
        BEGIN
            EXEC sys.sp_dropextendedproperty
                @name = N'RUTTO.MigrationOwner', @level0type = N'SCHEMA', @level0name = N'RUTTO';
        END
        ELSE
            EXEC(N'DROP SCHEMA [RUTTO]');
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
