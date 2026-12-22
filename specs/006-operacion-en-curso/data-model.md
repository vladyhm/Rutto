# Modelo de datos — SPEC 06 Operación en curso

## Fuente vigente revisada

El modelo lógico de referencia es `db/migrations/001_rutto_schema.up.sql`. La base actual tiene las entidades necesarias; SPEC06 no propone crear tablas ni cambiar columnas. En la futura implementación, preflight debe volver a verificar el DB DEV efectivo y los procedimientos existentes antes de DDL o writes.

## Entidades existentes utilizadas

| Entidad | Campos usados por SPEC06 | Relación / regla |
|---|---|---|
| Operador | `OperadorId`, `CodigoOperador`, `NombreCompleto`, `Activo` | Pertenece a CompanyId. La selección usa el catálogo existente con estado activo. |
| Unidad | `UnidadId`, `CodigoUnidad`, `Placas`, `Marca`, `Modelo`, `Activa` | Pertenece a CompanyId. La selección usa el catálogo existente con estado activo. |
| Ruta | `RutaId`, `CodigoRuta`, origen/destino, `DistanciaEstimadaKm`, `DuracionEstimadaMinutos`, `Activa` | Pertenece a CompanyId; referencias a Ubicacion incluyen CompanyId. Alta/cambio de origen-destino calcula por Google Routes desde coordenadas de DB y guarda estimados en campos existentes; formulario sin campos manuales, tabla muestra resultados; selección de rutas activas. |
| Jornada | `JornadaId`, `CompanyId`, `OperadorId`, `UnidadId`, `InicioEn`, `FinEn`, `Estado` | Al confirmar cada viaje se crea una Jornada nueva con operador/unidad seleccionados, `InicioEn` igual a la salida programada, `FinEn=NULL`, `Estado=Abierta`. |
| Viaje | `ViajeId`, `CompanyId`, `JornadaId`, `RutaId`, `Estado`, `InicioProgramadoEn`, `FinProgramadoEn`, `InicioRealEn`, `FinRealEn` | Se crea junto con su Jornada en la misma transacción. `Estado=Programado`; tiempos reales quedan NULL al crear. |
| EventoJornada | `EventoId`, `CompanyId`, `JornadaId`, `ViajeId`, `TipoEvento`, `OcurridoEn`, `RecibidoEn`, `Observacion`, `Latitud`, `Longitud` | Lectura por jornada y compañía. Orden cronológico por `OcurridoEn`; viaje, coordenadas y observación pueden faltar. Escritura de eventos queda fuera de SPEC06. |

Los identificadores mostrados son de presentación, no nuevos campos persistidos: `JOR-{JornadaId}` para jornadas y `VIA-{año de InicioProgramadoEn}-{ViajeId}` para viajes, salvo que el contrato existente ya defina otro formato. El nombre corto de Unidad se forma con Marca/Modelo cuando existen; el código y placas continúan visibles como referencia.

## Creación y consistencia

1. El API obtiene `CompanyId`, `UserId` y `ApplicationId` desde el contexto autenticado; no acepta `CompanyId` de Angular.
2. La confirmación valida en DB que operador, unidad y ruta existan, estén activos y pertenezcan a la compañía autorizada.
3. El sistema usa `Ruta.DuracionEstimadaMinutos` para proponer `FinProgramadoEn = InicioProgramadoEn + duración`; si la duración es NULL, el usuario debe capturar el fin. `DistanciaEstimadaKm` se muestra como referencia y no se usa sola para inferir duración. El SP verifica intervalo positivo y que operador/unidad no tengan otro viaje traslapado. La disponibilidad se deriva de la agenda, no de una bandera adicional en Operador/Unidad.
4. En una sola transacción crea Jornada abierta y Viaje programado; no se acepta una Jornada huérfana ni un viaje parcialmente creado.
5. Una repetición idéntica de la misma confirmación devuelve el resultado ya creado; una asignación distinta que traslape el operador o la unidad se rechaza como conflicto. El SP serializa las validaciones para evitar carreras.
6. La Jornada se crea con estado inicial `Abierta` y el Viaje con `Programado`. La Jornada permanece abierta para un futuro registro de eventos reales. En esta SPEC no se capturan transiciones posteriores de estado ni existe comando web para modificar Jornada o escribir EventoJornada.
7. No usar `Jornada.Estado` abierto como exclusión de disponibilidad de toda la jornada: la disponibilidad de agenda se evalúa por traslape temporal de viajes.
8. Las horas programadas se interpretan como hora local de operación de la compañía; para DEV esta SPEC fija `America/Mexico_City` y almacena valores de pared en `datetime2`, sin conversión UTC ni soporte de múltiples zonas por compañía.

## Reglas de lectura y presentación

- Las listas de operador, ruta y unidad reutilizan los endpoints de catálogo existentes con filtro activo y búsqueda existente. Ruta calcula y persiste distancia/duración vía backend Google Routes al crearse o cambiar origen/destino; las estimaciones existentes se reutilizan al programar viajes y no se hacen llamadas Google por viaje. La pantalla de edición no permite captura manual de distancia/duración; si Google falla, la ruta no se guarda y se informa el error.
- Las listas de Viajes y Jornadas se ordenan cronológicamente, sin filtros `desde`/`hasta` ni filtros de estado en esta entrega; la paginación o límites se determinan en preflight si hacen falta.
- El resumen de Viaje combina Journey, Trip, Route, Operator y Unit dentro de una compañía.
- La consulta de jornadas muestra estado, identificador, operador/unidad, inicio y fin disponible.
- La consulta de eventos filtra por el ID de la jornada seleccionada y compañía autenticada; ordena por `OcurridoEn`, no `RecibidoEn`.
- Nulos en `FinEn`, tiempos reales, `ViajeId`, coordenadas y observación se muestran como pendientes/no disponibles; la UI no inventa datos.
- Los estados iniciales que persiste esta operación son `Abierta` y `Programado`. Las vistas muestran valores persistidos sin filtro de estado; preflight valida compatibilidad con constraints existentes antes de implementar.

## Esquema y procedimientos

- **Tablas nuevas**: ninguna propuesta.
- **Columnas nuevas**: ninguna propuesta.
- **Migración**: no se anticipa ninguna. Si preflight descubre una limitación de integridad o concurrencia que requiera DDL, detener el subflujo y presentar el cambio al PO antes de generarlo.
- **Procedimientos actuales**: los versionados disponibles en el repo son de catálogos; no se encontraron procedimientos Journey/Trip/Event.
- **Procedimientos propuestos tras la inspección**: un procedimiento de confirmación atómica, lecturas de viajes, lecturas de jornadas y lecturas de eventos, bajo `db/procedures/rutto/operacion/`. Para estimar Ruta se reutilizan `Catalog_Ubicacion_List`, `Catalog_Ruta_List` y `Catalog_Ruta_Save`, sin procedimiento nuevo. Antes de agregar cualquiera de los procedimientos operativos, revisar de nuevo si ya hay equivalentes desplegados.
- Toda lectura/escritura de negocio del API usa `CommandType.StoredProcedure`; reglas de datos no pasan a SQL CRUD inline ni al cliente Angular.
