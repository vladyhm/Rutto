# Data Model — SPEC 05

## Persisted entity (unchanged)

| Entity | Fields in scope | Rules |
|---|---|---|
| `RUTTO.Ubicacion` | Existing `UbicacionId`, `CompanyId`, `Nombre`, `Tipo`, `Latitud`, `Longitud`, `Activa` as documented in SPEC04 | Reuse the existing DEV schema and CRUD contract. `Latitud` remains decimal(9,6), range −90..90; `Longitud` remains decimal(9,6), range −180..180. No new field, table, relationship, index, or migration. |

## Transient UI state (not persisted)

| State | Attributes | Lifecycle |
|---|---|---|
| Search result | Display label, selected geometry/location | Exists only while editing/creating the form; label is not saved by this SPEC |
| Anchored point | Latitude, longitude, marker/map location, confirmed flag | Initialized from existing persisted coordinates when editing; changes from selection, map click, or marker drag; only reaches DB through existing Save |
| Map status | idle, loading, ready, unavailable | Starts when location form opens; every success/failure/close path exits loading; unavailable keeps manual fields enabled |

## Invariants

- The marker and coordinate inputs represent one point, rounded to at most six decimal places for form submission.
- Coordinates must both be valid before saving; one missing coordinate blocks save.
- The map never overwrites valid manual coordinates solely because the SDK loads or the modal opens.
- Closing/reopening the form discards unsaved search/anchor state; editing reloads persisted coordinates.
- Map result label is not stored in the existing Ubicacion record.
