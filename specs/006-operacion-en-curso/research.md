# Research — SPEC 06 Operación en curso

## Existing assets and contracts verified

- `RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts` exposes list operations for `operadores`, `unidades`, `ubicaciones` and `rutas`, including search and state filters. The new scheduling cards can reuse the existing active operator, unit and route queries; do not create duplicate catalog endpoints.
- `RuttoWeb/src/environments/environment.base.ts` configures the RUTTO API bases as `/api/Auth` and `/api/rutto/catalogos`. `RuttoWeb/proxy.conf.json` targets `http://127.0.0.1:15010`.
- `RuttoWeb/package.json` already declares Angular CDK, Bootstrap and Angular 22.1; no drag/drop dependency needs to be added.
- The sidebar markup is currently inline and repeated in Principal and both catalog page templates, not provided by one shared navigation component. Add the same section consistently to existing and new page templates; a shell-wide refactor is not necessary for this scope.
- The reference URL `http://127.0.0.1:4301/appointment/appointment-kanban` returned HTTP 200 during this definition. It is the interaction reference only; Angular template styles remain the authority.
- SPEC03 historically used `mantarraya-dev` on 15008. SPEC04 deployed `mantarraya-dev-2` on 15010 with `mantarraya-rutto-dev:spec04-20261212`, leaving 15008 unchanged. A current Docker check confirmed that container/image/port is active. GET `/swagger/index.html` and `/swagger/RAG-RUTTO/swagger.json` returned HTTP 200. A previous HTTP 404 was from HEAD and was not evidence of route unavailability.
- The current `RAG-RUTTO` Swagger document contains 16 operations: GET/POST for four catalog resources and PUT/DELETE by ID for the same four resources. It contains no journey, trip, or event endpoints.
- The historically documented API checkout `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api` contains `RuttoCatalogController` and `RuttoCatalogRepository`, which serve those catalog contracts through stored procedures. No Jornada/Viaje/Evento operation handlers were found in the inspected controller/data/models paths. Its shared checkout has unrelated pending changes and remains untouched; SPEC06 API work is isolated in `/Users/snivper/.codex/worktrees/spec06-operacion-en-curso/API_dev` on branch `codex/spec06-operacion-en-curso`.
- The RuttoSystem repository contains versioned procedures only for catalogs under `db/procedures/rutto/catalogos/`; no `Jornada`, `Viaje` or `EventoJornada` procedures exist in the current tree.
- Existing catalog authorization is reusable: API controllers use policy `RuttoCatalogAdministrator`; `CatalogScope.FromClaims` requires RUTTO application, Administrador role and Company/User/Application claim IDs; existing stored procedures invoke `[RUTTO].[Catalog_RequireAdministrator]`. New operation controllers and procedures reuse both gates; no authorization exception is proposed.

## Existing database model

Migration `db/migrations/001_rutto_schema.up.sql` already defines all required entities and links:

- `Operador` and `Unidad` belong to one company.
- `Ruta` links to origin/destination `Ubicacion` within the same company and has optional estimated distance/duration.
- `Jornada` contains `OperadorId`, `UnidadId`, required `InicioEn`, nullable `FinEn` and `Estado`.
- `Viaje` requires a `JornadaId` and `RutaId`, stores scheduled start/end and optional actual start/end.
- `EventoJornada` requires a `JornadaId`, optionally links a `ViajeId`, and stores type, occurrence/receipt timestamps, nullable observation and nullable coordinates.
- Composite company foreign keys protect the relationships between Jornada/Viaje/Event. No schema migration or new table is required to represent the requested lifecycle.

## Decisions

