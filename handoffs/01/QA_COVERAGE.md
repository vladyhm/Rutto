# Cobertura de QA · SPEC 01

**Productor** Tester de Tribu 01

**Fecha** 2026-12-09 · America/Mexico_City

**Evidencia** [Informe de QA independiente](TEST_REPORT.md) · [Matriz](../../specs/001-tablas-multicompania/quickstart.md)

## Primer corte · catálogo de DEV compartido

| Caso | Criterio | Dictamen | Evidencia de catálogo y trabajo pendiente en ese corte |
| --- | --- | --- | --- |
| QA-01 | SC-001 | PARTIAL | Siete tablas, columnas previstas y siete FK obligatorias de compañía. Falta aplicación limpia y comprobar filas de dos compañías sintéticas y rechazo por compañía inexistente en cada tabla. |
| QA-02 | SC-002 | PARTIAL | Ocho FK operativas con columna de compañía y extremos correctos, incluidas ambas ubicaciones de ruta. Falta probar el rechazo de cada vínculo cruzado por la restricción esperada. |
| QA-03 | SC-003 | PARTIAL | Vínculo nullable a la PK de cuenta e índice único filtrado por compañía y cuenta. Falta comprobar vínculo posterior, cuenta inexistente, duplicado dentro de una compañía y reutilización en otra mediante inserción y actualización. |
| QA-04 | SC-004 | PARTIAL | Jornada obligatoria, viaje y coordenadas opcionales, FK de viaje restringida por compañía y jornada. Falta ejecutar las combinaciones válidas y rechazar jornada inexistente, viaje de otra jornada y viaje de otra compañía. |
| QA-05 | SC-005 | BLOCKED | La base actual muestra marcas de propiedad y ambos objetos compartidos. Falta ejecutar fallo parcial, segundo intento, negativa de reversión con datos, reversión y reaplicación en un DEV aislado, con comparación pre/post de metadatos y sentinelas sintéticos. |

## Dictamen vigente · ejecución independiente en DEV aislado

| Caso | Criterio | Dictamen | Evidencia funcional |
| --- | --- | --- | --- |
| QA-01 | SC-001 | PASS | Aplicación limpia, siete tablas con filas válidas de dos compañías sintéticas y siete rechazos de compañía inexistente, cada uno por su FK, tras el retest. |
| QA-02 | SC-002 | PASS | Ocho enlaces cruzados rechazados por las ocho FK previstas tras corregir el fixture de viaje del primer intento. |
| QA-03 | SC-003 | PASS | Alta sin cuenta, vínculo posterior, cuenta inexistente, duplicado dentro de compañía y reutilización en otra. Inserción y actualización ejercitadas. |
| QA-04 | SC-004 | PASS | Evento sin viaje ni coordenadas, evento con viaje de su jornada, jornada nula o inexistente y viajes de otra jornada o compañía. |
| QA-05 | SC-005 | PASS | Fallo parcial, segundo intento, negativa de reversión con datos, reversión y reaplicación. Coincidieron los objetos y registros sintéticos compartidos en las comparaciones. |
