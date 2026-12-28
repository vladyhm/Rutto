# Seguimiento — SPEC010

Estado formal IN_DEVELOPMENT · Nivel L3 · Corte 2026-12-26 America/Mexico_City  
Autorización PO de desarrollo del vínculo mediante permiso de pantalla. Candidata local con verificación técnica. Sin publicación ni migración persistente.  
Fuentes [SPEC](../../specs/010-vinculo-operador-usuario/spec.md), [Plan](../../specs/010-vinculo-operador-usuario/plan.md), [Tasks](../../specs/010-vinculo-operador-usuario/tasks.md), [Developer](DEV_REPORT.md), [QA](QA_COVERAGE.md).

| Referencia | Siguiente acción | Responsable | Estado del trabajo | Dependencia y condición de salida | Evidencia y siguiente responsable | Acción manual del Product Owner |
|---|---|---|---|---|---|---|
| T010 · Asignaciones iniciales | Confirmar inventario de acceso por compañía antes de activar. | PO (Vladimir) | BLOQUEADO · preflight disponible | Asignaciones explícitas de RUTTO y RUTTOAPP aprobadas. No habilitar globalmente. | Inventario 010 y DEV_REPORT → Developer tras confirmación. | Confirmar asignaciones autorizadas por compañía sin credenciales. |
| T013 · Cliente móvil | Integrar selección y renovación de compañía en RUTTOAPP. | Developer | BLOQUEADO · acceso al proyecto pendiente | Vía autorizada al código móvil y candidata del cliente. | MOBILE_INTEGRATION → Developer al disponer del proyecto. | Proporcionar vía autorizada al proyecto móvil. |
| T006 · Candidata integrada | Reunir API, SQL y clientes, validar preflight y preparar reversión. | Developer | PARCIAL · builds y smoke local correctos | T010 y T013. Activación coordinada DEV con inventario aprobado. | DEV_REPORT → Tester al entregar candidata verificable. | Ninguna adicional tras T010/T013. |
| T007 · QA L3 | Ejecutar SC-001 a SC-009 con dos compañías sintéticas. | Tester | BLOQUEADO · sin candidata integrada | T006, entorno aislado, cuentas y limpieza selectiva. | TEST_REPORT y QA_COVERAGE → Coordinator. | Ninguna adicional al preparar entorno. |
| T008 · Conciliación | Conciliar dictámenes y solicitar decisión de cierre. | Coordinator | PENDIENTE | T007 y evidencia completa. | Reportes → PO (Vladimir). | Orden expresa de cierre al concluir. |

Orden: PO (Vladimir), confirma las asignaciones iniciales autorizadas por compañía para T010. Evidencia esperada: inventario aprobado sin credenciales. Developer prepara la activación con ese inventario cuando esté disponible el cliente móvil.

## Historial

- T003/T004/T005/T011/T012: candidata local y verificaciones técnicas documentadas en DEV_REPORT. Sin QA independiente.
- T009 y base de migración conservadas. No se aplicaron cambios persistentes en DB. Los smoke sintéticos se revirtieron y se comprobó la restauración de definiciones.
- El parche anterior al permiso de pantalla queda como histórico. El nuevo parche y hashes de baseline están en api/.

- 2026-12-26 21:49 UTC · Tabla publicada en `01a2b446-2238-77d2-a66b-e91837c15eda` omitió responsable de proporcionar acceso móvil para T013 y su intervención no figuraba en el pie. TABLA/ORDEN INVÁLIDAS para seguimiento global. Corrección SOLICITADA en Tribu turno `01a2b455-66f5-7cd3-9ad6-0dc1b327e245`, inicio de Coordinator confirmado por acuse. Preparación independiente T006 en revisión; resultado PENDIENTE. Verificar tabla corregida, entrega y despacho si queda trabajo listo. T010 requiere confirmación PO de asignaciones. QA T007 bloqueado hasta candidata integrada. Telegram no requerido por cambio material del bloqueo.