1. **Catalog resources**: Reuse the active/search catalog GET operations already present; selection data is not a second domain contract.
2. **Confirm behavior**: One successful confirmation creates a new open Jornada and one linked scheduled Viaje atomically. The PO specified `Jornada.InicioEn = Viaje.InicioProgramadoEn`; actual event timestamps remain in `EventoJornada.OcurridoEn`.
3. **Read-only event screen**: The screen only lists existing Jornada and EventoJornada data. Operator event capture is out of this SPEC; it must use a separate/existing operator-side flow. No such write contract was found in the current API, so live event ingestion remains an external prerequisite/future feature.
4. **Minimal missing API surface**: After source and Swagger inventory, add one create/confirm operation plus read APIs for trip list, journey list and selected journey events. No new resource endpoints for operators, routes or units.
5. **Database logic**: Stored procedures own company-scoped reads, availability checks, overlap conflicts, retry/idempotency behavior and atomic Jornada+Viaje writes. API owns HTTP authentication/authorization and response mapping.
6. **Availability**: Use scheduled interval overlap to prevent an operator or unit from being assigned to two trips at the same time; re-check at confirmation. Serialize overlapping resource reservations inside the procedure. Identical retry for a matching already-created trip returns its existing result; any different overlapping assignment is a conflict.
7. **Status/event scope**: The PO confirmed this SPEC does not capture later state transitions or events. Confirmation sets only initial Jornada `Abierta` and Viaje `Programado`; read views show persisted values without state filters. Preflight verifies these initial values satisfy the target DB constraints; it does not require defining future statuses/event types.
8. **Route estimates**: The existing route catalog model/API has nullable `DistanciaEstimadaKm` and `DuracionEstimadaMinutos`. The PO chose calculation at route save/edit; use Google Routes `ComputeRoutes` with DB-resolved coordinates when creating or changing origin/destination, then persist results in these existing columns. Use `DRIVE`, `TRAFFIC_UNAWARE`, and only `distanceMeters`/`duration`; on failure, do not persist the route write. Route form omits manual estimate fields and the table displays calculated values. Route selection in trip scheduling reuses saved values; it does not call Google. Google documentation identifies Routes API as a server-side web service; do not expose its key in Angular. The project's Routes API enablement/restrictions/quotas need future DEV preflight.
   The inspected existing `Catalog_Ubicacion_List` returns coordinates and is company-scoped; `Catalog_Ruta_List` returns origin/destination IDs and saved estimates; `Catalog_Ruta_Save` persists estimates and currently validates them as positive. Reuse these procedures; therefore no extra coordinate-read procedure, endpoint or table is proposed for route estimation. Convert `distanceMeters / 1000` to km at 3 decimals and Google duration seconds to integer minutes rounded up.
   Google documentation: [Compute Routes](https://developers.google.com/maps/documentation/routes/compute_route_directions) accepts coordinates and returns route distance/duration; the [Routes API quick reference](https://developers.google.com/maps/documentation/routes/quick-reference) classifies it as a server-side web service and documents `ComputeRoutes`/`ComputeRouteMatrix`.
**Aclaración PO (2026-12-16):** Sí se aprovechan servicios de Google en ambos flujos, con fines distintos: SPEC05 usa Maps JavaScript/Places para buscar y fijar coordenadas al capturar una Ubicación en el navegador; SPEC06 usa Routes `ComputeRoutes` en el servidor para calcular el recorrido por carretera con las coordenadas guardadas. No se reutiliza la credencial web Maps/Places para Routes. El código Routes está preparado en el worktree aislado, pero su uso real queda condicionado a verificar proyecto, habilitación, credencial restringida, cuota y alertas en DEV; no se ha emitido ninguna llamada real.

9. **Shared API workspace**: API checkout status showed unrelated uncommitted work on another feature branch. Do not edit the shared checkout until its owner/Coordinator confirms a safe integration window; perform the isolated Angular/documentation work in its own repository meanwhile.
9. **Scheduled time semantics**: `Jornada`/`Viaje` columns use `datetime2` without offset, and no RUTTO/company timezone field was found in the inspected source. For this DEV feature, retain company-local wall time using `America/Mexico_City`; do not convert to UTC or claim support for multiple zones within one company. Revisit before expanding beyond this operating region.

## Alternatives considered

- Add another catalog API for operator/unit/route selection: rejected because current catalog GET endpoints already expose those lists and filters.
- Create a new table for trip scheduling or journey events: rejected because existing `Jornada`, `Viaje` and `EventoJornada` fields and company-scoped foreign keys model the confirmed workflow.
- Add event-writing controls to Jornadas y Eventos: rejected because the PO explicitly designated this screen as consultation-only and excluded operator capture from this SPEC.
- Put state validation and multi-row writes in the API: rejected by Constitution v1.1.0, which assigns data-dependent business rules, isolation and atomicity to versioned DB procedures where practical.
