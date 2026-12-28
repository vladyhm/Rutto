# Tasks: Operación en curso — Viajes, Jornadas y Eventos

**Input**: Design documents from `/specs/006-operacion-en-curso/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/operation-api.md`, `quickstart.md`

**Tests**: No automated test suite is requested in this SPEC. The Developer smoke and independent Tester L3 QA tasks remain required by RUTTO workflow before release.

**Organization**: Tasks follow the SPEC user stories. Persistence foundations block operation screens that depend on them; read-only monitoring remains independently testable after its query APIs are available.

## Phase 1: Setup and preflight

**Purpose**: Reconfirm the shared API and DEV database targets before any implementation work.

- [x] T001 Verify API checkout branch, pending changes and integration window before touching `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api`; record the preflight and any conflict in `handoffs/06/DEV_REPORT.md`. The shared checkout remains untouched; implementation is isolated in worktree branch `codex/spec06-operacion-en-curso`.
- [ ] T002 Verify the authorized DEV API/container and database identity, current `RUTTO` schema constraints, route procedures/coordinate lookup, and initial values `Abierta`/`Programado`; document in `handoffs/06/DEV_REPORT.md` and stop for PO review if a schema change is needed. Google Routes enablement, billing, server-key restrictions, quota ceilings and alerts are a separate gate before any Routes call. Per PO decision on 2026-12-16, route calculation is deferred and this Google gate does not block non-Routes operation API integration/smoke in DEV.

## Phase 2: Foundational

**Purpose**: Prepare procedure-only business access and align contracts used by the operation stories.

- [x] T003 Confirm that existing API auth policy and procedure authorization gate can serve operation endpoints; document reuse/exception in `specs/006-operacion-en-curso/research.md`.
- [x] T004 Define operation DTOs/error mapping in `Models/RuttoCatalog/OperationContracts.cs` and implement a server-side Google Routes client in the isolated API worktree, with a dedicated Routes credential from SECRET/configuration and only distance/duration fields for `DRIVE`/`TRAFFIC_UNAWARE`.

**Checkpoint**: Target API/DB identity and schema preflight pass before DEV writes; no unreviewed schema change. Google Routes preflight gates only Routes calls. Backend work remains in the isolated SPEC06 worktree while the shared checkout has unrelated changes.

## Phase 3: User Story 1 — Armar y confirmar viaje (Priority: P1) 🎯 MVP

**Goal**: Assemble a trip with active catalog resources and atomically create an open Jornada plus a scheduled Viaje.

**Independent Test**: With synthetic company data, create/edit a route and verify Google-derived distance/duration are persisted and shown in the table; then select resources by click and drag/drop, confirm one valid interval, and verify one linked Jornada/Viaje. Exact retries return the same result; route-estimation failure and overlapping assignments create no partial writes.

- [x] T005 [US1] Extend existing route POST/PUT handling in the isolated API worktree: resolve endpoint coordinates by reusing company-scoped `Catalog_Ubicacion_List`, compare edits using existing `Catalog_Ruta_List`, calculate on create/origin-destination change through T004, ignore/replace legacy client estimates while retaining DTO compatibility, and call `Catalog_Ruta_Save` only after success; add no HTTP endpoint or DB procedure. Local code exists; DEV execution is deferred by PO until the separate Routes gate is cleared.
- [x] T006 [P] [US1] Remove manual distance/duration inputs in `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.html` and `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`; show calculation-in-progress and recoverable error states, omit estimate fields from client payloads, and show saved Google estimates in the route table.
- [x] T007 [P] [US1] Add company-scoped atomic trip confirmation and trip listing procedures in `db/procedures/rutto/operacion/viaje/catalog.sql`, reusing the existing tables and enforcing active resources, interval validity, overlap locks, idempotent retry, and no partial Jornada/Viaje write. Scripts are authored but not applied/executed in DEV.
- [x] T008 [US1] Add trip confirmation/list routes and procedure-only calls in the isolated API worktree, using `OperationContracts.cs` and `CommandType.StoredProcedure`. DEV integration follows DB schema/procedure verification and rollback planning; it does not wait on the deferred Routes calculation.
- [x] T009 [P] [US1] Add a typed Rutto operation API client in `RuttoWeb/src/app/core/operations/rutto-operation-api.service.ts` that calls the proposed contract and delegates operator/unit/route reads to existing catalog list methods.
- [x] T010 [P] [US1] Implement the operator, route and unit search cards with click and drag/drop selection using the existing Angular CDK dependency in `RuttoWeb/src/app/features/operations/trip-scheduling/`.
- [x] T011 [US1] Implement scheduled departure, end-time calculation from route duration (manual end when duration is NULL), temporary assembly block, Limpiar, validation and Confirmar Viaje in `RuttoWeb/src/app/features/operations/trip-scheduling/`, ensuring an incomplete block never calls the confirmation API.
- [x] T012 [US1] Implement the chronologically ordered trip list without operational-state or date-range filters and refresh-after-confirm behavior in `RuttoWeb/src/app/features/operations/trip-scheduling/`, including route distance/duration, nullable actual timestamps and recoverable empty/error states.

