# Informe de QA independiente · SPEC 01

**Productor** Tester de Tribu 01

**Fecha** 2026-12-09 · America/Mexico_City

**Dictamen vigente** PASS para QA-01 a QA-05 en la base DEV aislada. El DEV compartido se verificó por catálogo.

## Entorno y candidata

Consulta ejecutada desde macOS ARM64 con pytds a `127.0.0.1:1433`. La sesión confirmó que `DB_NAME()` coincide con SECRET, `ProductVersion` devolvió `12.0.2000.8` y `EngineEdition` devolvió `5`.

El esquema y sus siete tablas tienen la propiedad extendida `RUTTO.MigrationOwner = 001_rutto_schema`. Se cotejó la estructura con el [contrato](../../specs/001-tablas-multicompania/contracts/schema.md) y los scripts locales, cuyos SHA-256 se registran para reproducibilidad. La propiedad de catálogo identifica la migración, pero no acredita el hash exacto ejecutado.

| Script | SHA-256 local |
| --- | --- |
| [Creación](../../db/migrations/001_rutto_schema.up.sql) | `0136280453a2110681608c89c80f7699f6a1ddad9a5e9d32d5277793689d9519` |
| [Reversión](../../db/migrations/001_rutto_schema.down.sql) | `cd420deb2024144c62b6b2eec9326142c187771e81616c36e28718c8933bae5f` |

## Ejecución y evidencia

1. Consulté `sys.tables`, `sys.columns` y `sys.types`. Aparecieron las siete tablas previstas, las columnas del modelo y los siete identificadores propios como `bigint IDENTITY NOT NULL`. Las siete columnas `CompanyId` son `uniqueidentifier NOT NULL`.
2. Crucé `sys.foreign_keys` y `sys.foreign_key_columns` con las columnas de ambos extremos. Vi las siete FK de compañía a `security.GeneralCompanies.Id`, la FK de cuenta a `security.Users.Id` y las ocho FK operativas previstas. Las 16 FK están habilitadas, son confiables y tienen `NO ACTION` en actualización y eliminación. Origen y destino de ruta tienen restricciones separadas.
3. Consulté `sys.indexes` y `sys.index_columns`. Vi las siete PK de RUTTO, las PK de las dos tablas de seguridad referenciadas y el índice único activo `UX_Operador_Company_User` con columnas en orden `CompanyId, UserId` y filtro `[UserId] IS NOT NULL`. La columna `UserId` admite NULL.
4. Verifiqué que `EventoJornada.JornadaId` es obligatorio y que `ViajeId`, `Latitud` y `Longitud` admiten NULL. La FK de viaje incluye `CompanyId, JornadaId, ViajeId` en ambos extremos.
5. Consulté `sys.extended_properties` y confirmé las ocho marcas de migración. El inventario observado acredita presencia actual de objetos, sin evidencia anterior y posterior a una reversión.

La ejecución se limitó a consultas de catálogo y propiedades de sesión. La parte funcional requiere una base aislada con compañías, cuentas y filas sintéticas, y una ejecución independiente de la [matriz](../../specs/001-tablas-multicompania/quickstart.md).

## Entorno alternativo

La imagen pública de Azure SQL Database para desarrollo, en vista previa, está disponible para ARM64. `docker image inspect` confirmó el artefacto local `linux/arm64` con digest de repositorio `sha256:8323f47dad34124f391413c3c3182ca89da5632888df6cfb5326574026599c57`. Un contenedor nuevo y desechable de RUTTO, con puerto de loopback propio, almacenamiento propio y credencial sintética independiente, permitiría evaluar la matriz si se acredita primero el acceso a una base vacía y el contrato mínimo de seguridad. En el momento de la revisión de catálogo quedaba pendiente la comprobación de arranque. [Microsoft Learn · Azure SQL Database container](https://learn.microsoft.com/en-us/azure/azure-sql/database/azure-sql-database-container-quickstart?view=azuresql)

La credencial actual de DEV recibió SQL 18456 en `master`. Desde DEV las consultas de `CREATE ANY DATABASE` y `CREATE DATABASE` devolvieron `0`. La vía en esa instancia requiere una base aislada ya aprovisionada con acceso propio.

## Ejecución funcional independiente en DEV aislado

Preflight propio de Tester desde macOS con pytds a `127.0.0.1:50299`. La sesión administrativa confirmó `EngineEdition = 5`, ausencia inicial de `qa_spec001_rutto` y, tras crear esa base, `DB_NAME() = qa_spec001_rutto`. La instancia se preparó para RUTTO con el artefacto ARM64 del digest indicado antes. Verifiqué los SHA-256 de ambos scripts de la tabla antes de ejecutarlos. Las únicas filas de seguridad eran dos compañías y dos cuentas con GUID sintéticos, generadas en la base de Tester.

| Caso | Ejecución y resultado |
| --- | --- |
| QA-01 | Apliqué la migración en la base aislada y creé filas en las siete tablas para dos compañías. En el retest, cada inserción con compañía inexistente recibió SQL 547 de la FK `*_Company` correspondiente. Para `Viaje`, deshabilité dentro de la transacción de prueba sus dos FK operativas, porque un identificador de compañía inexistente también invalida ambos vínculos obligatorios. El rollback restauró las dos FK, comprobadas en la poscondición. |
| QA-02 | Comprobé ocho rechazos SQL 547 por la FK esperada mediante actualizaciones separadas de origen/destino, operador/unidad, jornada/ruta y jornada/viaje del evento. En la primera corrida, el viaje usado para comprobar el vínculo a jornada tenía un evento que lo referenciaba y el rechazo llegó por esa dependencia entrante. Corregí el fixture para usar otro viaje sin evento y repetí QA-01 y QA-02. Las ocho referencias quedaron comprobadas. |
| QA-03 | Confirmé operador sin cuenta y vínculo posterior. La inserción y la actualización rechazaron la cuenta inexistente con SQL 547 y el duplicado en la misma compañía con SQL 2601. La misma cuenta se aceptó en dos compañías mediante inserción y mediante actualización. |
| QA-04 | Se aceptaron un evento sin viaje ni coordenadas y otro con viaje de su jornada. SQL 547 rechazó la jornada inexistente, el viaje de otra jornada y el viaje de otra compañía. SQL 515 rechazó una jornada nula. |
| QA-05 | Inyecté SQL 51999 tras crear la primera tabla, en una copia del script en memoria. Confirmé ausencia del esquema y transacción cerrada tras el fallo. Apliqué el original, verifiqué que el segundo intento devolvió SQL 51005 y comprobé que la reversión con una fila sintética devolvió SQL 51012 y conservó esa fila y el inventario. Eliminé esa fila de prueba, revertí y reapliqué. El inventario y los registros sintéticos de `security` coincidieron antes del fallo y después del fallo, la reversión y la reaplicación. |

Cada caso de datos se revirtió. La poscondición del retest mostró las siete tablas operativas vacías y las 16 FK habilitadas y confiables. La base de QA aislada quedó disponible para conciliar la evidencia y retirar el contenedor. La ejecución funcional se efectuó íntegramente en esa base. En DEV compartido se conserva el alcance de lectura de catálogo del primer corte.
