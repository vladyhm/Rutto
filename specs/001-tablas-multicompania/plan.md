# Plan · SPEC 01

**Nivel** L3 · **Estado** diseño provisional  
**Fuente** [SPEC 01](spec.md) · **Destino** base DEV indicada por el PO en SECRET

## Contexto técnico

Migración de esquema SQL. T-SQL es la hipótesis de trabajo por el destino local documentado. Confirmar motor, herramienta cliente, base efectiva, permisos, objetos existentes y claves compartidas antes de fijar el DDL. API y UI quedan fuera del alcance del SPEC.

## Fase 0 · Preflight

El preflight en DEV confirmó que `security.GeneralCompanies.Id` y `security.Users.Id` son PK `uniqueidentifier NOT NULL`. `RUTTO.CompanyId` referencia la primera clave y el vínculo opcional de Operador referencia la segunda. Un índice único filtrado sobre compañía y cuenta preserva la cardinalidad acordada.

## Fase 1 · Diseño

- Crear las siete tablas en orden de dependencias según el [modelo de datos](data-model.md). Las FK se detallan en el [contrato de esquema](contracts/schema.md).
- Preparar `db/migrations/001_rutto_schema.up.sql` y `db/migrations/001_rutto_schema.down.sql`. Aplicación transaccional con comprobación de destino y colisiones. Ante error, revertir la transacción y propagar el fallo.
- Revertir primero las tablas hijas. El script de reversión debe comprobar que los objetos corresponden a la migración, que estén vacíos y que no tengan dependencias externas antes de eliminarlos. Preservar el esquema RUTTO si ya existía.
- Actualizar el [runbook DEV](quickstart.md) con cliente, permisos y material sintético. Ensayar aplicación, fallo parcial, reversión y reaplicación. Comparar inventario de seguridad y fixtures sintéticos antes y después.

## Constitución y entrega

1. Coordinator concilia decisiones, metadatos, tareas y matriz. Promueve a `READY_FOR_DEV` con diseño y destino aprobados.
2. Developer implementa, ejecuta smoke y reporta en `handoffs/01/DEV_REPORT.md`.
3. Tester confirma acceso y candidata desde su entorno y ejecuta los casos de forma independiente. Registra resultados y cobertura en el handoff.
4. Coordinator concilia evidencias y el PO decide el cierre.
