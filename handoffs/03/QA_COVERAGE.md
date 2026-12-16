# Cobertura de QA · SPEC 03

**Productor** Tester de Tribu 01

**Corte** 2026-12-11 · America/Mexico_City

**Evidencia** [Informe independiente](TEST_REPORT.md) · [Matriz autorizada](../../specs/003-login-auth-rutto/quickstart.md)

## Primer corte

| Caso | Criterio | Dictamen | Evidencia y límite |
| --- | --- | --- | --- |
| Credenciales de Administrador y Operador | SC-001, SC-003 | PASS | HTTP 200 por correo y nombre de usuario, sesión con roles y compañía correctos y acceso a Principal. |
| Rechazo de credenciales y estados de cuenta | SC-001, SC-005 | PASS | Diez denegaciones con 401 mismo cuerpo, cero refresh emitidos y 400 al omitir contraseña. |
| Principal, persistencia, refresh y logout | SC-003, SC-005 | PASS | Anónimo redirigido, sesión temporal perdida al recargar, sesión persistente restaurada con rotación, rechazo de replay, revocación y limpieza tras recarga. Vencimiento natural queda sin ejercicio. |
| Compañía de servidor | SC-004 | PARTIAL | La respuesta y JWT de ambos roles indican la compañía configurada, y Operador sin vínculo se deniega. Falta el fixture positivo con varias compañías. |
| GIS, challenge, nonce y origen | SC-002, SC-005 | PASS | En origen aprobado, GIS y challenge HTTP 200 con nonce y vencimiento futuro. En otro origen, challenge y login 403. Credencial inventada en origen correcto, 401 genérico sin emisión de sesión. |
| Google exitoso, invitación y controles con ID token válido | SC-002, SC-005 | BLOCKED | Hace falta una cuenta OAuth sintética dedicada y, para primer vínculo, invitación vigente. No se usaron cuentas reales. |
| Layout Login y Principal | SC-006 | PASS | Login y Principal sin desbordamiento horizontal a 390 × 844 y 1440 × 900. Principal quedó vacía. |
| Evidencia, logs y retiro de fixtures | FR-011 | PASS | Cero coincidencias literales de credenciales y tokens del verificador HTTP; cero filas residuales de QA. |
| Bootstrap administrativo | SC-007 | PARTIAL | Evidencia histórica documentada. El Tester no usó la cuenta de bootstrap ni volvió a ejecutar la operación. |

## Retest vigente · compañía y vencimiento

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Predeterminada con dos compañías | SC-004 | PASS | Operador sintético con dos vínculos activos. HTTP 200 devuelve la predeterminada en respuesta y JWT. Asociación real preservada. |
| Refresh vencido | SC-005, FR-017 | PASS | Una única fila sintética vencida por fecha. API 401 sin sesión ni refresh nuevo. Chromium redirigió a Login y borró el refresh persistido. |
| Limpieza de retest | FR-011 | PASS | Cero filas sintéticas residuales y asociación predeterminada todavía activa. |
| Google con ID token válido e invitación | SC-002, SC-005 | BLOCKED | Sigue pendiente una identidad OAuth sintética autorizada y una invitación de prueba para el primer vínculo. |
