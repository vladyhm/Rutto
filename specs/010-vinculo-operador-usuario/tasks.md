# Tareas SPEC010

API y SQL están activos en DEV. La integración móvil y QA global siguen pendientes. Ver handoffs/10/DEV_DEPLOY_RECEIPT.json y reportes.

## Fase 1 · Preparación

- [x] T001 Coordinator. Registrar decisiones de modelo y vínculo en specs/010-vinculo-operador-usuario/spec.md y modelo-er-propuesta.md.

## Fase 2 · Base compartida

- [x] T002 Developer. Preparar candidata de migración y rollback en db/migrations/003_rutto_user_company_applications.up.sql y .down.sql. Evidencia anterior limitada al modelo inicial.
- [x] T009 Coordinator. Identificar la fuente de permiso y la clave de pantalla en DEV mediante db/preflight/011_rutto_operator_screen_permission.sql. Evidencia de solo lectura en handoffs/10/SDD_PREFLIGHT.md. La revocación funcional se verifica en T011.

## Fase 3 · US1 · Seleccionar compañía

Objetivo independiente: una o varias compañías autorizadas producen sesiones correctas.

- [x] T003 [US1] Developer. Revisar selección y renovación en handoffs/10/api/SPEC010-api.patch y RuttoWeb/src/app/core/auth/ para admitir el permiso de pantalla sin ampliar otros accesos. Depende de T009.
- [x] T010 [P] Developer. Preparar inventario y asignaciones iniciales explícitas en db/preflight/010_rutto_company_membership_inventory.sql y db/migrations/; validar rollback y evitar bloqueo de sesiones. Inventario autorizado y aplicado en DEV, con acceso administrativo existente preservado. Evidencia en DEV_DEPLOY_RECEIPT.json.

## Fase 4 · US2 · Vincular desde Operadores y Unidades

Objetivo independiente: alta y edición permiten vincular o desvincular cuentas elegibles.

- [x] T004 [US2] Developer. Ajustar autorización de pantalla, permisos por campo en solicitudes mixtas y validación transaccional en db/procedures/rutto/multiempresa/010_access.sql y 011_operator_accounts.sql. Depende de T009.
- [x] T005 [US2] Developer. Ajustar selector, confirmaciones y estados en RuttoWeb/src/app/features/catalogs/operators-units/ y contrato API en handoffs/10/api/SPEC010-api.patch. Depende de T004.
- [x] T011 [US2] Developer. Verificar permiso concedido, revocado y ajeno, cuenta asignada, cambios mixtos no autorizados y desvinculación sin revocar membresía en handoffs/10/sql-screen-permission-smoke-rollback.sql.

## Fase 5 · US3 · Jornada móvil

Objetivo independiente: el mismo usuario consulta solo el operador de la compañía elegida.

- [x] T012 [US3] Developer. Verificar resolución por compañía en db/procedures/rutto/multiempresa/010_access.sql y contrato móvil de handoffs/10/api/SPEC010-api.patch. Depende de T003.
- [ ] T013 [P] [US3] Developer. Integrar selección y renovación en el cliente RUTTOAPP por la vía autorizada de su proyecto; registrar entrega en handoffs/10/DEV_REPORT.md. Depende de acceso a ese proyecto.

## Fase 6 · Verificación y conciliación

- [ ] T006 Developer. Compilar, ejecutar smoke sintético con rollback y preparar candidata DEV coordinada en handoffs/10/DEV_REPORT.md. Depende de T003–T005, T010–T013.
- [ ] T007 Tester. Ejecutar SC-001 a SC-009 de handoffs/10/QA_COVERAGE.md con dos compañías sintéticas y limpieza selectiva. Depende de T006.
- [ ] T008 Coordinator. Conciliar handoffs/10/DEV_REPORT.md, TEST_REPORT.md y QA_COVERAGE.md y solicitar decisión de cierre al PO. Depende de T007.

## Dependencias

T009 está concluida y precede T003, T004 y T010. T004 precede T005 y T011. T003 precede T012 y T013. T010 prepara el inventario antes de activar. T006 reúne la candidata; T007 y T008 dependen de su evidencia.

T003, T004 y T010 pueden avanzar en paralelo después de T009 si se separan los archivos de autenticación, autorización e inventario. Los cambios del parche API se integran al final para evitar conflictos. T013 puede avanzar con el contrato acordado y acceso al proyecto móvil.

La entrega mínima funcional es US2 sobre una compañía autorizada con permiso de pantalla. La activación multiempresa exige también US1 y US3.
