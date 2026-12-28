# Implementation Plan: Seguridad de Login para RUTTO Mobile

**Feature**: `008-seguridad-login-mobile` · **Date**: 2026-12-23 · **Spec**: [spec.md](spec.md)
**Level**: L3 — authentication, authorization and user permission mutation.

## Summary

Reuse HINEBA MAUI's Auth client/session approach in RUTTO Mobile. The app sends credentials to the existing RUTTO Auth endpoint, requests `my-screens`, and admits only exact authorized Shell routes. Access/refresh tokens remain in process memory; no credential/token persistence. Add iPhone UI corrections reported by PO. Do not add HTTP endpoints or modify production.

## Technical Context

**Language/Version**: C# / .NET MAUI 11 (`net11.0-ios`, Android remains supported).
**Primary Dependencies**: MAUI Shell, `HttpClient`, `System.Text.Json`, existing DI; no new runtime package unless analysis proves needed.
**Storage**: Session and permission state in process memory only. No credential or token persistence.
**Testing**: service/session unit tests with a simulated `HttpMessageHandler`; Developer build/smoke on iPhone via Visual Studio + paired Mac; independent Tester L3 UI/API workflow.
**Target Platform**: iPhone (iOS) and current Android app.
**Project Type**: Existing cross-platform MAUI mobile app.
**Performance Goals**: Login operation exposes progress and recovers from timeout/network errors; no arbitrary latency target until DEV baseline is measured.
**Constraints**: TLS only for real credentials; base URL must be reachable from iPhone; API code `RUTTO`; existing Auth endpoints only; exact lower-case route slugs; no production writes. Any account permission grant is restricted to exact user and routes, and blocked if available mapping is role-wide.
**Scale/Scope**: One mobile client, four existing screens, three authorized destinations, one explicitly named DEV account for a one-time permission check/smoke.

## Constitution Check

- **Scope first**: L3 scope, endpoint, route slugs, HTTPS and visual defects are documented; PO authorized implementation on 2026-12-23.
- **Responsibility/evidence**: Developer provides technical evidence; Tester runs independent QA before readiness to close.
- **DEV only**: no production or unrelated project configuration; user credentials entered interactively, never put in files/logs.
- **DB boundary**: do not call SQL from MAUI. Any permission repair must use existing authorized DEV administration/procedure after read-only identity/environment preflight.
- **Security**: HTTPS, fail-closed screen authorization, in-memory session, no token logging/persistence.

## Design

### Auth and session

Add an Auth API client and options under `RuttoApp/Rutto/Services/`, register in `MauiProgram.cs`, and use the existing Login view model/page. Login sends `{ userName, password, applicationCode: "RUTTO" }`. On success, hold the access/refresh token in a process-scoped session, then call `my-screens` with bearer access token. The app validates response application identity and stores only the exact route slugs. Refresh/Logout follow the current HINEBA MAUI client semantics and only call existing endpoints. Any auth rejection/invalid application clears session; transient failure never opens a protected destination.

### Route authorization

Declare stable local Shell routes `registro-jornada`, `incidencias`, and `jornadas-registradas`. The initial destination is RegistroJornada only when authorized. Every navigation path, including tab callbacks, direct Shell navigation and Back, must require the current session's exact route permission. Login remains the only public route. Session starts empty at process launch.

### Account permissions

Before any DEV grant, confirm the HTTPS API/DB target, unique account match and current screen permissions using read-only preflight. If a missing permission can only be granted by assigning a shared role, do not mutate because that could grant access to other users; report the effect to PO for a separate decision. If existing individual-scope administration is available, grant only the three approved slugs and record before/after state and rollback without exposing credentials/tokens.

### iPhone visual corrections

- Restore the approved Login background gradient behind its decorative circles.
- Use the same shared bottom navigation size and placement on RegistroJornada and JornadasRegistradas.
- Move/space the Incidencias microphone so it has visible separation from photo controls and does not overlap footer actions.
- Validate on the same iPhone and logical viewport as the supplied current screenshots; compare updated captures against the approved Figma references and PO evidence.

## Project Structure

```text
RuttoApp/Rutto/
├── Services/                 # Auth client, options, volatile session, route policy
├── Models/                   # Auth request/response DTOs
├── Screens/                  # Existing Login and protected screen composition
├── AppShell.cs               # Stable routes and authenticated navigation
└── MauiProgram.cs            # DI and HTTPS API configuration
RuttoApp.Tests/               # Isolated Auth/session/route tests (if approved with tasks)
specs/008-seguridad-login-mobile/
├── contracts/auth-api.md
├── data-model.md
├── quickstart.md
└── tasks.md
handoffs/08/                   # Operational state and reports
```

## Risks and Gates

1. **Live screens contract not verified**: HTTPS endpoint is reachable and `my-screens` is published but returns anonymous 401; common Swagger paths return 404. Verify authenticated payload, RUTTO ApplicationId, and route rows before permission changes.
2. **Grant scope**: user requested only one account and three routes. A role-wide permission change is a separate broader access decision and remains blocked.
3. **Real-account smoke**: no password is stored or requested in chat. PO enters credentials directly in Visual Studio/device; logs/screenshots must not expose fields or tokens.
4. **Visual baseline**: current screenshots are evidence of reported defects, not proof of Figma equivalence. Retest captures at the same iPhone viewport.

## Verification Gates

- Contract tests: payload/route/status parsing; exact application and route checks; refresh/logout behavior; no secret logging.
- Security cases: valid login + authorized route; invalid credentials; missing route; wrong application; malformed/network-failed `my-screens`; expired/rejected session; app restart starts anonymous.
- UI cases: Login → RegistroJornada → Incidencias and JornadasRegistradas only when permitted; unauthorized route/tabs/back entry denied.
- Visual cases AC-011–AC-014: iPhone screenshots for Login, both menus and Incidencias, compared to Figma at same viewport.
- DEV permission state: read-only preflight then exact one-account grant only if a non-broad supported mechanism exists.
- Independent Tester QA on the exact candidate before `READY_TO_CLOSE`.
