# Data Model — SPEC 08

## Volatile mobile session

| Field | Source | Constraint |
|---|---|---|
| Access token | `Auth/login` / `Auth/refresh` | Required for protected calls; memory only; never log/persist. |
| Refresh token | `Auth/login` / `Auth/refresh` | Memory only; sent only to existing refresh/logout endpoint; never log/persist. |
| Application identity | Auth session / `my-screens.applicationId` | Must match the DEV RUTTO application identity resolved during preflight. |
| Authorized routes | `my-screens.screens[].route` | Exact allow-list of `registro-jornada`, `incidencias`, `jornadas-registradas`; unknown route denied. |
| Expiration | Access token `exp` and API refresh outcome | Expired/rejected session clears tokens and route allow-list. |

## Screen authorization

Existing server-side RUTTO screen/role records are authoritative. This SPEC does not define new DB tables/columns or accept client-supplied roles. Actual schema, route rows, and assignment mechanism must be identified by DEV read-only preflight. A user permission repair is permitted only for the unique account requested and the three agreed routes; role-wide effects are a stop condition.

## Account test subject

The PO named `cuenta QA autorizada` for a DEV smoke and possible screen-permission correction. Do not store its password, tokens, database IDs, or personally identifying row data in evidence. The PO enters the password in the UI when the environment is ready.
