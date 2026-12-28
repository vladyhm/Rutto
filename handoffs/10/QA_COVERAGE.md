# SPEC010 · cobertura T007 independiente

**PARTIAL** · API web DEV verificada; no dictamen global de cierre.

| Caso | Estado | Evidencia y límite |
|---|---|---|
| SC-001 | PASS | Login A/B, selección de ambas y renovación B conservan compañía. |
| SC-002 | PASS | Tras desactivar únicamente la membresía web B del fixture, selección B con token previo y renovación B devuelven 401. A sigue accesible. |
| SC-003 | PASS API/UI | Selector excluye B e inactiva, cuenta vinculada deja de aparecer y se conserva en edición. Safari privado mostró solo cuentas libres de A y conservó la cuenta actual al editar. |
| SC-004 | PASS API/UI | Alta sin cuenta, vínculo, cambio, desvinculación y dos PUT concurrentes (200/409). Alta, cambio, confirmación y desvinculación comprobados en Safari privado al reabrir el formulario. |
| SC-005 | PASS API / UI PENDIENTE | DLL 5dba0c738fbd3319233911c58269f15c84d07ff2cb96aec1ad23f5fde0d35f30. Login y selección A/B 200. GET jornada 200 con Name NULL y presente, nombre de respaldo y explícito correctos. Jornada propia y aislamiento al enviar companyId ajeno verificados. UI móvil T013 pendiente. |
| SC-006 | PARTIAL WEB | Login web y renovación B verificados. Google pendiente porque no se dispone de proveedor sintético autorizado que emita una identidad firmada y complete el desafío. RUTTOAPP fuera de este ciclo. |
| SC-007 | PARTIAL · política vigente | Retest de solo lectura: administrador sin pantalla y rol con pantalla permitidos según decisión PO, selector coincide con elegibles y sin acceso ajeno en muestra. No había rol no administrador sin pantalla para probar denegación en vivo. FAIL de política estricta conservado en historial. Ver TEST_REPORT y FARO_DECISIONS. |
| SC-008 | PASS API | Tras desvincular, cuenta vuelve a ser elegible y login móvil conserva compañía A. |
| SC-009 | PASS | PUT mixto y alta sin permiso de administración denegados 403; lectura posterior confirma nombre y vínculo sin cambios parciales. |

Pasos, versión y limpieza en [TEST_REPORT.md](TEST_REPORT.md). Tester ejecutó en DEV con fixtures propios, retirados y verificados. Sin llamadas Routes ni producción. T013 y los casos parciales impiden QA global PASS.

## Regresión local de autenticación web

**FAIL parcial**. Suite existente 9/9 y TypeScript PASS. Tres pruebas independientes adicionales dieron un PASS y dos FAIL. El cambio conserva una sesión nueva ante una respuesta tardía. La lista nueva puede borrarse y una selección cancelada puede restaurar sesión. Detalles en TEST_REPORT.md. Sin red, DB ni despliegue.

## Retest de carreras web

**PASS local**. Suite 13/13, TypeScript y la prueba del token vigente PASS. Selección nueva, cancelación en vuelo y sesión nueva conservan el estado esperado. La revocación se limita al token anterior. Ver TEST_REPORT.md. La prueba Google real sigue pendiente.

## Navegación por pantalla · retest local

**PASS local**. Suite 14/14 y TypeScript PASS. Guard y estado de menú cubren administrador con/sin pantalla y otros roles con/sin pantalla. Revisión estática del menú lateral, atajo y definición versionada de RoleScreens. Sin navegador, consulta SQL ni despliegue en este retest. Ver TEST_REPORT.md.

## T007 · navegación por pantalla DEV

**PASS integrado** en Safari privado. Rol con pantalla muestra menú, atajo y selector de cuenta sintética. Administrador sin pantalla no ve menú ni atajo y la ruta directa redirige al panel. Fixtures propios retirados con verificación de cero residuos. Detalles y límites en TEST_REPORT.md.

## T007 · retest SQL 012 · 2026-12-27 15:33 CST

FAIL SC-007 para administrador sin pantalla. PASS de rol con pantalla, revocación de rol, aislamiento de compañía y exclusión de cuenta móvil ajena en transacción sintética con rollback. Evidencia en TEST_REPORT y sql-screen-effective-qa-rollback.sql. Requiere corrección y retest independiente.

## T007 · política vigente · 2026-12-27 15:42 CST

PARTIAL. Hash y acceso administrativo coinciden con FARO_DECISIONS. Dos categorías verificadas por lectura de SQL y selector, cero accesos ajenos en la muestra. Falta una identidad no administradora sin pantalla para una denegación en vivo. Revisión estática de guard y menú. Sin escrituras ni nuevo dictamen global.
