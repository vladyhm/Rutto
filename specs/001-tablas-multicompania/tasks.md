# Tareas · SPEC 01

## Preparación

- [x] T001 [P] Coordinator confirma la regla cuenta–operador de FR-004 en `specs/001-tablas-multicompania/spec.md`.
- [x] T002 [P] Coordinator verifica alcance de acceso, identidad, permisos y claves candidatas del destino DEV según `specs/001-tablas-multicompania/research.md` y registra evidencia en `handoffs/01/CURRENT_TASK.md`.

## Fundamentos

- [x] T003 Coordinator fija tipos, nulabilidad, claves y matriz con T001 y T002 resueltas en `specs/001-tablas-multicompania/data-model.md` y `specs/001-tablas-multicompania/quickstart.md`. Registrar aprobación del diseño y destino en `handoffs/01/CURRENT_TASK.md`.

## US1 · Operación por compañía

Prueba independiente QA-01 y QA-02, con operaciones de dos compañías y cruces deliberados.

- [x] T004 [US1] Developer crea la migración transaccional con guardas de destino y colisiones, siete tablas, FK de compañía y relaciones de FR-001, FR-002 y FR-003 en `db/migrations/001_rutto_schema.up.sql`.

## US2 · Vínculo de operador

Prueba independiente QA-03, con cuenta opcional, existente, inexistente y duplicada dentro de una compañía.

- [x] T005 [US2] Developer implementa el vínculo opcional por ID y la cardinalidad aprobada de FR-004 en `db/migrations/001_rutto_schema.up.sql`.

## US3 · Eventos de jornada

Prueba independiente QA-04, con eventos sin viaje y con viajes propios o de otra jornada.

- [x] T006 [US3] Developer implementa la referencia obligatoria a jornada y la referencia opcional a viaje de la misma jornada y compañía de FR-005 en `db/migrations/001_rutto_schema.up.sql`.

## Verificación y entrega

- [x] T007 Developer implementa reversión transaccional de FR-006 en orden inverso y con comprobación de objetos, datos y dependencias en `db/migrations/001_rutto_schema.down.sql`.
- [x] T008 Developer ejecuta QA-01 a QA-05 como verificación técnica y registra versión, resultados y límites en `handoffs/01/DEV_REPORT.md`.
- [x] T009 Tester registra preflight propio y ejecuta QA-01 a QA-05 contra la candidata autorizada. Registra dictámenes por caso en `handoffs/01/TEST_REPORT.md` y `handoffs/01/QA_COVERAGE.md`.
- [x] T010 Coordinator concilia resultados, verifica SC-001 a SC-005 y registra la decisión formal del PO en `handoffs/01/CURRENT_TASK.md`.

## Dependencias y orden de entrega

T001 y T002 pueden avanzar en paralelo. T003 depende de ambas. T004 → T005 → T006 comparten el archivo de migración y se integran en orden. T007 espera el esquema definitivo. T008 → T009 → T010. US1 es el primer incremento interno, con las tres historias requeridas para la entrega.
