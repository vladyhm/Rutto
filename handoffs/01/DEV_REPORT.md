# Informe técnico · SPEC 01

**Responsable** Developer de Tribu 01

**Fecha** 2026-12-09, America/Mexico_City

**Resultado** T004–T008 verificados técnicamente. La validación de datos y reversión se ejecutó en una base aislada con fixtures sintéticos. El catálogo de la candidata aplicada se verificó en la base DEV compartida.

## Candidata

| Script | SHA-256 |
| --- | --- |
| [Alta](../../db/migrations/001_rutto_schema.up.sql) | `0136280453a2110681608c89c80f7699f6a1ddad9a5e9d32d5277793689d9519` |
| [Reversión](../../db/migrations/001_rutto_schema.down.sql) | `cd420deb2024144c62b6b2eec9326142c187771e81616c36e28718c8933bae5f` |

Los dos scripts comparan la variable `@ExpectedDatabase` enlazada por el cliente en el mismo lote con `DB_NAME()`. Coordinator realizó el alta de la candidata en DEV. Developer ejecutó la verificación con pytds desde macOS.

## Catálogo de DEV compartida

Consulta de solo lectura en `tcp:127.0.0.1,1433`. La base efectiva coincidió con SECRET. El catálogo devolvió siete tablas RUTTO con marca de la migración 001 y exactamente 16 FK activas, confiables y sin cascadas. Las 16 coincidieron con los destinos, columnas y orden del contrato, incluidas las siete FK de compañía. El índice `UX_Operador_Company_User` estaba activo y era único sobre `(CompanyId, UserId)`, con filtro `UserId IS NOT NULL`. Se confirmaron el tipo y nulabilidad de compañía, cuenta, jornada y viaje de evento, y coordenadas de evento.

## Smoke técnico en DEV aislada

Instancia descartable `rutto-spec001-qa`, `tcp:127.0.0.1,50299`, base propia `dev_smoke_rutto`, EngineEdition 5, versión 12.0.2000.8. Se reprodujeron las PK necesarias de las dos tablas compartidas de seguridad. Los fixtures consistieron en dos compañías, una cuenta y registros operativos identificables como sintéticos.

| Caso | Resultado técnico | Evidencia observada |
| --- | --- | --- |
| QA-01 / SC-001 | PASS | Se aplicó el alta limpia y se crearon registros de ambas compañías en las siete tablas. La compañía inexistente produjo siete rechazos 547. En tres tablas raíz se comprobó el nombre de la FK de compañía en el error. En las cuatro tablas con otras FK compuestas basta una de las restricciones aplicables para rechazar la fila. El catálogo de DEV compartida confirmó por separado las siete FK directas. |
| QA-02 / SC-002 | PASS | Ocho cruces independientes produjeron 547 con la FK operativa esperada. Origen y destino de ruta se probaron por separado. |
| QA-03 / SC-003 | PASS | Operador sin cuenta, actualización a cuenta existente y uso de la misma cuenta en otra compañía aceptados. En inserción y actualización, cuenta inexistente produjo 547 y duplicado por compañía produjo 2601. |
| QA-04 / SC-004 | PASS | Evento con viaje propio y evento sin viaje ni coordenadas aceptados. Jornada inexistente, viaje de otra jornada y viaje de otra compañía produjeron 547 con la FK esperada. |
| QA-05 / SC-005 | PASS | Base incorrecta rechazada con 51000. Fallo 51999 inyectado tras crear Operador en una copia del lote revirtió esquema y tabla. Segundo alta rechazado con 51005. Reversión rechazada con datos (51012) y con una vista dependiente (51014). Tras retirar ambos fixtures, la reversión eliminó las siete tablas y el esquema que creó el alta. La reaplicación y una segunda reversión conservaron un esquema RUTTO preexistente. El inventario y los IDs sintéticos de seguridad coincidieron con la línea base en los tramos comprobados. |

Los fixtures operativos fueron revertidos o retirados y la base descartable quedó con el esquema RUTTO vacío y los fixtures sintéticos de seguridad. Se conservó el contenedor para Tester. Los primeros intentos del arnés requirieron corregir la lectura de múltiples resultados y reanudar explícitamente la base propia tras un 1801 de creación. La corrida completa posterior terminó con código 0. No se ejecutó escritura ni reversión en DEV compartida durante esta verificación. El dictamen independiente queda a cargo de Tester.
