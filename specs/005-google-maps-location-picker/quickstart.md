# Quickstart — SPEC 05 DEV validation

## Prerequisites

- PO approval of SPEC 05 and a current DEV handoff.
- RuttoWeb runs at `http://localhost:4200`; authenticated synthetic ADMINISTRADOR session and existing DEV API/DB are available.
- Google Cloud project `RuttoWebMaps` has Maps JavaScript API and Places API (New) enabled, billing linked, browser key restricted to the DEV website referrer and only required APIs. Reconfirm state and usage/quota alerts without printing the key.
- Secret value stays in the authorized local secret flow; do not paste it into source, terminal output, screenshots, report or chat.

## Scenarios

1. **Search and anchor**: open Ubicaciones > create location; search a public, non-personal address; choose a suggestion; refine marker by map click and drag. Confirm both coordinate fields update together to six decimals.
2. **Edit and load persisted point**: open an existing synthetic DEV location and confirm map/marker reflect stored values. Do not alter real company data; create/use and clean only authorized synthetic records.
3. **Manual fallback**: block Maps SDK or use an isolated invalid-referrer test configuration that does not alter the live shared key. Confirm readable error and manually enter valid coordinates; save and verify list refresh.
4. **Negative cases**: search with no result/cancel; enter incomplete/out-of-range coordinates; confirm previous coordinates remain unchanged and no save occurs.
5. **Responsive**: repeat the essential workflow at 390×844 and 1440×900; confirm modal controls remain reachable and there is no horizontal overflow.
6. **Provider/security**: browser network inspection shows Maps/Places requests only when location form is opened; no key in console/log/report/capture. Confirm key restrictions in console separately without revealing its value.

## Expected result

For valid provider selection, anchor, or manual entry, the existing Ubicación save succeeds; the list exits loading and shows persisted coordinates. For map/service error, manual entry remains usable. No API endpoint or DB structure changes occur.

## Evidence

Developer and Tester record build/candidate, sanitized browser/network outcomes, scenario IDs, viewport, and results in `handoffs/05/DEV_REPORT.md`, `TEST_REPORT.md` and `QA_COVERAGE.md`. Capture screenshots only after confirming that no key or personal address is visible. Tester uses independent synthetic records and does not inherit Developer’s pass.
