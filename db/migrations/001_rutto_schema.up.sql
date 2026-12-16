-- Bind @ExpectedDatabase from SECRET in the same SQL batch before running this file.
-- The deployment client must verify the authenticated database before executing DDL.
SET NOCOUNT ON;

IF @@TRANCOUNT <> 0
BEGIN
    RAISERROR(N'La migración RUTTO debe ejecutarse fuera de una transacción externa.', 16, 1);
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

IF @ExpectedDatabase IS NULL OR @ExpectedDatabase COLLATE Latin1_General_100_BIN2 <> DB_NAME() COLLATE Latin1_General_100_BIN2
    THROW 51000, N'La base actual no coincide con el destino autorizado de RUTTO.', 1;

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

    IF NOT EXISTS (
        SELECT 1
        FROM sys.columns AS c
        JOIN sys.indexes AS i
            ON i.object_id = c.object_id AND i.is_primary_key = 1 AND i.is_disabled = 0
        JOIN sys.index_columns AS ic
            ON ic.object_id = i.object_id AND ic.index_id = i.index_id
            AND ic.column_id = c.column_id AND ic.key_ordinal = 1
        WHERE c.object_id = OBJECT_ID(N'security.GeneralCompanies', N'U')
            AND c.name = N'Id' AND c.user_type_id = TYPE_ID(N'uniqueidentifier')
            AND c.is_nullable = 0
            AND NOT EXISTS (
                SELECT 1 FROM sys.index_columns AS extra
                WHERE extra.object_id = i.object_id AND extra.index_id = i.index_id AND extra.key_ordinal > 1
            )
    )
        THROW 51003, N'No se confirmó la clave de compañía compartida de RUTTO.', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM sys.columns AS c
        JOIN sys.indexes AS i
            ON i.object_id = c.object_id AND i.is_primary_key = 1 AND i.is_disabled = 0
        JOIN sys.index_columns AS ic
            ON ic.object_id = i.object_id AND ic.index_id = i.index_id
            AND ic.column_id = c.column_id AND ic.key_ordinal = 1
        WHERE c.object_id = OBJECT_ID(N'security.Users', N'U')
            AND c.name = N'Id' AND c.user_type_id = TYPE_ID(N'uniqueidentifier')
            AND c.is_nullable = 0
            AND NOT EXISTS (
                SELECT 1 FROM sys.index_columns AS extra
                WHERE extra.object_id = i.object_id AND extra.index_id = i.index_id AND extra.key_ordinal > 1
            )
    )
        THROW 51004, N'No se confirmó la clave de cuenta compartida de RUTTO.', 1;

    IF EXISTS (
        SELECT 1 FROM sys.objects
        WHERE schema_id = SCHEMA_ID(N'RUTTO')
            AND name IN (
                N'Operador', N'Unidad', N'Ubicacion', N'Ruta', N'Jornada', N'Viaje', N'EventoJornada'
            )
    )
        THROW 51005, N'Ya existe un objeto con nombre reservado por la migración RUTTO.', 1;

    IF EXISTS (
        SELECT 1 FROM sys.extended_properties
        WHERE class = 3 AND major_id = SCHEMA_ID(N'RUTTO') AND name = N'RUTTO.MigrationOwner'
    )
        THROW 51006, N'El esquema RUTTO ya tiene una marca de migración.', 1;

    IF SCHEMA_ID(N'RUTTO') IS NULL
    BEGIN
        EXEC(N'CREATE SCHEMA [RUTTO] AUTHORIZATION [dbo]');
        EXEC sys.sp_addextendedproperty
            @name = N'RUTTO.MigrationOwner', @value = N'001_rutto_schema',
            @level0type = N'SCHEMA', @level0name = N'RUTTO';
    END;

    CREATE TABLE [RUTTO].[Operador] (
        [OperadorId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [CodigoOperador] nvarchar(50) NOT NULL,
        [NombreCompleto] nvarchar(200) NOT NULL,
        [Telefono] nvarchar(32) NULL,
        [Activo] bit NOT NULL,
        [UserId] uniqueidentifier NULL,
        CONSTRAINT [PK_Operador] PRIMARY KEY ([OperadorId]),
        CONSTRAINT [UQ_Operador_Company_Operador] UNIQUE ([CompanyId], [OperadorId]),
        CONSTRAINT [FK_Operador_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id]),
        CONSTRAINT [FK_Operador_User] FOREIGN KEY ([UserId]) REFERENCES [security].[Users] ([Id])
    );

    CREATE UNIQUE INDEX [UX_Operador_Company_User]
        ON [RUTTO].[Operador] ([CompanyId], [UserId])
        WHERE [UserId] IS NOT NULL;

    CREATE TABLE [RUTTO].[Unidad] (
        [UnidadId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [CodigoUnidad] nvarchar(50) NOT NULL,
        [Placas] nvarchar(32) NOT NULL,
        [Marca] nvarchar(100) NULL,
        [Modelo] nvarchar(100) NULL,
        [Activa] bit NOT NULL,
        CONSTRAINT [PK_Unidad] PRIMARY KEY ([UnidadId]),
        CONSTRAINT [UQ_Unidad_Company_Unidad] UNIQUE ([CompanyId], [UnidadId]),
        CONSTRAINT [FK_Unidad_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id])
    );

    CREATE TABLE [RUTTO].[Ubicacion] (
        [UbicacionId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [Nombre] nvarchar(200) NOT NULL,
        [Tipo] nvarchar(50) NOT NULL,
        [Latitud] decimal(9,6) NOT NULL,
        [Longitud] decimal(9,6) NOT NULL,
        CONSTRAINT [PK_Ubicacion] PRIMARY KEY ([UbicacionId]),
        CONSTRAINT [UQ_Ubicacion_Company_Ubicacion] UNIQUE ([CompanyId], [UbicacionId]),
        CONSTRAINT [FK_Ubicacion_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id])
    );

    CREATE TABLE [RUTTO].[Ruta] (
        [RutaId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [CodigoRuta] nvarchar(50) NOT NULL,
        [OrigenUbicacionId] bigint NOT NULL,
        [DestinoUbicacionId] bigint NOT NULL,
        [DistanciaEstimadaKm] decimal(12,3) NULL,
        [DuracionEstimadaMinutos] int NULL,
        [Activa] bit NOT NULL,
        CONSTRAINT [PK_Ruta] PRIMARY KEY ([RutaId]),
        CONSTRAINT [UQ_Ruta_Company_Ruta] UNIQUE ([CompanyId], [RutaId]),
        CONSTRAINT [FK_Ruta_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id]),
        CONSTRAINT [FK_Ruta_Origen] FOREIGN KEY ([CompanyId], [OrigenUbicacionId])
            REFERENCES [RUTTO].[Ubicacion] ([CompanyId], [UbicacionId]),
        CONSTRAINT [FK_Ruta_Destino] FOREIGN KEY ([CompanyId], [DestinoUbicacionId])
            REFERENCES [RUTTO].[Ubicacion] ([CompanyId], [UbicacionId])
    );

    CREATE TABLE [RUTTO].[Jornada] (
        [JornadaId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [OperadorId] bigint NOT NULL,
        [UnidadId] bigint NOT NULL,
        [InicioEn] datetime2(3) NOT NULL,
        [FinEn] datetime2(3) NULL,
        [Estado] nvarchar(50) NOT NULL,
        CONSTRAINT [PK_Jornada] PRIMARY KEY ([JornadaId]),
        CONSTRAINT [UQ_Jornada_Company_Jornada] UNIQUE ([CompanyId], [JornadaId]),
        CONSTRAINT [FK_Jornada_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id]),
        CONSTRAINT [FK_Jornada_Operador] FOREIGN KEY ([CompanyId], [OperadorId])
            REFERENCES [RUTTO].[Operador] ([CompanyId], [OperadorId]),
        CONSTRAINT [FK_Jornada_Unidad] FOREIGN KEY ([CompanyId], [UnidadId])
            REFERENCES [RUTTO].[Unidad] ([CompanyId], [UnidadId])
    );

    CREATE TABLE [RUTTO].[Viaje] (
        [ViajeId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [JornadaId] bigint NOT NULL,
        [RutaId] bigint NOT NULL,
        [Estado] nvarchar(50) NOT NULL,
        [InicioProgramadoEn] datetime2(3) NOT NULL,
        [FinProgramadoEn] datetime2(3) NOT NULL,
        [InicioRealEn] datetime2(3) NULL,
        [FinRealEn] datetime2(3) NULL,
        CONSTRAINT [PK_Viaje] PRIMARY KEY ([ViajeId]),
        CONSTRAINT [UQ_Viaje_Company_Jornada_Viaje] UNIQUE ([CompanyId], [JornadaId], [ViajeId]),
        CONSTRAINT [FK_Viaje_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id]),
        CONSTRAINT [FK_Viaje_Jornada] FOREIGN KEY ([CompanyId], [JornadaId])
            REFERENCES [RUTTO].[Jornada] ([CompanyId], [JornadaId]),
        CONSTRAINT [FK_Viaje_Ruta] FOREIGN KEY ([CompanyId], [RutaId])
            REFERENCES [RUTTO].[Ruta] ([CompanyId], [RutaId])
    );

    CREATE TABLE [RUTTO].[EventoJornada] (
        [EventoId] bigint IDENTITY NOT NULL,
        [CompanyId] uniqueidentifier NOT NULL,
        [JornadaId] bigint NOT NULL,
        [ViajeId] bigint NULL,
        [TipoEvento] nvarchar(50) NOT NULL,
        [OcurridoEn] datetime2(3) NOT NULL,
        [RecibidoEn] datetime2(3) NOT NULL,
        [Observacion] nvarchar(1000) NULL,
        [Latitud] decimal(9,6) NULL,
        [Longitud] decimal(9,6) NULL,
        CONSTRAINT [PK_EventoJornada] PRIMARY KEY ([EventoId]),
        CONSTRAINT [FK_EventoJornada_Company] FOREIGN KEY ([CompanyId]) REFERENCES [security].[GeneralCompanies] ([Id]),
        CONSTRAINT [FK_EventoJornada_Jornada] FOREIGN KEY ([CompanyId], [JornadaId])
            REFERENCES [RUTTO].[Jornada] ([CompanyId], [JornadaId]),
        CONSTRAINT [FK_EventoJornada_Viaje] FOREIGN KEY ([CompanyId], [JornadaId], [ViajeId])
            REFERENCES [RUTTO].[Viaje] ([CompanyId], [JornadaId], [ViajeId])
    );

    DECLARE @TableName sysname;
    DECLARE RuttoTables CURSOR LOCAL FAST_FORWARD FOR
        SELECT TableName FROM (VALUES
            (N'Operador'), (N'Unidad'), (N'Ubicacion'), (N'Ruta'),
            (N'Jornada'), (N'Viaje'), (N'EventoJornada')
        ) AS TableNames(TableName);

    OPEN RuttoTables;
    FETCH NEXT FROM RuttoTables INTO @TableName;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC sys.sp_addextendedproperty
            @name = N'RUTTO.MigrationOwner', @value = N'001_rutto_schema',
            @level0type = N'SCHEMA', @level0name = N'RUTTO',
            @level1type = N'TABLE', @level1name = @TableName;
        FETCH NEXT FROM RuttoTables INTO @TableName;
    END;
    CLOSE RuttoTables;
    DEALLOCATE RuttoTables;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
