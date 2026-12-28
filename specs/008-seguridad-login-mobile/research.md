# Research — SPEC 08

## Decision: reuse HINEBA mobile Auth flow

- **Decision**: use existing `POST /api/Auth/login` and `GET /api/Auth/my-screens`; use existing `refresh` and `logout` only through the same API contract when session lifecycle needs them. Do not add HTTP routes.
- **Rationale**: HINEBA's MAUI `AuthApiService` sends `userName`, `password`, `applicationCode`, then sends a bearer token to `my-screens`; its `LoginViewModel` validates applicationId and route authorization before navigation.
- **RUTTO adaptation**: set `applicationCode=RUTTO`; use the PO-selected mobile slugs `registro-jornada`, `incidencias`, `jornadas-registradas`. Do not copy HINEBA's code or application GUID.
- **Alternatives considered**: local demo navigation is rejected because it bypasses server authorization; a new mobile-specific endpoint is rejected by the request to reuse endpoints.

## Decision: in-memory mobile session, fail closed

- **Decision**: keep access/refresh tokens and routes in a volatile process session; never persist passwords or tokens. Reject routes when `my-screens` errors, is malformed, mismatches the RUTTO app identity, or omits the exact route.
- **Rationale**: follows HINEBA mobile patterns and avoids enabling screens from stale/local state.

## Decision: TLS for iPhone

- **Decision**: real credentials and bearer tokens travel only to an HTTPS base URL reachable from the iPhone, with a valid trusted certificate. No HTTP fallback.
- **Evidence/limitation**: PO supplied `https://api-dev-rutto.mar-virtual.com:8443/api/`. TLS GETs succeeded without bypassing certificate validation. `GET Auth/my-screens` returned 401 anonymous; GETs to login/refresh/logout returned 405 as expected for POST-only actions. Swagger common URLs returned 404, so authenticated payloads/screens are not yet inspected.

## Decision: least-privilege screen access

- **Decision**: preflight existing DEV permissions before any change. Only add the three requested screen permissions for `cuenta QA autorizada` if the available existing mechanism is scoped to that account; otherwise stop and escalate.
- **Rationale**: `my-screens` is driven by server-side authorization. A role-wide grant may affect users other than the named account and exceeds the explicitly requested target.