**Checkpoint**: A single valid confirmation creates one Jornada and one Viaje atomically, and the page displays the stored result without manual reload.

## Phase 4: User Story 2 — Consultar jornadas y bitácora (Priority: P2)

**Goal**: Display company-scoped jornadas and their event timeline in a read-only view.

**Independent Test**: With synthetic records, select jornadas and verify summary/event data, chronological order and visible null/empty states; confirm there are no state filters or write requests.

- [x] T013 [P] [US2] Add company-scoped read procedures for Jornada summaries and `EventoJornada` history in the specified procedure scripts, ordering events by `OcurridoEn` and preserving optional fields as NULL. Scripts are authored but not applied/executed in DEV.
- [x] T014 [US2] Add read-only routes and procedure-only reads in the isolated API worktree, reusing `OperationContracts.cs`, the RUTTO authorization policy and Swagger group. DEV integration follows DB schema/procedure verification and rollback planning; it does not wait on the deferred Routes calculation.
- [x] T015 [P] [US2] Implement the chronologically ordered Jornada list, selection and event timeline without state filters or create/edit/delete/state-transition controls in `RuttoWeb/src/app/features/operations/journeys-events/`.
- [x] T016 [US2] Render event type, occurred time, optional trip, coordinates and observation in `RuttoWeb/src/app/features/operations/journeys-events/`, with explicit empty, loading and recoverable error states.

**Checkpoint**: The view reads current journeys/events for the authenticated company and has no write path.

## Phase 5: User Story 3 — Navegar desde Operación en Curso (Priority: P3)

**Goal**: Make both screens available through the current authenticated shell navigation.

**Independent Test**: From the shell, open each menu item, verify active navigation and protected routes, and switch between them with a valid session.

- [x] T017 [P] [US3] Add protected routes for Programación de Viajes and Jornadas y Eventos in `RuttoWeb/src/app/app.routes.ts` using the existing session/role guard.
- [x] T018 [US3] Add the same Operación en Curso section and its two links to the inline sidebar in `RuttoWeb/src/app/features/principal/principal.component.html`, `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.html`, `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.html`, `RuttoWeb/src/app/features/operations/trip-scheduling/trip-scheduling.component.html` and `RuttoWeb/src/app/features/operations/journeys-events/journeys-events.component.html`.

## Phase 6: Polish and cross-cutting quality

**Purpose**: Verify the integrated UI, API/database boundary and L3 release evidence.

