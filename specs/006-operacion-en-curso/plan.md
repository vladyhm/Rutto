# Implementation Plan: Operación en curso — Viajes, Jornadas y Eventos

**Branch**: `006-operacion-en-curso` | **Date**: 2026-12-16 | **Spec**: [spec.md](spec.md)

**Input**: User need recorded in `specs/006-operacion-en-curso/spec.md`.

## Summary

Add the authenticated Operación en Curso menu section with Programación de Viajes and a read-only Jornadas y Eventos view. Reuse existing operator, unit and route catalog contracts. Extend existing route save/update behavior to calculate and persist road distance/duration through server-side Google Routes API, then use those route estimates to schedule trips. The API inventory found no RUTTO contracts for journeys, trips or events, so add only those missing operation contracts and procedures to the current RUTTO API/database layers. A confirmed trip creates a new open Jornada and its Viaje atomically, with `Jornada.InicioEn` set to the scheduled departure. No new table or migration is currently required. The existing Angular template controls visual style; the appointment-kanban reference supplies interaction only and Figma supplies sample labels/data.

## Technical Context

**Language/Version**: TypeScript / Angular 22.1; C# / ASP.NET Core 8; T-SQL / SQL Server.

**Primary Dependencies**: Existing RuttoWeb, Bootstrap/template styles, Angular CDK (already declared), existing RUTTO catalog HTTP client and authentication; API uses ASP.NET Core, Dapper and `CommandType.StoredProcedure`; Google Routes API is called server-side for route estimates.

**Storage**: Existing `RUTTO.Operador`, `Unidad`, `Ruta`, `Jornada`, `Viaje`, and `EventoJornada` tables from migration 001. No new table, column or migration is planned. Existing versioned SQL files in this repo currently contain catalog procedures only; operation procedures will be added only after target DB preflight.

**Testing**: RuttoWeb build and Developer smoke; independent Tester L3 verification of atomic persistence, access control, tenant isolation, conflict handling and read-only event view before release. This plan defines validation scenarios, not a unit-test authoring requirement.

**Target Platform**: DEV only, local Angular proxied to the documented API target. No production deployment. Before any future deployment, revalidate the currently active `mantarraya-dev-2` target, DB identity and API candidate; the current API source checkout contains unrelated work and must not be changed without coordination.

**Project Type**: Existing Angular web app + shared ASP.NET Core API + SQL Server.

**Performance Goals**: Keep list loading finite, show recoverable loading/error/empty states, and avoid blocking the page during resource searches. Numeric throughput/latency targets were not specified for this feature.

**Constraints**: Company scope comes from the authenticated server context. Angular cannot access DB directly. All DB-dependent rules and multi-row writes belong in versioned stored procedures as far as practical. Reuse existing catalog list/create/update endpoints; add only missing operation contracts. Journeys and Events is read-only and does not implement operator event capture. Google Routes is called by the backend only for route creation/origin-destination changes, using a server-only secret and existing Ruta estimate columns; the route form does not accept manual estimates, and a failed Google calculation prevents that route write. No new table is proposed. No Figma sample company/person/trip data is persisted. Any schema gap found at preflight must stop implementation and be brought to the PO before a migration is planned.

**Scale/Scope**: Two authenticated operation screens, a focused extension of the existing route editor/save flow, three resource lists reused from current catalogs, one atomic scheduling command, and read-only listings for journeys, trips and events.

## Constitution Check

- Scope and outcomes defined before implementation: **PASS** — SPEC 06 has three user stories, acceptance scenarios and measurable outcomes; PO clarified journey creation and `InicioEn`.
- RUTTO data/business logic remains in DB procedures: **PASS WITH DESIGN REQUIREMENT** — atomic Jornada+Viaje confirmation, availability/conflict checks, tenant isolation and read filtering are procedure-owned; API performs auth/HTTP adaptation only.
- Persistence and tenant isolation: **L3** — mandatory DEV target preflight, synthetic data, rollback plan and independent Tester QA. No table/schema change is proposed at this stage.
- Reuse before adding contracts: **PASS** — Swagger/source expose existing GET/POST/PUT/DELETE for the four catalogs. Angular will reuse the GET catalog list endpoints for active resources. No existing operation API was found for Jornada/Viaje/Evento; only those missing contracts are proposed below.
- Visual authority: **PASS** — existing Angular template styles/components; Figma is data/text reference. `appointment-kanban` provides interaction reference only.
- API checkout integrity: **GATE** — API source lives in the shared checkout documented by earlier SPECs, currently on another feature branch with unrelated local changes. Any later API implementation must inspect current status and coordinate before touching shared files; the present task only records the planned integration.
- State remains **DRAFT** until the PO approves readiness for implementation. No implementation, DB mutation, migration or deployment is authorized by this plan request.

## Architecture and Design

