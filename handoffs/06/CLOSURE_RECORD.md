# SPEC06 · Registro de cierre

Fecha 2026-12-28 11:25 America/Mexico_City

El PO ordenó expresamente «cerremos el SPECT entonces» tras recibir los resultados de las pruebas independientes. Se registra el cierre formal con aceptación del riesgo residual documentado. Los dictámenes de pruebas conservan su resultado original.

## Riesgos y decisiones al cierre

- T022 permanece PARTIAL en QA L3. Idempotencia y aislamiento PASS en SQL, sin segunda identidad autenticada por HTTP. Atomicidad PASS en copia temporal y PARTIAL en el procedimiento real, sin fallo intermedio inducido en tablas compartidas.
- Alertas de error GET/Reintentar sin estímulo reversible acreditado, y orden cronológico con eventos sintéticos incompleto. 403 OMITIDA por decisión PO.
- T002 Google Routes diferido hasta despliegue Azure. No se llamó Routes desde local/DEV. Su validación posterior queda como anotación para el despliegue.
- La interfaz se verificó en candidata local; no hay publicación remota de UI acreditada.
- SEC-01 rotación confirmada por PO, sin verificación independiente del valor. ElFaroMV es un residual ajeno a SPEC06 y no se modifica aquí.

## Evidencia

[TEST_REPORT](TEST_REPORT.md) · [QA_COVERAGE](QA_COVERAGE.md) · [DEV_REPORT](DEV_REPORT.md) · [Harness T022](qa-t022/README.md) · [Evidencia de horarios](JOURNEY_TIME_EVIDENCE.md)

## Tabla vigente antes del cierre

| Referencia | Acción siguiente | Responsable | Estado del trabajo | Dependencia y condición de salida | Evidencia y siguiente responsable | Acción manual del Product Owner |
|---|---|---|---|---|---|---|
| T002 · Google Routes / Azure | Probar cálculo tras despliegue en Azure. | Developer | DIFERIDO por PO | Confirmar clave server-side, API/billing, egress, cuotas y cliente activo en Azure. Sin llamadas locales/DEV. | Candidata sin cliente activo. → Developer tras despliegue | Ninguna ahora |
| T022 · Atomicidad de confirmación | Acreditar fallo entre INSERT de Jornada y Viaje en el procedimiento real mediante mecanismo seguro, si se habilita. | Tester | PARTIAL · copia temporal PASS; rollback envolvente del SP real comprobado | Requiere método de fallo intermedio seguro y fixture con limpieza verificable en DEV. No alterar esquema compartido. | TEST_REPORT y QA_COVERAGE, harness qa-t022. → Tester tras habilitación | Decidir/proveer método seguro si se requiere prueba de fallo interno del SP real |
| T022 · Aislamiento y QA L3 restante | Completar comprobación de aislamiento HTTP con segunda identidad/tenant sintéticos y casos de eventos/alerta HTTP pendientes. | Tester | PARTIAL · aislamiento SQL PASS; idempotencia SQL PASS; 403 OMITIDA por PO | Segundo tenant y claims autenticables, eventos sintéticos y estímulo GET reversible. Sin Routes ni producción. | TEST_REPORT y QA_COVERAGE: 52003/52002 en SQL, replay Created true/false con IDs iguales y un par. → Tester al habilitar casos | Proveer solo los prerequisitos de los casos que se reanuden |
| T023 · Conciliación y cierre | Conciliar dictámenes finales y solicitar orden expresa de cierre. | Coordinator | PENDIENTE | T022 sigue PARTIAL y no hay orden de cierre. | CURRENT_TASK y reportes → PO | Orden expresa al finalizar QA |
| Residual ElFaroMV · clave ajena | Recuperar configuración anterior y restaurarla controladamente. | PO (Vladimir) | PENDIENTE · fuera de SPEC06 | No modificar sin historial verificable. | Configuración original no registrada. → Coordinator al recibir evidencia | Proporcionar historial sin secreto |

**Siguiente orden:** PO (Vladimir), provee un segundo tenant sintético con identidad autenticable y eventos de prueba, y define un método seguro para fallo intermedio y error GET si se desea completar esos casos. Evidencia esperada: identificadores no secretos, alcance y plan de limpieza selectiva. Tester reanudará solo los casos habilitados.

**Conciliación 2026-12-28:** Tester ejecutó QA SQL independiente en DEV. Idempotencia y aislamiento SQL PASS; atomicidad PASS en copia temporal y PARTIAL en SP real. Fixtures revertidos y ausencia de residuos comprobada. El harness exige ahora contexto QA explícito. El contexto histórico seleccionado coincide en la revisión actual con la única compañía elegible de la cuenta QA privada, pero los IDs no se registraron en la primera ejecución. Ver [TEST_REPORT.md](TEST_REPORT.md), [QA_COVERAGE.md](QA_COVERAGE.md) y [qa-t022](qa-t022/README.md). T022 global permanece PARTIAL.

