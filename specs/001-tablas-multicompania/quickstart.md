# Matriz DEV y QA independiente

Preparar dos compañías, cuentas y registros sintéticos identificables en el destino autorizado. Cada caso de datos parte de fixtures válidos y usa una transacción independiente o recrea los fixtures. Revertir la prueba al terminar. Probar el DDL y su reversión en una instancia DEV aislada o desechable con el contrato de seguridad verificado. Guardar versión de la candidata, operación, resultado esperado, resultado obtenido y evidencia saneada.

| Caso | Criterio | Ejecución y resultado esperado |
| --- | --- | --- |
| QA-01 | SC-001 | Aplicar la migración limpia. Revisar las siete tablas, columnas y FK de compañía. Insertar filas válidas de ambas compañías y rechazar por separado una compañía inexistente por tabla. |
| QA-02 | SC-002 | Sustituir por separado cada referencia operativa del contrato por un ID de la otra compañía. Cada operación debe fallar con la FK esperada. |
| QA-03 | SC-003 | Crear operador sin cuenta, vincular cuenta existente y probar ID inexistente y cuenta ya vinculada a otro operador de la misma compañía. Aceptar la misma cuenta en otra compañía con un operador de esa compañía. Verificar tanto inserción como actualización. |
| QA-04 | SC-004 | Aceptar evento sin viaje ni coordenadas y evento con viaje de su jornada. Rechazar evento con jornada inexistente, viaje de otra jornada y viaje de otra compañía. |
| QA-05 | SC-005 | Capturar inventario y fixtures de seguridad. Forzar fallo tras el primer DDL en una copia de prueba y verificar rollback total. Aplicar, comprobar segundo intento seguro, ensayar negativa a revertir con datos, limpiar los fixtures RUTTO de la prueba, revertir y reaplicar. Comparar objetos y fixtures compartidos en cada tramo. |

## Ejecución de la migración

El cliente abre la base DEV de SECRET en modo autocommit y confirma que `DB_NAME()` coincida con el destino esperado. En un mismo lote antepone `DECLARE @ExpectedDatabase sysname = <parámetro enlazado>;` al contenido del script SQL. El nombre de la base se pasa como parámetro del cliente y se conserva fuera de archivos y logs. Cada script controla su propia transacción. Verificar las siete tablas y las 16 FK en el catálogo después de aplicar el alta.