1. **Navigation and presentation**: Add two protected routes and a shared Operación en Curso navigation group to the current RuttoWeb shell. Reuse existing menu/page components and Angular template tokens. Implement selectable cards with the already declared Angular CDK drag/drop capability; clicking a card writes the same selection into the temporary assembly block. Do not copy Figma CSS/assets or add a new UI framework.
2. **Catalog resource lists and route estimates**: Reuse `RuttoCatalogApiService.list()` with resources `operadores`, `rutas`, `unidades`, `estado=activo`, and existing search. Do not add a second catalog controller or new resource endpoint. Extend existing route create/update orchestration: resolve origin/destination coordinates from company-scoped DB rows, call Google Routes `ComputeRoutes` server-side on creation or endpoint change only, and pass the result to the existing versioned route procedure. Use only distance/duration field mask, `DRIVE`, `TRAFFIC_UNAWARE`; on failure, do not persist the route write and return a recoverable error. Route form omits manual distance/duration fields; table displays calculated values in existing columns. Recheck resource availability at trip confirmation.
3. **Trip confirmation**: Add one ADMINISTRADOR-authorized operation command `POST /api/rutto/operacion/viajes` (final URL and DTO contract in `contracts/operation-api.md`). Reuse the existing RUTTO catalog API authorization policy and procedure gate. Its single stored procedure validates the company-scoped active operator/unit/route, validates planned interval, prevents overlapping assignments for either operator or unit, creates a new `Jornada` (`InicioEn = InicioProgramadoEn`, `FinEn = NULL`, `Estado = Abierta`) and a linked `Viaje` (`Estado = Programado`, scheduled interval, real timestamps NULL), then returns the saved trip/journey summary. It runs atomically and trusts no client-supplied CompanyId. DEV scheduling uses `America/Mexico_City` wall-clock values in the existing `datetime2` fields; do not convert them to host UTC.
4. **Read views**: Add read-only queries for (a) trips ordered by scheduled start, (b) journeys ordered by start with persisted state/operator/unit/start/end, and (c) events for a selected journey. No state or date-range filters are exposed in this scope. The resource contracts reuse current table relationships and include only rows in the authenticated company. `EventoJornada` rows are sorted by `OcurridoEn` and show optional trip/coordinates/observation as absent when null.
5. **Stored procedures and API boundary**: Add versioned operation procedures under `db/procedures/rutto/operacion/`; API repository calls them only through Dapper `CommandType.StoredProcedure`. Procedure list and payloads are defined as proposed contracts in this SPEC; at implementation preflight, inventory DB modules again and reuse/homologate an existing equivalent if one has appeared. No inline SQL CRUD/query logic in the API repository. API validates session/role and maps database outcomes to HTTP responses.
6. **Status and event handling**: Confirmation assigns only initial `Abierta` and `Programado` values. This SPEC does not capture later status transitions or events. Read views display persisted status/type values as received; they do not filter by a speculative status vocabulary.
7. **Operator event registration**: Explicitly outside SPEC06. The journey remains open for a future operator-side capture flow; this SPEC only reads `EventoJornada`. Since no operator event-write API was found in source/Swagger, the owner of that future/external capture path must be identified before claiming live event capture is end-to-end available.
8. **Route estimates**: Reuse `Ruta.DistanciaEstimadaKm` and `Ruta.DuracionEstimadaMinutos` from the existing route catalog, including saved Google-derived values when present. Compute scheduled end from departure plus stored duration; if duration is NULL, require manual end time. Do not infer duration from distance alone or make new Google calls.

## Project Structure

### Documentation (this feature)

```text
specs/006-operacion-en-curso/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── contracts/operation-api.md
├── quickstart.md
├── tasks.md
└── checklists/requirements.md
```

### Source Code (planned; not modified by this SDD work)

```text
RuttoWeb/src/app/
├── app.routes.ts
├── core/catalogs/rutto-catalog-api.service.ts   # reuse existing catalog list methods
├── core/operations/rutto-operation-api.service.ts
└── features/operations/
    ├── trip-scheduling/                         # drag/click selection, confirm block and trip list
    └── journeys-events/                         # read-only journey list and event timeline

db/procedures/rutto/operacion/
├── viaje/                                       # list and atomic Jornada+Viaje confirmation
├── jornada/                                     # company-scoped journey list
└── evento-jornada/                              # company- and journey-scoped event list

/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/  # previously documented shared API source; coordinate before editing
├── Controllers/                                 # extend existing RUTTO controller or add minimal operation controller
├── Data/                                        # procedure-only operation repository
└── Models/RuttoOperation/                       # request/response contracts
```

**Structure Decision**: Extend the existing RuttoWeb application, existing API deployment/source and existing `RUTTO` schema. Reuse catalog endpoint/controller/service patterns. The sidebar markup currently repeats across the Principal and two catalog templates; this SPEC adds the same navigation group consistently to those existing views and both new views without a broad shell rewrite. Do not create a new application, duplicate catalog APIs, new DB table or event-capture UI in this feature.

## Quality Gates and Rollback

- Before code or SQL work: confirm API checkout status/branch and coordinate shared changes; confirm container/image/port and authorized DEV database identity; inspect current tables, constraints, existing operation procedures and whether the DB accepts initial states `Abierta`/`Programado`. Before Google calls, verify Routes API enablement, server secret presence/restrictions, quota and alert limits; do not print credentials or real rows.
- Before applying operation procedures: preflight the real DEV schema against migration 001, check existing Journey/Trip data and indexes, then provide an explicit transaction/rollback plan. No DDL is expected; if a column/table/index becomes necessary, stop and ask the PO to review before changing scope.
- Before Google Routes calls: confirm the authorized Google Cloud project/billing, Routes API enablement, dedicated server key in SECRET, API/application restrictions, quota ceiling and alert thresholds. Send only `distanceMeters` and `duration`; block the route write on provider failure and never expose provider errors or key material.
- Confirm procedure operations under transaction and locks prevent overlapping operator/unit assignments and duplicate confirmation without partial Jornada/Viaje writes. A stored-procedure-only repository is required.
- Use synthetic company/operator/unit/route fixtures and verify cleanup. Never send tenant/company authority from Angular.
- Developer verifies build and smoke only; Tester independently acknowledges the candidate, uses own synthetic fixtures and records L3 QA. Do not mark QA passed from Developer smoke.
- Deploy only after separate authorization and fresh preflight; no production changes are in scope.

## Complexity Tracking

No Constitution exceptions requested. The proposed operation APIs and procedures fill capabilities absent from the inspected RUTTO contract and database source; existing catalog list endpoints and existing normalized tables are reused. The new API source changes must be serialized with the shared checkout's unrelated active work.
