-- Ejecutar en la base DEV indicada en SECRET con un usuario de solo lectura.
SET NOCOUNT ON;

SELECT DB_NAME() AS DatabaseName,
       SERVERPROPERTY('ProductVersion') AS ProductVersion,
       SERVERPROPERTY('EngineEdition') AS EngineEdition,
       HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'VIEW DEFINITION') AS CanViewDefinition;

-- Incluye las posibles tablas de pertenencia del esquema security.
SELECT s.name AS SchemaName, t.name AS TableName, c.column_id AS ColumnPosition,
       c.name AS ColumnName, SCHEMA_NAME(ty.schema_id) AS TypeSchema,
       ty.name AS TypeName, TYPE_NAME(c.system_type_id) AS SystemType,
       c.max_length, c.precision, c.scale, c.collation_name, c.is_nullable
FROM sys.schemas AS s
JOIN sys.tables AS t ON t.schema_id = s.schema_id
JOIN sys.columns AS c ON c.object_id = t.object_id
JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
WHERE s.name = N'security'
ORDER BY t.name, c.column_id;

SELECT t.name AS TableName, i.name AS KeyName, i.is_primary_key,
       i.has_filter, i.is_disabled, ic.key_ordinal, c.name AS ColumnName
FROM sys.schemas AS s
JOIN sys.tables AS t ON t.schema_id = s.schema_id
JOIN sys.indexes AS i ON i.object_id = t.object_id
JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns AS c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE s.name = N'security' AND i.is_unique = 1 AND ic.key_ordinal > 0
ORDER BY t.name, i.name, ic.key_ordinal;

SELECT fk.name AS ForeignKeyName, fk.is_disabled, fk.is_not_trusted,
       ps.name AS SourceSchema, pt.name AS SourceTable, pc.name AS SourceColumn,
       rs.name AS TargetSchema, rt.name AS TargetTable, rc.name AS TargetColumn,
       fkc.constraint_column_id AS ColumnPosition
FROM sys.foreign_keys AS fk
JOIN sys.foreign_key_columns AS fkc ON fkc.constraint_object_id = fk.object_id
JOIN sys.tables AS pt ON pt.object_id = fkc.parent_object_id
JOIN sys.schemas AS ps ON ps.schema_id = pt.schema_id
JOIN sys.columns AS pc ON pc.object_id = pt.object_id AND pc.column_id = fkc.parent_column_id
JOIN sys.tables AS rt ON rt.object_id = fkc.referenced_object_id
JOIN sys.schemas AS rs ON rs.schema_id = rt.schema_id
JOIN sys.columns AS rc ON rc.object_id = rt.object_id AND rc.column_id = fkc.referenced_column_id
WHERE ps.name = N'security' OR rs.name = N'security'
ORDER BY ps.name, pt.name, fk.name, fkc.constraint_column_id;

SELECT s.name AS SchemaName, o.name AS ObjectName, o.type_desc AS ObjectType
FROM sys.schemas AS s
LEFT JOIN sys.objects AS o ON o.schema_id = s.schema_id
WHERE s.name = N'RUTTO'
ORDER BY o.name;
