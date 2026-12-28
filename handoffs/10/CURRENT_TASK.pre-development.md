# Seguimiento — SPEC010

Estado formal IN_DEVELOPMENT · Nivel L3 por identidad, autorización y persistencia · Corte 2026-12-26 America/Mexico_City  
Autorización PO para diseño y desarrollo del vínculo. El permiso de Operadores y Unidades solo permite vincular y desvincular cuentas ya habilitadas para la compañía.  
Candidata previa local con smoke limitado. Requiere adaptación de autorización. Sin publicación ni migración persistente acreditada.  
Fuentes [SPEC](../../specs/010-vinculo-operador-usuario/spec.md), [Plan](../../specs/010-vinculo-operador-usuario/plan.md), [Tasks](../../specs/010-vinculo-operador-usuario/tasks.md), [Análisis](SDD_ANALYSIS.md), [Preflight](SDD_PREFLIGHT.md), [Developer](DEV_REPORT.md), [QA](QA_COVERAGE.md).

| Referencia | Siguiente acción | Responsable | Estado del trabajo | Dependencia y condición de salida | Evidencia y siguiente responsable | Acción manual del Product Owner |
|---|---|---|---|---|---|---|
| T003 · Sesión y permiso | Adaptar selección y renovación al permiso efectivo de pantalla. | Developer | PENDIENTE | Validar aplicación, rol, pantalla y compañía vigentes sin ampliar otros accesos. | SDD_PREFLIGHT identifica fuente; DEV_REPORT al terminar → Tester. | Ninguna |
| T004 · Autorización de vínculo | Ajustar procedimientos y autorización del catálogo, incluidos PUT mixtos. | Developer | PENDIENTE | T009 identificado. Rechazar cambios no autorizados completos y conservar membresías. | Contrato y procedimientos versionados → T011. | Ninguna |
| T010 · Inventario | Preparar asignaciones iniciales explícitas y reversión. | Developer | PENDIENTE | Preflight antes de activación. Inventario autorizado sin asignaciones automáticas globales. | Inventario y rollback verificables → PO. | Confirmar asignaciones iniciales por compañía |
| T005 · Alta/edición | Ajustar selector opcional, confirmación y estados de interfaz. | Developer | PENDIENTE | T004 y contrato API. Solo cuentas móviles elegibles. | Build y candidata UI → T006. | Ninguna |
| T011 · Autorización y dominio | Verificar permiso, revocación, aislamiento, desvinculación y cambios mixtos. | Developer | PENDIENTE | T004 y fixtures sintéticos con rollback. | Smoke técnico en DEV_REPORT → T006. | Ninguna |
| T012/T013 · Cliente móvil | Verificar resolución por compañía e integrar selección y renovación móvil. | Developer | PENDIENTE | T003 y acceso autorizado al proyecto móvil. | Entrega versionada del cliente → T006. | Proporcionar vía autorizada al proyecto móvil si falta |
| T006 · Candidata | Compilar y preparar candidata DEV con preflight y reversión. | Developer | PENDIENTE | T003–T005, T010–T013 y asignaciones autorizadas. | Build, versión y smoke → Tester. | Confirmar inventario antes de activar |
| T007 · QA L3 | Ejecutar SC-001 a SC-009 de forma independiente. | Tester | BLOQUEADO | Candidata T006, fichas ejecutables, dos compañías sintéticas y limpieza selectiva. | TEST_REPORT y QA_COVERAGE → Coordinator. | Ninguna adicional al preparar entorno |
| T008 · Conciliación | Conciliar dictámenes y solicitar decisión de cierre. | Coordinator | PENDIENTE | T007 concluida y evidencia completa. | Reportes → PO. | Orden expresa de cierre |

**Orden de seguimiento:** Developer, prepara T003 y T004 con autorización efectiva de pantalla y validación de campos; entrega cambios y evidencia en DEV_REPORT para T011. El despacho de implementación queda para el siguiente ciclo.

## Historial

- T001/T002: modelo y candidata inicial documentados en el seguimiento anterior.
- T009: preflight de solo lectura identificó la pantalla RUTTO/Operadores y sus relaciones de rol en DEV. El identificador numérico no se fija en código.
- CLARIFY: el PO confirmó permiso de pantalla para vincular/desvincular únicamente. PLAN, TASK y ANALYZE reconciliados. El smoke anterior no acredita esta nueva autorización. No se inició implementación en este ciclo.

## Supervisión programada

2026-12-26 · Tarea existente actualizada a SPEC010, activa cada 10 minutos. Referencia `e2d0a1af-04e5-4ce9-b22b-48c7bf75cf24`. Se verificaron nombre, estado y frecuencia guardados. Tribu `01a27d0c-061d-7821-95ad-da3813242a13` recibió la orden del PO de continuar con desarrollo, turno `01a2b446-2238-77d2-a66b-e91837c15eda` activo al verificar. Inicio y entrega del Developer pendientes de confirmar. No se duplicó la orden.

- 2026-12-26 21:39 UTC · Tribu turno `01a2b446-2238-77d2-a66b-e91837c15eda` activo tras orden del PO. Tabla y orden T003/T004 válidas para la última publicación `01a2b437-9393-7c82-805d-9cb37a694be3`. Asignación solicitada, inicio del Developer y resultado NO VERIFICADOS. Colas y ejecutores independientes sin referencia confirmada. No se duplicó el despacho. Próxima comprobación al terminar el turno y revisión de DEV_REPORT. Telegram no requerido, sin bloqueo exclusivo nuevo del PO.
