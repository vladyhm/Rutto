# RUTTO · bloques y evidencias

| Nivel | Cuándo aplicarlo | Evidencia mínima |
|---|---|---|
| L1 | Cambio localizado, reversible y de bajo riesgo, sin permisos, datos sensibles ni persistencia material | Autoverificación Developer por criterio; `DEV_VERIFIED` |
| L2 | Función o integración acotada | Smoke Developer, preflight y QA independiente de Tester |
| L3 | Seguridad, privacidad, cambios persistentes de alto impacto, migración, arquitectura o reversión compleja | Controles y rollback explícitos, casos obligatorios y QA independiente |

Ante duda material, clasificar L3; ajustar el nivel si aparece riesgo nuevo. Mantener bloques por resultado funcional. Cada bloque identifica requisitos, Tasks, dependencias, destino aprobado, salida y evidencias. Antes de `READY_FOR_DEV`, cada criterio obligatorio tiene caso ejecutable: entorno/versión, rol/datos sintéticos, pasos, reinicio, esperado y evidencia. Antes de `IN_QA`, Tester registra su propio acuse de candidata, accesos y datos; preflight no es resultado funcional. Si hay UI, cotejar referencia aprobada en tamaños y estados relevantes. No repetir pruebas sin impacto ni eliminar criterios obligatorios sin decisión del PO.

Handoff mínimo: SPEC, nivel, origen → destino, estado y autorización, versión/entorno, criterios, evidencia, bloqueo y acción siguiente. `CURRENT_TASK.md` conserva estado vigente; `DEV_REPORT.md` y `TEST_REPORT.md` conservan productor, fecha/zona, pasos, resultado y límites; `QA_COVERAGE.md` usa `PASS`, `FAIL`, `PARTIAL`, `BLOCKED` por caso, sin promover un smoke o prueba manual. En L1 no se exige reporte Tester. Añadir `EXECUTIONS.md`, `DEFECTS.md` e `EVIDENCE_INDEX.md` cuando aporten trazabilidad. Conservar eventos, snapshots e historial sin sobrescribir evidencia.
