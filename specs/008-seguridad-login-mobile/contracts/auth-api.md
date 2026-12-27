# Auth API Contract — RUTTO Mobile

## Environment

- Target: RUTTO DEV `mantarraya-dev-2`; old host documentation points to port 15010 on the Mac.
- Required runtime base URL, confirmed by PO: `https://api-dev-rutto.mar-virtual.com:8443/api/`. TLS GET from this environment succeeded without certificate bypass. No HTTP fallback and no production fallback.
- `ApplicationCode`: `RUTTOAPP` for mobile. DEV identifies `RUTTO` as the web application.
- No new HTTP route is authorized.

## Login

`POST {BaseAddress}/Auth/login`

```json
{
  "userName": "<username-or-email>",
  "password": "<entered-in-login-form>",
  "applicationCode": "RUTTOAPP"
}
```

Accept access token field as established by the existing RUTTO Auth response (`accessToken`, or its documented `token` alias); require a non-empty access token. Do not log request body or response tokens. User remains in Login on 400/401, malformed response, 5xx, timeout or network error.

## Authorized screens

`GET {BaseAddress}/Auth/my-screens`

```http
Authorization: Bearer <access-token>
```

Expected screen payload follows the existing HINEBA contract:

```json
{
  "userId": "<guid>",
  "applicationId": "<RUTTO DEV application id>",
  "screens": [
    { "id": 1, "code": "...", "route": "registro-jornada", "title": "...", "sortOrder": 1 },
    { "id": 2, "code": "...", "route": "incidencias", "title": "...", "sortOrder": 2 },
    { "id": 3, "code": "...", "route": "jornadas-registradas", "title": "...", "sortOrder": 3 }
  ]
}
```

DEV returned HTTP 200 for mobile login and my-screens with a valid application GUID and three routes. The server sends `Incidencias` for the local route `incidencias`. The client accepts that exact spelling and the agreed lowercase slug. Other routes require exact matches. Swagger UI is available through the local tunnel on 15010. Both Swagger UI and the Auth document returned HTTP 404 on the mobile HTTPS host.

## Session lifecycle

- `POST /Auth/refresh` uses the existing refresh request with `applicationCode=RUTTOAPP`; update in-memory tokens and re-fetch/revalidate screens if session policy requires it.
- `POST /Auth/logout` uses existing logout contract; always clear local session whether remote logout succeeds or fails.
- Never persist credentials, access/refresh token, or permissions. An app process restart begins unauthenticated.

## Safe failures

401, incorrect application identity, missing route, unknown route, invalid JSON/schema, timeout, DNS/TLS failure and API errors deny protected navigation and clear stale authorization. UI messages must not reveal whether an account exists or expose response bodies/tokens.
