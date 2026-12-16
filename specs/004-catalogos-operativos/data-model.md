# Modelo de datos — SPEC 04

## Fuente actual

El modelo base es [001_rutto_schema.up.sql](../../db/migrations/001_rutto_schema.up.sql). Antes de aplicar cambios, el preflight L3 debe verificar que la base DEV efectiva y su estructura coincidan con las expectativas. No recrear las tablas.

## Entidades y campos expuestos

| Entidad | Campos expuestos / validación | Compañía y baja |
|---|---|---|
| Operador | `OperadorId` solo lectura; `CodigoOperador` requerido, hasta 50 caracteres, único por compañía; `NombreCompleto` requerido, hasta 200; `Telefono` opcional, hasta 32; `Activo` booleano. `UserId` no se edita desde este catálogo. | `CompanyId` derivado del token; baja lógica por `Activo=false`. Código editable si permanece único incluso frente a filas inactivas. |
| Unidad | `UnidadId` solo lectura; `CodigoUnidad` requerido, hasta 50 caracteres, único por compañía; `Placas` requeridas, hasta 32; `Marca` opcional, hasta 100; `Modelo` opcional, hasta 100; `Activa` booleano. | `CompanyId` derivado del token; baja lógica por `Activa=false`. Código editable si permanece único incluso frente a filas inactivas. |
| Ubicación | `UbicacionId` solo lectura; clave visible calculada `UBI-{UbicacionId:D2}`; `Nombre` requerido, hasta 200; `Tipo` requerido, hasta 50; `Latitud` decimal(9,6), rango −90..90; `Longitud` decimal(9,6), rango −180..180; `Activa` booleano. | `CompanyId` derivado del token; baja lógica por nueva bandera `Activa`, añadida por migración aditiva con default 1. No se agrega una columna de clave de negocio. |
| Ruta | `RutaId` solo lectura; `CodigoRuta` requerido, hasta 50 caracteres, único por compañía; `OrigenUbicacionId` y `DestinoUbicacionId` requeridos, distintos y activos; `DistanciaEstimadaKm` opcional y mayor que 0; `DuracionEstimadaMinutos` opcional y mayor que 0; `Activa` booleano. | `CompanyId` derivado del token; ambas ubicaciones deben pertenecer a la misma compañía; baja lógica por `Activa=false`. Código editable si permanece único incluso frente a filas inactivas. |

Los formularios muestran “Clave Ubicación” como dato de solo lectura luego de crearla; el identificador visible se deriva del ID generado y no se acepta del cliente. Los códigos de operador, unidad y ruta se pueden editar sin cambiar el ID primario, sujetos a unicidad en toda la compañía.

## Relación multicompañía

- Cada registro pertenece a exactamente una `security.GeneralCompanies.Id` mediante `CompanyId`.
- El cliente no envía compañía como autoridad. El API la obtiene del claim validado del token RUTTO.
- Toda consulta, alta, actualización o baja incluye el filtro de compañía del token en la operación SQL.
- Las relaciones Ruta → Ubicación origen/destino deben comprobar compañía e identificador en una misma operación atómica; las claves foráneas compuestas ya ofrecen una segunda barrera.
- No se borran físicamente entidades; las FK históricas permanecen válidas al marcar una entidad inactiva.

## Cambios persistentes requeridos

1. No crear tablas nuevas.
2. Migración aditiva siguiente: agregar `RUTTO.Ubicacion.Activa bit NOT NULL` con default `1` para filas ya existentes.
3. Preflight de duplicados y, si no hay conflictos, índices únicos por compañía para `Operador(CodigoOperador)`, `Unidad(CodigoUnidad)` y `Ruta(CodigoRuta)`. Si el preflight encuentra duplicados, detener esa parte y reportar filas anonimizadas; no corregir/eliminar registros sin decisión PO.
4. No modificar ni reescribir la migración histórica 001.

## Lógica de negocio y acceso a datos

- Angular consume únicamente los endpoints de la API; no conoce ni abre conexiones a SQL Server.
- El repositorio API invoca procedimientos almacenados versionados en `db/procedures/rutto/catalogos/` mediante `CommandType.StoredProcedure`. No se permite SQL CRUD inline en la API.
- Los SP aplican filtros de compañía y reglas de dominio junto con las restricciones declarativas de la DB: códigos únicos incluso entre inactivos, referencias Ruta→Ubicación de la misma compañía, coordenadas/rangos, transiciones de estado, rechazo `IN_USE` y escrituras atómicas.
- La API valida sesión, aplicación y rol en la frontera HTTP; deriva `CompanyId` únicamente del contexto autenticado y lo envía como parámetro confiable al SP. El SP vuelve a usar ese parámetro en cada lectura/escritura y no acepta autoridad desde el payload público.
- Las validaciones de UI son para experiencia de usuario y no sustituyen las reglas del SP.
- El code review verifica que todas las llamadas del repositorio usen stored procedures y que no haya comandos CRUD inline.

## Ciclo de vida

`Activo/Activa=true → false` mediante endpoint de baja lógica. La fila permanece consultable en catálogo con su estado, mantiene relaciones históricas y deja de aparecer en listas usadas para nuevas operaciones. La baja de una Ubicación se rechaza con `409 IN_USE` mientras una Ruta activa la referencie. La reactivación se realiza por actualización autorizada de estado y requiere referencias activas válidas para una Ruta. Ninguna operación permite cambiar `CompanyId`.
