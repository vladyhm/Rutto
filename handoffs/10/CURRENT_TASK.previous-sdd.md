# Seguimiento SPEC010

Estado formal IN_DEVELOPMENT · Nivel L3 por identidad, autorización y persistencia · Corte 2026-12-26 America/Mexico_City  
Autorización PO para desarrollar el modelo y vincular desde alta/edición. Candidata local; sin publicación ni migración persistente.  
Fuentes [SPEC](../../specs/010-vinculo-operador-usuario/spec.md), [Plan](../../specs/010-vinculo-operador-usuario/plan.md), [Developer](DEV_REPORT.md), [QA](QA_COVERAGE.md).

| Referencia | Siguiente acción | Responsable | Estado del trabajo | Dependencia y condición de salida | Evidencia y siguiente responsable | Acción manual del Product Owner |
|---|---|---|---|---|---|---|
| T006 · Activación DEV | Preparar asignaciones iniciales verificables y despliegue coordinado de SQL/API/Angular. | Developer | BLOQUEADO PARA ACTIVACIÓN · candidata local con build y smoke transaccional correctos | Inventario DEV: una compañía activa y cero operadores activos vinculados. Sin asignaciones autorizadas la migración bloquearía el acceso. | DEV_REPORT y scripts 003/010/011 → Developer al recibir asignaciones | Confirmar administradores y usuarios móviles sintéticos autorizados por compañía. |
| T006 · Cliente móvil | Integrar selección de compañía y renovación en RUTTOAPP cuando se disponga de su fuente y candidata. | Developer | PENDIENTE | El cliente móvil está fuera de este repositorio. Contrato documentado en DEV_REPORT. | Candidata móvil y prueba de sesiones → Tester | Proporcionar vía autorizada al proyecto móvil. |
| T007 · QA L3 | Ejecutar SC-001 a SC-006 en DEV con dos compañías sintéticas. | Tester | BLOQUEADO | Candidata integrada, fixtures y limpieza selectiva verificables. | QA_COVERAGE y TEST_REPORT → Coordinator | Ninguna adicional tras preparar entorno. |
| T008 · Conciliación | Conciliar dictamen y solicitar decisión de cierre. | Coordinator | PENDIENTE | T007 concluida con evidencia independiente. | Reportes → PO (Vladimir) | Orden expresa de cierre al concluir. |

Orden: PO (Vladimir), confirma las asignaciones iniciales autorizadas por compañía y la vía del cliente móvil; evidencia esperada, inventario aprobado sin credenciales y acceso al código móvil para integrar la selección antes de activar DEV.

## Historial

- PO aprobó continuar y vincular desde alta y edición.
- Developer entregó candidata local, builds y smoke SQL sintético con rollback. No se ejecutó QA independiente ni se publicó la candidata.
