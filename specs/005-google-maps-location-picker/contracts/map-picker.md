# UI Contract — Location Map Picker

## Scope

This is an internal Angular form interaction, not a new HTTP contract. Existing CRUD contract: [SPEC04 catalog API](../../../004-catalogos-operativos/contracts/catalog-api.md).

## Inputs

- Current Ubicación form values: `nombre`, `tipo`, `latitud`, `longitud`, and existing edit state.
- DEV-only browser Maps key injected through the project’s local environment configuration; never hardcoded or printed.

## User interactions and outputs

1. Search address with the Places API (New) selector.
2. Select a suggestion; map and marker move to the returned geometry.
3. Refine with map click or marker drag. One selected point updates both latitude and longitude, rounded to six decimal places.
4. Edit either coordinate manually; validate bounds and synchronize the marker if the map is ready.
5. Save through existing location form and API service. Existing success/error/list-refresh flow remains authoritative.

## State and errors

- Loading: visible progress indicator while SDK/map initializes; always terminates on success, error, timeout/cancel, or close.
- Ready: search, map, marker, manual fields active.
- Unavailable: user-readable notice; search/map disabled; manual coordinate fields active.
- No result/cancel: keep current form coordinates unchanged.
- Invalid coordinates: field-level validation; no API mutation.
- External error details and key values are not shown to end users or written to logs/evidence.

## Compatibility

- Locations create/edit only; route catalog and all other pages do not load Maps SDK.
- Form remains usable at 390×844 and 1440×900.
- No change to API routes, request/response DTOs, DB schema or stored procedures.
