# Registro de coordinación · SDD SPEC010

Corte 2026-12-26 America/Mexico_City. Revisión cruzada de solo lectura de spec.md, plan.md, tasks.md y Constitución, después de CLARIFY, PLAN y TASK. El registro de coordinación conserva el resultado. El analysis.md del SPEC corresponde al análisis anterior.

## Specification Analysis Report

| ID | Categoría | Severidad | Ubicación | Hallazgo | Acción recomendada |
|---|---|---|---|---|---|
| S1 | Autorización | HIGH | SPEC FR-003/006/011, plan fase 3, parche API anterior | La candidata anterior exige Administrador y no acredita autorización exclusiva de vínculo por pantalla. | T003/T004/T005/T011: resolver permiso efectivo y comprobar cada campo en solicitudes mixtas. |
| S2 | Activación | HIGH | plan dependencias, T010/T013 | El preflight no constituye autorización de asignaciones iniciales. Falta validar acceso a la fuente móvil para completar integración. | Inventariar, obtener asignaciones autorizadas y verificar entrega móvil antes de activar. |
| M1 | Terminología | MEDIUM | FR-005, contrato catalog-api.md | La regla usa userId y el contrato operatorUserId. | Usar operatorUserId en el contrato de implementación y verificar omisión/desvinculación. |
| M2 | Evidencia | MEDIUM | acceptance-matrix.md, quickstart.md | Los criterios tienen escenarios y pasos generales. Falta concretar por caso versión, preparación/reinicio y evidencia a registrar antes de habilitar QA. | Completar la ficha ejecutable por criterio con T011/T007. |

## Cobertura de diseño

| Requisito | Tareas | Nota |
|---|---|---|
| FR-001 | T003, T012, T013 | Sesión y renovación |
| FR-002 | T003, T004, T012 | Contexto validado |
| FR-003 | T003, T004, T011 | Permiso de pantalla |
| FR-004 | T004, T005, T011 | Elegibilidad y unicidad |
| FR-005 | T004, T005, T011 | Edición explícita |
| FR-006 | T004, T011 | Transacción |
| FR-007 | T004, T005, T006 | API y procedimientos |
| FR-008 | T012, T013 | Acceso móvil |
| FR-009 | T004, T011 | Desvincular conserva membresía |
| FR-010 | T003, T004, T011 | Revalidación |
| FR-011 | T004, T011 | Solicitudes mixtas |
| SC-001 | T003, T013, T007 | Selección |
| SC-002 | T003, T004, T007 | Aislamiento y revocación |
| SC-003 | T004, T005, T007 | Selector |
| SC-004 | T004, T011, T007 | Concurrencia y vínculo |
| SC-005 | T012, T013, T007 | Jornada móvil |
| SC-006 | T006, T007 | Regresión |
| SC-007 | T003, T004, T011, T007 | Permiso y revocación |
| SC-008 | T004, T011, T007 | Membresía intacta |
| SC-009 | T004, T011, T007 | Cambios mixtos denegados |

20 requisitos/criterios con tareas de diseño asociadas de 20 (100%). 13 tareas. Un hallazgo de ambigüedad de terminología, cero duplicaciones materiales, cero conflictos críticos identificados. La cobertura de diseño no acredita ejecución.

## Constitución y límites

L3 por identidad, autorización y persistencia. El diseño conserva la autoridad de procedimientos versionados, aislamiento en servidor, preflight y reversión selectiva. La candidata histórica no acredita la nueva autorización. No promover a QA ni activar hasta resolver S1 y las condiciones de S2. No se modificó código de aplicación ni se aplicaron migraciones en este ciclo SDD.

## Siguiente acción

Developer T003/T004, adaptar autorización de sesión y vínculo al permiso efectivo de pantalla, mantener permisos independientes para otros campos y verificar con T011. Conservar evidencia en DEV_REPORT. Tester ejecutará su propia matriz tras candidata verificable. Sin despliegue ni cierre.
