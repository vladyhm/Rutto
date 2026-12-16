# Implementation Plan: Catálogos operativos RUTTO

**Branch**: `004-catalogos-operativos` | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/004-catalogos-operativos/spec.md`

## Summary

Implement three authenticated admin surfaces in the existing Angular app: a static operational dashboard with synthetic data, and two real multitenant CRUD catalog pages backed by the existing RUTTO tables. Preserve the official Angular template’s components and visual system. Add CRUD endpoints to the existing API source and register the OpenAPI group `RAG-RUTTO`. Extend the existing database schema additively only for logical deactivation of Ubicación and race-safe per-company code uniqueness; do not add tables or change unrelated services.

## Technical Context

**Language/Version**: TypeScript / Angular 22; C# / existing ASP.NET Core API; T-SQL / SQL Server.

**Primary Dependencies**: Existing RuttoWeb Angular, Bootstrap and template components; existing API authentication/JWT, Dapper `CommandType.StoredProcedure` and SQL Server client; versioned SQL Server stored procedures; no map SDK.

**Storage**: Existing DEV SQL Server database, schema `RUTTO`; tables `Operador`, `Unidad`, `Ubicacion`, `Ruta`. Only an additive migration may be introduced after preflight.

**Testing**: Angular/API builds and Developer smoke; Tester-owned L3 end-to-end HTTP/UI/DB QA with synthetic admin/operator/company fixtures. Do not infer QA PASS from Developer smoke.

**Target Platform**: DEV only. Web local; API container `mantarraya-dev-2` at host port 15010; SQL DEV at the previously authorized local SQL endpoint. Preserve `/api`; do not touch `mantarraya-dev` on port 15008.

**Project Type**: Existing multi-project web application: Angular web + ASP.NET Core API + SQL Server.

**Constraints**: ADMINISTRADOR only; server-derived company context; no operator web access; no Google Maps calls; no secrets in source, requests, logs, or evidence; no new tables; publish DEV only to `mantarraya-dev-2` after preflight and confirmation of no concurrent API source conflict; no production changes; visual source is the official template, Figma is content-only.

**Scale/Scope**: One dashboard, two catalog screens, four entity types, CRUD/list/search, logical deactivation and reactivation.

## Constitution Check

- Scope and measurable criteria are defined before implementation: PASS after SPEC04 PO clarifications.
- Work is limited to DEV and synthetic data: PASS.
- L3 applies because API authorization, tenant isolation, and persistent database changes are in scope: PASS; mandatory preflight, rollback, and independent QA required.
- API target `127.0.0.1:15010` was confirmed reachable from this session (Swagger HTTP 200); the DEV DB is not yet verified. Gate DB-dependent implementation on fresh DB preflight; do not switch to port 15008.
- Use existing tables; migration 002 adds only `Ubicacion.Activa` and unique indexes after duplicate preflight. No new table: PASS, conditional on preflight/rollback.
- User stories can be built incrementally, but backend authorization and migration are shared foundations and must precede catalog UI integration: PASS.

## Architecture and Design

1. **Angular shell and access**: Add authenticated admin-only routes under the current `RuttoWeb/src/app` shell. The current login accepts both role names; add a post-auth role gate so a response with only `Operador` is never stored, its newly issued refresh token is revoked through the existing logout endpoint, and an access-denied message appears before navigating. Reuse Angular auth session/guard and the official template’s layout, Bootstrap table, search, action menu, form controls and modal patterns. Do not copy Figma CSS, assets, typography, colors, layout or dimensions.
2. **Dashboard**: Extend the existing principal feature into the static operational panel. All counters, chart points, trips and events are local fictitious constants. Navigation and action affordances are display-only. No business API calls.
3. **Catalog APIs and DB business rules**: Add one RUTTO catalog controller/repository to the common API source and versioned procedures under `db/procedures/rutto/catalogos/`. Every catalog read/write MUST call a stored procedure through Dapper `CommandType.StoredProcedure`; no inline CRUD SQL is allowed in API code and Angular has no DB connection. Stored procedures own company-scoped reads/writes, domain validation, uniqueness, relationship/state checks, and atomic mutations. API owns HTTP authentication/authorization, request-shape validation, mapping authenticated identity/application/role/company to trusted procedure parameters, and mapping database outcomes to HTTP. Never accept `CompanyId` from the payload; never trust a client-supplied role. Build/publish only to `mantarraya-dev-2` after reviewing the shared API worktree and confirming no competing change.
4. **Swagger**: Register all new endpoints under the selectable `RAG-RUTTO` OpenAPI definition, including both `SwaggerDoc` and `SwaggerEndpoint` UI registration plus the controller group name. This is the Swagger group label, not a document retrieval assistant.
5. **Database**: Preserve the deployed 001 migration. New migration 002 adds `Ubicacion.Activa` defaulting existing rows to active and unique per-company indexes for `CodigoOperador`, `CodigoUnidad`, `CodigoRuta`. Before migration, verify the effective DEV DB, existing column types/keys/FKs, and absence of duplicate values. If preflight disagrees or duplicates exist, stop that DDL task and escalate without changing rows.
6. **User experience**: The forms mirror the template’s add/edit modal behavior and are accessible at 390×844 and 1440×900. Location map is an inert template-styled information area; no Google script or network request. The visible location key is derived from `UbicacionId` (`UBI-` plus zero-padded ID); it is read-only.

## Project Structure

### Documentation (this feature)

```text
specs/004-catalogos-operativos/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/catalog-api.md
├── tasks.md
└── checklists/requirements.md
```

### Source Code

```text
RuttoWeb/src/app/
├── app.routes.ts                         # admin feature routes/guards
├── core/auth/                            # current session and guard reuse
└── features/
    ├── principal/                        # static operational panel
    └── catalogs/                          # operator/unit/location/route pages and dialogs

