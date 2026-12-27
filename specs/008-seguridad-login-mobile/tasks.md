# Tasks — SPEC 08 Seguridad de Login para RUTTO Mobile

**Level**: L3 · Auth, route authorization, one-account DEV permission, and iPhone visual fixes.
**Prerequisites**: PO authorized implementation 2026-12-23; HTTPS DEV URL confirmed. Authenticated runtime contract and DB permission preflight remain blocked. Never use HTTP.

## Phase 1 — Preflight and contract (before implementation)

- [x] T001 PO confirms and supplies the HTTPS DEV base URL reachable from iPhone; evidence: URL/host and DEV designation, no secrets.
- [ ] T002 Developer/Coordinator verify TLS/Swagger and existing Auth routes `/api/Auth/login`, `/api/Auth/my-screens`, `/refresh`, `/logout`; record RUTTO ApplicationId/response shape and endpoint build/container identity without credentials/tokens.
- [ ] T003 Developer performs read-only DEV authorization preflight for `cuenta QA autorizada`: unique account match and current grants for `registro-jornada`, `incidencias`, `jornadas-registradas`; record no IDs or personal row data.
- [ ] T004 Coordinator resolves any mismatch between API response route/application IDs and this SPEC before implementation; no new HTTP routes.

## Phase 2 — US1: Login and session

- [x] T005 [P] [US1] Add test-only service/session tests in `RuttoApp.Tests/` for Auth login response, invalid response, network error, and exact route admission; use only simulated handlers.
- [x] T006 [US1] Add Auth request/response DTOs and DEV TLS options in `RuttoApp/Rutto/Models/AuthModels.cs` and `RuttoApp/Rutto/Services/AuthApiOptions.cs`; no HTTP fallback.
- [x] T007 [US1] Implement `POST /Auth/login`, refresh/logout API client methods and safe status mapping in `RuttoApp/Rutto/Services/AuthApiService.cs` using DI from `RuttoApp/Rutto/MauiProgram.cs`.
- [x] T008 [US1] Implement a volatile session service in `RuttoApp/Rutto/Services/AuthSessionService.cs`; keep tokens in memory only, rotate them through existing refresh before expiry, revalidate screens, and clear them on logout, definitive rejection, expiry, and process restart.
- [x] T009 [US1] Replace demo credential values with username/email and password entry bound to Auth in `RuttoApp/Rutto/Screens/DemoPages.cs`; preserve approved Login layout and clear password after submission.

## Phase 3 — US2: Screen authorization

- [x] T010 [P] [US2] Add response/route policy tests for wrong application, malformed/empty screens, exact allowed routes and unknown routes in `RuttoApp.Tests/`.
- [x] T011 [US2] Implement authenticated `GET /Auth/my-screens` and validate RUTTO application identity/route slugs in `RuttoApp/Rutto/Services/AuthApiService.cs` and `AuthSessionService.cs`.
- [x] T012 [US2] Declare stable Shell routes and enforce access for tab/tap/direct/back navigation in `RuttoApp/Rutto/AppShell.cs` and route-policy service; allow only exact server-provided `registro-jornada`, `incidencias`, `jornadas-registradas`.
- [x] T013 [US2] Cover missing route, 401, network/TLS failure, app mismatch and process restart with unit tests and UI smoke; no protected navigation after failed admission. UI smoke uses Debug-only synthetic sessions on Samsung; authenticated DEV behavior remains blocked outside this task.

## Phase 4 — US3: Exact DEV account permissions

- [x] T014 [US3] If T003 finds a missing grant, use only the existing DEV administrative mechanism with account scope; grant exactly the three approved routes and capture sanitized before/after/rollback evidence. If only role-wide access is possible, stop and report effect to PO without mutation.
- [x] T015 [US3] Run the one-time app UI smoke for `cuenta QA autorizada` on the connected Samsung using the PO-authorized RUTTO DEV QA credentials. Verify login and `my-screens`; record only success/failure and sanitized route names, never credentials/tokens.

## Phase 5 — US4: iPhone visual corrections

- [x] T016 [US4] Restore Login background gradient behind circles in `RuttoApp/Rutto/Screens/DemoPages.cs` and platform handlers/resources as needed; keep Figma colors/layout.
- [x] T017 [US4] Make the shared Jornada/Recorridos bottom navigation frame identical in RegistroJornada and JornadasRegistradas; fix both routes in shared UI code.
- [x] T018 [US4] Move/separate the Incidencias microphone from photo controls and footer actions without altering the screen's visual hierarchy.
- [ ] T019 [US4] Capture and compare the three affected iPhone screens in the supplied evidence viewport; report per-screen pass/differences in `handoffs/08/DEV_REPORT.md`.

## Phase 6 — Integration and independent L3 QA

- [ ] T020 Developer builds and deploys the exact iOS candidate from Visual Studio via paired Mac; record commit/version, TLS host, build and deployment evidence.
- [ ] T021 Tester executes independent positive/negative UI authorization cases and visual comparison on the exact candidate; report `TEST_REPORT.md` and `QA_COVERAGE.md`; do not reuse Developer smoke as QA.
- [x] T022 Coordinator reconciles evidence and records formal closure under explicit PO authorization, with residual risks T019/T020/T021 documented.

## Dependencies

```text
T001 → T002/T003 → T004 → T005–T013
T003 → T014 → T015
T016–T019 can proceed after PO approval, independent of account grant (but iPhone captures require device/build availability)
T005–T020 → T021 → T022
```


## Excepción de cierre autorizada por PO · 2026-12-24

El PO autorizó cerrar SPEC 08 aceptando T019/T020 sin despliegue/cotejo físico iPhone y T021 sin QA independiente de sesión real en dispositivo. Esos casos siguen incompletos y no están marcados PASS. T014 no requirió cambio porque la consulta DEV confirmó grants existentes. T015 quedó atendida mediante login móvil real y navegación Samsung documentados en handoffs/08/DEV_REPORT.md. La autorización de cierre no certifica el comportamiento visual iPhone ni QA integral del backend en el dispositivo.


