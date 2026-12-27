# Quickstart DEV — SPEC 08

## Preconditions

1. Use the PO-confirmed HTTPS DEV URL `https://api-dev-rutto.mar-virtual.com:8443/api/`. The latest anonymous `GET /Auth/my-screens` returned HTTP 401 from the workspace (expected without bearer). Do not submit credentials while the DB credential rotation is unconfirmed.
2. Visual Studio pairs with the authorized Mac build host; iPhone is connected/unlocked and trusted.
3. The profile/certificate setup from `handoffs/ios-signing-setup/DEV_REPORT.md` is available.
4. DEV Swagger/contract confirms `/api/Auth/login` and `/api/Auth/my-screens`, RUTTO application identity and route values.
5. Read-only screen permission preflight confirms unique account and exact existing scope for the PO-named account. Do not broaden shared role permissions.

## Build and run

1. From Visual Studio select the RUTTO iOS target and the connected iPhone.
2. Build/Debug the `RuttoApp/Rutto` project using the configured HTTPS DEV base URL.
3. On the iPhone, enter the authorized username/email and password directly; do not capture the password field.
4. Confirm Login calls existing `/Auth/login`, then `my-screens` before route navigation.
5. Visit RegistroJornada, Incidencias, and JornadasRegistradas; verify each tab/route works only when present in the returned allow-list.
6. Capture logout/restart behavior and the visual cases at the same logical viewport.

## Expected outcomes

- Correct credentials + all three routes → session admitted and routes reachable.
- Wrong password or auth/API/TLS error → remain at Login, no protected route.
- Missing one route → deny that route while preserving only authorized routes.
- Restart → Login; no token or route restored from disk.
- Visual checks: Login gradient visible; both bottom menus same geometry; Incidencias mic separated from photo controls.

Never put real credentials or tokens in shell commands, screenshots, diagnostics or reports. For the real-account smoke, the PO enters credentials in the app UI.

## Physical iPhone validation by PO

The PO performs the physical iPhone steps; Developer/Tester do not execute them. Use the exact Android-tested source revision in an iOS build after the auth preflight is cleared. Keep one orientation and record iPhone model, iOS version, logical viewport, app build/revision, and result; never capture password/token values.

1. Open Login and capture it; confirm the gradient remains visible behind the decoration.
2. Enter the PO-approved account in the app UI. Confirm the app reaches only routes returned by RUTTO `my-screens`; do not infer grants from the Debug preview.
3. Capture RegistroJornada and JornadasRegistradas in the same viewport. Compare bottom-menu left/top/width/height; the bounds must match within 1 dp.
4. Open Incidencias, capture the photo controls and microphone; confirm there is a visible gap and neither overlaps Registrar, Cancelar, or the bottom safe area.
5. Record pass/fail/blocked per criterion and attach sanitized screenshots to `evidence/iphone-current/`; keep the screen name, viewport, and timestamp in the report.