- [x] T019 [P] Apply the Angular template's existing components, colors, responsive behavior and accessibility patterns to both feature pages in `RuttoWeb/src/app/features/operations/`; use Figma only for labels/sample content and the appointment-kanban page only for interaction reference.
- [x] T020 Register/verify all new RUTTO operation routes in the existing `RAG-RUTTO` Swagger group. A temporary local host generated the Swagger JSON and contract tests confirmed the trip/journey/event routes plus catalog-only grouping.
- [ ] T021 Run the documented Developer build/smoke scenarios from `specs/006-operacion-en-curso/quickstart.md` with synthetic DEV data and record candidate/version, evidence, fixture cleanup and limits in `handoffs/06/DEV_REPORT.md`.
- [ ] T022 Obtain independent Tester candidate/access/data acknowledgement, execute L3 QA for automatic route estimates, failure-without-write, key secrecy, atomic trip creation, tenant isolation, duplicate retry, overlap conflicts, read-only event view and approved viewport sizes, then record each outcome in `handoffs/06/TEST_REPORT.md` and `handoffs/06/QA_COVERAGE.md`.
- [ ] T023 Reconcile candidate, API/DB target, Developer smoke, independent QA and residual risks in `handoffs/06/CURRENT_TASK.md`; do not mark CLOSED without explicit PO order.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: T001 and API/DB target/schema checks in T002 must pass before DEV DB writes. T002's Google Routes checks apply only before Routes calls; the PO deferred those calls and authorized continuing non-Routes T021 work in DEV. Keep API changes in the isolated worktree while the shared checkout has unrelated changes.
- **Foundational (Phase 2)**: T003 defines the auth/DTO boundary for operation endpoints. T004/Google Routes gates only the route-estimate change and does not block non-Routes trip/journey endpoints or their smoke.
- **User Story 1 (Phase 3)**: Route-estimate integration T005 follows T001-T004; the route-form UI task T006 can proceed in parallel in RuttoWeb. T005 and T008 must be serialized in the shared API checkout; trip procedure T007 precedes API integration T008; trip selection cards and typed client can proceed in isolated RuttoWeb files.
- **User Story 2 (Phase 4)**: Read procedures precede API routes, which precede end-to-end UI integration. Its Angular layout can proceed independently after the API contract exists.
- **User Story 3 (Phase 5)**: Navigation markup/routes can proceed in RuttoWeb while backend work is blocked; links are end-to-end usable after both screens are registered.
- **Polish (Phase 6)**: Depends on all three stories and fresh candidate access. Tester L3 QA follows Developer smoke and uses its own fixtures.

### User Story Dependencies

- **US1 (P1)**: Non-Routes backend depends on API/DB identity/schema verification, operation procedures and rollback plan; route-estimate calls are deferred. UI layout/selection can proceed independently until API integration. No dependency on the read-only screen.
- **US2 (P2)**: Read backend depends on API/DB identity/schema verification and its read procedures/routes; view layout can proceed independently and does not depend on US1 writes or Google Routes.
- **US3 (P3)**: Navigation markup/routes can proceed in RuttoWeb independently; end-to-end links depend on both screen routes being registered.

### Parallel Opportunities

- T006, T007 and T010 can proceed in separate RuttoWeb/DB files after preflight; T005/T008 must respect the shared API checkout integration window and DTO contract.
- T013 and US1 frontend work can proceed independently after preflight.
- T015/T016 use a separate feature directory from US1 UI tasks.
- T019 responsive/accessibility refinement can be split by feature folder if no shared styles are modified concurrently.
- API changes touching common Program/controller/repository files must be serialized within the shared API checkout; do not parallelize against unrelated branch work.

## Implementation Strategy

### MVP First

1. Confirm API/DB identity/schema and shared-checkout isolation. Complete the separate Google Routes preflight only when resuming route calculations.
2. Complete route-estimate save flow, then US1 scheduling: reuse catalogs, atomically create Jornada+Viaje, and verify the trip list.
3. Validate US1 independently in DEV before integrating event monitoring.

### Incremental Delivery

1. Add US1 scheduling and persistence using existing schema.
2. Add US2 read-only Journey/event monitoring.
3. Add US3 navigation and complete visual/responsive polish.
4. Run Developer smoke, then independent Tester L3 QA; deployment requires a separate explicit authorization.

## Cierre formal

El PO ordenó cerrar SPEC06 con la cobertura residual documentada en [CLOSURE_RECORD](../../handoffs/06/CLOSURE_RECORD.md). Los casos no ejecutados conservan su estado y T002 permanece diferido hasta Azure.
