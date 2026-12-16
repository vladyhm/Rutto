# Investigación · SPEC 01

- **Destino.** SECRET es la fuente indicada por el PO. La inspección será de solo lectura y registrará motor, versión, identidad de la base, permisos efectivos y visibilidad del catálogo. Una consulta vacía con permisos limitados no acredita ausencia de objetos.
- **Claves.** Revisar catálogos de esquemas, tablas, columnas, tipos, índices, claves únicas y FK. Registrar tipos alias, longitud, precisión, escala y collation cuando apliquen. Verificar que CompanyId y los identificadores de seguridad compartidos puedan referenciarse.
- **Identidad.** El preflight DEV verificó las PK `security.GeneralCompanies.Id` y `security.Users.Id`, ambas `uniqueidentifier NOT NULL`. El PO confirmó que la pertenencia queda fuera del SPEC. La cuenta del operador se referencia por ID y la unicidad se aplica por compañía.
- **Cardinalidad aprobada.** Una cuenta por operador y como máximo un operador por cuenta dentro de cada compañía. En SQL Server, un índice único filtrado permite aplicar la segunda regla y admitir operadores todavía sin cuenta.
- **Reversión.** Usar transacciones de DDL y ensayar en DEV con fixtures sintéticos. Registrar inventario anterior y posterior y validar que una segunda aplicación no sobrescriba objetos.
