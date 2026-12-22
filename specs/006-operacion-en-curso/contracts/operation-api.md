# Contrato propuesto — Operación RUTTO (SPEC 06)

## Alcance de reutilización confirmado

El Swagger actual `RAG-RUTTO` ya expone GET/POST de `operadores`, `unidades`, `ubicaciones` y `rutas`, además de PUT/DELETE por ID para esos recursos. La Programación de Viajes reutiliza GET existentes de operadores, unidades y rutas con filtros de búsqueda y estado activo. No agregar duplicados.

El inventario Swagger/source no encontró rutas RUTTO para Jornada, Viaje o EventoJornada. Las rutas siguientes son la superficie mínima que faltó en el contrato existente; deben integrarse con el controlador/API actual y publicarse en `RAG-RUTTO`, sin crear un segundo host ni otro grupo de Swagger.

El cálculo de estimados de Ruta se integra en los POST/PUT existentes de catálogo (`/api/rutto/catalogos/rutas` y `/api/rutto/catalogos/rutas/{id}`); no se agrega endpoint RUTTO para Google. En alta o cambio de origen/destino, el API resuelve coordenadas desde las ubicaciones de la compañía autenticada mediante los procedimientos de lista existentes, consulta Google Routes API desde el servidor y persiste `distanceMeters / 1000` redondeado a 3 decimales y `duration` redondeado al minuto entero superior en los campos existentes. En cambios de otros campos conserva estimados y no llama a Google. El cliente RuttoWeb no envía estimados; para compatibilidad, las propiedades heredadas aún pueden ser aceptadas en el DTO pero el API las ignora y usa exclusivamente el cálculo de servidor. El formulario omite esos campos y la tabla muestra valores calculados.

Solicitud a Google: `ComputeRoutes`, modo `DRIVE`, preferencia base sin tráfico (`TRAFFIC_UNAWARE`) y field mask `routes.distanceMeters,routes.duration`. La clave dedicada Routes queda solo en SECRET/configuración de servidor; nunca en Angular, body de API, logs ni evidencia. No reutilizar la clave de navegador Maps/Places. Si Google falla en alta o cambio de origen/destino, no se invoca la escritura del catálogo y se devuelve `503` recuperable y no sensible; no hay persistencia parcial. El API debe omitir `distanciaEstimadaKm` y `duracionEstimadaMinutos` del payload recibido del browser y derivarlos exclusivamente de Google; actualizar campos no relacionados no requiere Routes.

El API valida IDs distintos y coordenadas disponibles antes de llamar a Google. Los errores de Routes se mapean a respuesta genérica; no se expone la URL de clave, texto crudo del proveedor ni datos internos. El DTO heredado puede conservar `distanciaEstimadaKm` y `duracionEstimadaMinutos` como propiedades opcionales para no romper clientes, pero los valores no son autoridad y se reemplazan en alta/cambio de origen-destino.

Base: `/api/rutto/operacion`.

## Confirmar viaje programado

`POST /api/rutto/operacion/viajes`

Request:

```json
{
  "operadorId": "42",
  "unidadId": "108",
  "rutaId": "1",
  "inicioProgramadoEn": "2026-12-16T15:00:00",
  "finProgramadoEn": "2026-12-16T16:15:00"
}
```

El formato temporal representa hora de pared local de la compañía y conserva `datetime2` del modelo; para DEV en esta SPEC se usa `America/Mexico_City` sin conversión a UTC. El API no recibe `companyId` como dato autorizado.

On first successful request, returns `201 Created` with:

```json
{
  "jornada": {
    "id": "891",
    "operadorId": "42",
    "unidadId": "108",
    "inicioEn": "2026-12-16T15:00:00",
    "finEn": null,
    "estado": "Abierta"
  },
  "viaje": {
    "id": "2026104",
    "jornadaId": "891",
    "rutaId": "1",
    "inicioProgramadoEn": "2026-12-16T15:00:00",
    "finProgramadoEn": "2026-12-16T16:15:00",
    "inicioRealEn": null,
    "finRealEn": null,
    "estado": "Programado"
  }
}
```

The exact identifiers/display code format must follow existing RUTTO response conventions; if none exists, UI labels derive `JOR-{JornadaId}` and `VIA-{year of InicioProgramadoEn}-{ViajeId}` without adding columns. A retry matching an already-created trip returns the same resource result (`200 OK`) instead of adding rows. A different assignment that overlaps the operator or unit schedule returns `409 Conflict` with the existing API error envelope. Invalid interval/shape returns `400`; unauthenticated and unauthorized callers use the existing `401`/`403` behavior; missing/inactive/cross-company resources return the existing non-disclosing `404`/domain validation mapping. The DB procedure owns resource validation, overlap checks, idempotency matching, company isolation and the atomic Jornada+Viaje transaction.

## Viajes

`GET /api/rutto/operacion/viajes?search=`

Returns company-scoped trip summaries ordered by scheduled start time, including trip ID/code, route/code/origin/destination, operator/code/name, unit/code/plates/name, scheduled interval, available route distance/duration, real timestamps and persisted state. The endpoint has no state or date-range filters; pagination/scale limits are resolved during implementation preflight if dataset size requires them. Missing real values remain NULL.

## Jornadas

`GET /api/rutto/operacion/jornadas?search=`

Returns company-scoped journey summaries ordered by `inicioEn`, with ID/code, persisted state, operator/code/name, unit/code/label, `inicioEn`, nullable `finEn`, and current trip summary if present. The endpoint has no state or date-range filters. This is read-only; this SPEC assigns only initial state `Abierta` and does not capture later state transitions.

## Eventos de una jornada

`GET /api/rutto/operacion/jornadas/{jornadaId}/eventos`

Returns only events matching the requested journey and authenticated company, ordered by `ocurridoEn` ascending. Fields: event ID, `ocurridoEn`, `recibidoEn` when needed, `tipoEvento`, nullable trip ID/code, nullable latitude/longitude and nullable observation. Nulls remain null and the UI renders a clear empty/unavailable state.

## No write API for events in SPEC06

This feature creates an open Jornada so a future operator-side process can record real events, but SPEC06 does not capture or change operational states/events. The Jornadas y Eventos screen only reads any existing records. No POST/PUT/DELETE for `EventoJornada` is part of this contract. The responsible operator interface/API is a future/external integration and is not claimed as delivered by SPEC06.

## Estimación del fin programado

The existing route catalog contract already carries `distanciaEstimadaKm` and nullable `duracionEstimadaMinutos`. Reuse these saved route estimates (including Google-derived values when present). When duration exists, calculate the scheduled end as departure plus duration; when duration is NULL, require the user to enter the scheduled end manually. Do not infer travel time from distance using an unstated average speed or issue new Google calls from this feature.

## Server and database boundary

All operations require the existing RUTTO ADMINISTRADOR policy (`RuttoCatalogAdministrator`) and application scope. API derives CompanyId/UserId/ApplicationId from the authenticated context. Repository methods call versioned operation stored procedures only; no SQL CRUD inline. Reuse the existing procedure-level administrator gate where its semantics match. Every procedure repeats company scoping. Register new controller routes in the existing `RAG-RUTTO` Swagger group.
