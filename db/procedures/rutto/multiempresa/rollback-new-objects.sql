-- Ejecutar solo tras revertir la API y restaurar rollback-baseline.sql.
-- La tabla se conserva si contiene relaciones; su eliminación requiere revisar el inventario.
IF DB_NAME()<>N'MarVirtualDb_Dev' THROW 52100,N'Unexpected database',1;
IF OBJECT_ID(N'security.UserCompanyApplications',N'U') IS NOT NULL
   AND EXISTS(SELECT 1 FROM security.UserCompanyApplications)
    THROW 52103,N'Relation contains assignments; preserve and review',1;
DROP PROCEDURE IF EXISTS RUTTO.Catalog_Operador_UsuariosDisponibles;
DROP PROCEDURE IF EXISTS RUTTO.Access_GoogleCompany_Resolve;
DROP PROCEDURE IF EXISTS RUTTO.Access_Companies_List;
DROP PROCEDURE IF EXISTS RUTTO.Access_Company_Require;
DROP PROCEDURE IF EXISTS RUTTO.Catalog_RequireOperatorLink;
DROP PROCEDURE IF EXISTS RUTTO.Access_WebOperator_Permission;
DROP FUNCTION IF EXISTS RUTTO.OperatorScreen_Access;