/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/
├── Controllers/RuttoCatalogController.cs
├── Data/RuttoCatalogRepository.cs
├── Models/RuttoCatalog/                  # DTOs and validation
└── Program.cs                            # register RAG-RUTTO Swagger definition/services

db/procedures/rutto/catalogos/
├── operador/                              # list/search, create, update/reactivate, deactivate
├── unidad/                                # list/search, create, update/reactivate, deactivate
├── ubicacion/                             # list/search, create, update/reactivate, deactivate
└── ruta/                                  # list/search, create, update/reactivate, deactivate

db/migrations/
├── 002_rutto_catalogos.up.sql             # additive Ubicacion.Activa + unique indexes
└── 002_rutto_catalogos.down.sql           # guarded rollback for this migration only
handoffs/04/
├── CURRENT_TASK.md
├── DEV_REPORT.md
├── TEST_REPORT.md
└── QA_COVERAGE.md
```

**Structure Decision**: Extend RuttoWeb, the existing shared API solution, and the RUTTO SQL schema. Do not create a new Angular app, API service, or table family. The API source lies in the shared API_dev checkout; inspect its current working tree before any edits and serialize all tasks touching `Program.cs`, controller, repository or DTO files.

## Quality Gates and Rollback

- Before API or SQL changes: confirm API target on 15010, DB name against authorized SECRET without printing it, `security.GeneralCompanies.Id`, RUTTO tables/columns/PK/FKs/indexes, existing relevant procedures and duplicate codes; inspect API source status and active container/image without restarting or replacing other API services.
- All catalog data access in API must be procedure-only (`CommandType.StoredProcedure`); source-controlled procedure definitions are deployed to DEV before the API candidate. Inline SQL is prohibited for catalog CRUD, tenant filtering and domain rules.
- Migration 002 must fail closed on wrong database, unexpected schema, missing RUTTO owner markers, or duplicate codes. Execute under transaction/application lock. Its down script must refuse to drop `Ubicacion.Activa` if any location is inactive, avoiding loss of persisted state; then record rollback and restore source for indexes/column.
- Do not edit or deploy the shared API while another uncoordinated API process has conflicting work. Report conflict and keep independent Angular/documentation work moving.
- Smoke checks prove only Developer’s candidate. Tester independently acknowledges candidate, accesses and synthetic fixtures before L3 QA.
- Capture sanitized request/response IDs and screenshots only; no passwords, bearer tokens, real identities or raw company identifiers.

## Complexity Tracking

No constitution exceptions requested. API and Angular are existing project components; the new repository/controller, stored procedures and additive migration are required by the four persisted catalogs and authorization boundaries. Constitution v1.1.0 requires data-dependent business rules to reside in DB procedures as far as technically possible.
