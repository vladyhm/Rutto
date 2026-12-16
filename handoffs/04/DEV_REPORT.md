# DEV report — SPEC 04 / Catálogos operativos RUTTO

Productor: Developer, Tribu 01. Fecha: 2026-12-12, America/Mexico_City.

## T001 · Preflight de solo lectura

| Comprobación | Resultado | Evidencia saneada |
|---|---|---|
| API DEV | PASS | Docker confirmó `mantarraya-dev-2` activo (`f19fee4ce58c`), enlace `127.0.0.1:15010 → 8080/tcp`, imagen `sha256:1cd5cd098fecf11c4d509d9d9d7e37f9aa4b9e8f36bc7257e20aa776504b8718`. GET `/swagger/index.html` HTTP 200. |
| Destino DB DEV | PASS | El endpoint y catálogo de `ConnectionStrings__DefaultConnection` coinciden con el destino DEV autorizado. `sqlcmd -K ReadOnly` autenticó con SECRET y la comparación de `DB_NAME()` contra SECRET devolvió coincidencia. |
| Esquema previo a 002 | PASS | `sys.columns`, `sys.indexes` y `sys.foreign_keys` confirmaron los cuatro catálogos y las columnas, tipos, nulabilidad, PK y claves compuestas compañía/ID esperadas según 001. Las FK de compañía apuntan a `security.GeneralCompanies.Id` y las dos FK de Ruta → Ubicación incluyen `CompanyId`. Las FK inventariadas están habilitadas y son de confianza. `Ubicacion.Activa` y los tres índices únicos por compañía/código todavía no existen. El índice filtrado de Operador por compañía/usuario está presente. |
| Duplicados para 002 | PASS | Agregación de solo lectura sobre todas las filas, incluidas inactivas donde aplica, con la collation efectiva de las columnas. Grupos duplicados por `(CompanyId, código)`: Operador 0, Unidad 0, Ruta 0. Repetir bajo los controles de concurrencia de la migración antes de crear índices. |
| SP reutilizables | PASS | `sys.procedures` y `sys.sql_modules`, con `VIEW DEFINITION` efectivo a nivel DB y esquema RUTTO. Ningún SP en el esquema RUTTO ni candidato visible para CRUD de los cuatro catálogos. Los dos resultados relacionados por texto pertenecen a autenticación Google en `security`. |
| Checkout compartido API_dev | BLOCKED | Los archivos fuente están accesibles. `git --no-optional-locks status` devolvió 128 con y sin acceso ampliado. El directorio `.git` existe, pero faltan `HEAD`, `index`, `objects` y `refs` en la ruta inspeccionada. Sin una base Git válida no se pudo determinar rama, cambios locales o conflictos. |

**Dictamen T001: PARTIAL.** Los controles API y DB pasaron. La verificación de conflictos del checkout compartido queda pendiente de restaurar su metadata Git o identificar un checkout verificable. No se ejecutaron DDL, DML, SP ni cambios al servicio. El único archivo de trabajo editado fue este reporte.

```text
$ git --no-optional-locks -C /Volumes/Proyectos/API_dev status --short --branch --untracked-files=normal
fatal: not a git repository (or any parent up to mount point /Volumes)
Stopping at filesystem boundary (GIT_DISCOVERY_ACROSS_FILESYSTEM not set).
```

Salida 128. Con `--git-dir` y `--work-tree` explícitos, Git devolvió `fatal: not a git repository: '/Volumes/Proyectos/API_dev/.git'`. No fue posible obtener cambios rastreados, sin seguimiento ni conflictos del índice. No se acreditó ausencia de conflictos. No se modificó configuración Git.

## Revalidación de Coordinator · 2026-12-12

Tras el aviso del PO de que Git ya está disponible, `git -C /Volumes/Proyectos/API_dev status --short --branch --untracked-files=normal` mostró `## main...origin/main` sin archivos modificados ni sin seguimiento. `rev-parse --show-toplevel` confirmó `/Volumes/Proyectos/API_dev`; HEAD base `a735d26 chore: incorporar codigo inicial de la API Mantarraya`. La verificación del checkout queda PASS. No se editó ni publicó API durante esta revalidación.

**Dictamen final T001: PASS**, al combinar el preflight API/DB/SP del Developer con la comprobación Git del Coordinator. La respuesta DB y el estado Git corresponden a esta fecha; repetir los controles relevantes antes de DDL/publicación.

## T004, T007–T008, T011–T012 · Fuente lista para revisión

Productor: Developer, Tribu 01. La revalidación de Coordinator cerró T001 en PASS con API_dev en `main` limpio, HEAD `a735d26`. Verifiqué esa misma base limpia antes de escribir el bloque.

### Archivos

En `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/`:

- `Program.cs` registra la definición y el selector Swagger `RAG-RUTTO`, DI del repositorio, la política bearer y el formato de error de validación de este grupo.
- `Controllers/RuttoCatalogController.cs` expone las 16 operaciones REST de Operadores, Unidades, Ubicaciones y Rutas.
- `Data/RuttoCatalogRepository.cs` invoca únicamente procedimientos almacenados para estas operaciones con Dapper y `CommandType.StoredProcedure`.
- `Models/RuttoCatalog/CatalogContracts.cs` define entradas, salidas, listas, errores y extracción del contexto autenticado.
- `RuttoCatalogBearerSecurityOperationFilter.cs` declara el requisito bearer para las operaciones de `RAG-RUTTO`.

En `db/procedures/rutto/catalogos/`:

- `00_require_administrator.sql` incorpora la verificación común de membresía, rol, elegibilidad y compañía RUTTO activa.
- `operador/catalog.sql`, `unidad/catalog.sql`, `ubicacion/catalog.sql`, `ruta/catalog.sql` contienen los tres procedimientos List, Save y Deactivate por recurso. Son 13 procedimientos contando la verificación común.

La política HTTP usa únicamente claims de JWT validado y rechaza roles no autorizados antes de MVC. SQL vuelve a verificar la membresía y la compañía; cada consulta/referencia queda acotada a esa compañía. DELETE aplica la baja lógica. PUT mantiene o reactiva el estado, y una transición activa → inactiva se tramita por DELETE. Las escrituras usan transacciones. Ubicación y Ruta comparten un bloqueo por compañía para impedir que una baja de Ubicación compita con el alta o reactivación de una Ruta que la use.

### Verificación y límites

- **Build Release PASS.** .NET SDK 9.0.321, destino net8.0. Compilé el proyecto fuente con `dotnet build /Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Mantarraya.Auth.Api.csproj -c Release --artifacts-path /private/tmp/rutto04-build --no-restore` tras una restauración satisfactoria con el caché local. Salida 0, 0 errores, 51 advertencias de nulabilidad en controladores RAG fuera del cambio. DLL `sha256:b2289f3bb3676a2a535efd15518651259d5ab6a8f577c9bb04b5e9606f72d871`.
- **Revisión estática PASS.** Verifiqué las 16 rutas, el registro Swagger, la política bearer, 13 procedimientos, uso exclusivo de StoredProcedure y ausencia de SQL CRUD inline en el repositorio y de DELETE físico en scripts. `git diff --check` salida 0; los mensajes CRLF de Git fueron advertencias de conversión futura. El estado de API_dev muestra exactamente los cinco archivos enumerados y el índice está vacío.
- **Integración (estado al cierre de revisión de fuente).** En ese punto T003 y la instalación de SP aún estaban pendientes; los resultados posteriores constan en sus apartados operativos siguientes. Para una eventual reversión, retirar primero la candidata API y los 12 SP dependientes, luego el SP común. La reversión de la migración 002 se rige por su propio guard.
- No ejecuté DDL ni procedimientos, no publiqué ni reinicié contenedores y no hice stage ni commit. No hay prueba de Swagger o CRUD en runtime para esta candidata.

## T003 · Migración 002 aplicada en DEV

Productor: Developer, Tribu 01. Fecha: 2026-12-12, America/Mexico_City.

- `db/migrations/002_rutto_catalogos.up.sql` · SHA-256 `9bc70e6b1ee78ccb3dbefcac20ade49c521995202821bee085e8dd9d9a3c2f85`.
- `db/migrations/002_rutto_catalogos.down.sql` · SHA-256 `215dc17313e0e5f2932a7793a072755e635e3c37c3cf82ab5f4b603c5d186151`.

El cliente confirmó `mantarraya-dev-2` activo (`f19fee4ce58c`), Swagger HTTP 200 y la conexión del servicio y el catálogo SQL efectivo coincidentes con SECRET. Los scripts requieren destino exacto, toman el mismo bloqueo de aplicación que 001 y sostienen bloqueos exclusivos de las cuatro tablas hasta el fin de la transacción. El up valida marcas de propiedad de 001, columnas, PK/FK, ausencia de objetos equivalentes y duplicados de los tres códigos bajo bloqueo.

| Comprobación | Resultado |
|---|---|
| Destino incorrecto, up y down | Ambos archivos completos rechazaron el destino antes de DDL con SQL 51100. |
| Guardas up | Ensayo con las guardas completas y DDL excluido. La validación de estructura, propietarios y duplicados pasó y su transacción terminó con ROLLBACK. Había 0 ubicaciones en la línea base. |
| Aplicación | Up completo en la DB DEV de SECRET, `sqlcmd` salida 0. |
| Columna y default | `RUTTO.Ubicacion.Activa bit NOT NULL`, restricción `DF_Ubicacion_Activa`, valor por defecto 1. Se verificó `WITH VALUES` en el script. La tabla permaneció con 0 filas, por lo que no hubo filas preexistentes para observar el relleno efectivo. |
| Índices | `UX_Operador_Company_Codigo`, `UX_Unidad_Company_Codigo` y `UX_Ruta_Company_Codigo` están activos, son únicos, sin filtro y tienen ordinales `CompanyId` y el respectivo código. Las marcas de propiedad 002 pasaron la verificación del down. |
| Repetición de up | Una nueva ejecución del script completo se detuvo con SQL 51104 por objetos existentes. Las postcondiciones permanecieron presentes. |
| Reversión | El ensayo de guardas del down verificó columna, default, índices, propietarios, ausencia de ubicaciones inactivas y dependencias bloqueantes. Terminó con ROLLBACK antes del DDL. El guard 51108 para ubicaciones inactivas está antes de cualquier DROP y se revisó en fuente. Quedan pendientes el caso negativo con filas inactivas y una reversión completa en un entorno de prueba autorizado. |

**T003 PASS para aplicación y postcondiciones en DEV.** Los objetos 002 quedan aplicados. Durante T003 no se ejecutó DDL de down ni se instalaron o ejecutaron los 13 SP de catálogo. No se escribieron fixtures, no se modificó API_dev y no se publicaron ni reiniciaron contenedores.

## T004/T007–T008/T011–T012 · Procedimientos DEV instalados

**Productor:** Coordinator, siguiendo el bloque de implementación de Developer. Se instaló después de revisar la fuente y de confirmar T003.

- Destino comprobado desde la conexión configurada de `mantarraya-dev-2`: red Docker `sql-dev:1433`, catálogo igual a `DB_NAME` de SECRET y autenticación correcta; secretos no impresos.
- Antes de DDL: guarda de base exacta y esquema `RUTTO` presentes; los 13 nombres esperados no existían (conteo 0).
- Aplicación: `00_require_administrator.sql` y los scripts `operador/catalog.sql`, `unidad/catalog.sql`, `ubicacion/catalog.sql`, `ruta/catalog.sql`; `sqlcmd` terminó con código 0. Los scripts usan `CREATE OR ALTER` y permanecen versionados en la carpeta `db/procedures/rutto/catalogos/`.
- Postcondición de solo lectura: base efectiva correcta, 13/13 procedimientos presentes y las 13 definiciones visibles en `sys.sql_modules`.
- No se ejecutaron procedimientos CRUD ni se insertaron datos sintéticos. No se reinició SQL ni se tocó `mantarraya-dev`/15008. El estado posterior de publicación se documenta en T015; Angular sigue pendiente.

## T015 · API DEV publicada en mantarraya-dev-2

**Productor:** Coordinator, tras revisión de fuente y DB. La fuente compartida se modificó primero; la imagen se construyó después desde el `dotnet publish` de Release.

| Elemento | Resultado |
|---|---|
| API_dev | Checkout `main` en `/Volumes/Proyectos/API_dev`; exactamente los cinco grupos de cambios revisados, sin stage ni commit y sin modificaciones concurrentes detectadas. |
| Build/publish | `dotnet publish ... -c Release --artifacts-path /private/tmp/rutto04-build --no-restore -p:UseAppHost=false`, salida 0. DLL SHA-256 `b2289f3bb3676a2a535efd15518651259d5ab6a8f577c9bb04b5e9606f72d871`. |
| Imagen | `mantarraya-rutto-dev:spec04-20261212`; image ID `sha256:0c5ca259587bb0a6f7869c45dd3a0c7e718c394e8a8ed30fdf4a17414e9f5aa6`. Contexto incluyó el árbol completo de publish y permisos legibles para el usuario `app`. |
| Candidata activa | Contenedor `mantarraya-dev-2`, ID `a26cc253580b`, `127.0.0.1:15010 → 8080`, redes `marvirtual-dev` y `rutto-api-dev-net`. Se conservaron las variables/credenciales autorizadas del contenedor previo, el proceso corre como `app` y no hay mounts. |
| Smoke Developer | Swagger UI `HTTP 200`; documento OpenAPI `RAG-RUTTO` `HTTP 200`; 16 operaciones observadas. Smoke no invocó rutas CRUD ni modificó datos. |
| Reversión | El contenedor previo se conserva detenido como `mantarraya-dev-2-rollback-spec04-20261212`, imagen `mantarraya-rutto-dev:source-beea21363357`, ID abreviado `f19fee4ce58c`. No se borró. |
| Faro | `mantarraya-dev` permaneció en ejecución, ID `a8752d469ee2`, imagen `mantarraya-dev:mac-arm64`, puerto `15008`; no se modificó ni recibió tráfico. `sql-dev` tampoco se reinició. |

**Límite:** este smoke acredita arranque y contrato Swagger, no el CRUD integrado, autorización/aislamiento con identidades sintéticas ni la web Angular. T016 requiere fixtures sintéticos antes de ejecutar operaciones de catálogo; T002 y las tareas de UI siguen pendientes.

## Frente frontend · T002, T005–T006, T009–T010, T013–T014, T017

**Productor:** Developer web, Tribu 01. Cambios limitados a `RuttoWeb/`; no se modificó API_dev ni DB.

### Archivos y decisiones

- `src/app/core/auth/auth-session.service.ts`, `auth.models.ts`, `session.guard.ts` y `features/auth/cover/login/login.component.ts`: la sesión web conserva únicamente el rol Administrador (comparación sin distinguir mayúsculas/minúsculas). Una respuesta de login sin Administrador se rechaza, se limpia la sesión, se revoca su refresh token con el endpoint existente `/api/Auth/logout` y se muestra un aviso seguro. `/principal` y las dos rutas de catálogos requieren sesión Administrador.
- `src/app/core/auth/auth-token.interceptor.ts`, `app.config.ts`: las solicitudes autenticadas adjuntan el bearer de la sesión en memoria.
- `src/app/core/catalogs/rutto-catalog-api.service.ts` y `src/app/app.routes.ts`: cliente tipado para las 16 rutas existentes de los cuatro catálogos y rutas web protegidas. La web no abre conexión a SQL ni envía autoridad de compañía.
- `features/principal/principal.component.ts|html|scss`: panel estático con los valores sintéticos del SPEC; incluye únicamente navegación funcional a los catálogos. Sus indicadores, gráfica, viajes y eventos no llaman API de negocio.
- `features/catalogs/operators-units/` y `features/catalogs/locations-routes/`: listado, filtro, alta, edición, baja lógica y reactivación según el contrato. Se usan estructuras oficiales Bootstrap de plantilla (`.modal.fade`, `.modal-dialog`, `.modal-content`) con el bundle Bootstrap existente; no hay overlay modal propio. El mapa de ubicación es ilustrativo, inerte y no incluye SDK ni solicitudes externas.
- `angular.json`, `proxy.conf.json` y `src/environments/environment.ts`: durante desarrollo las bases usan `/api` relativo y el proxy de Angular reenvía a `http://127.0.0.1:15010` (mantarraya-dev-2). La página local se sirve como `http://localhost:4301`; el host `127.0.0.1:4301` no debe usarse para la prueba de proxy.

### Verificación técnica

- **TypeScript PASS:** `./node_modules/.bin/tsc --noEmit -p tsconfig.app.json` y `./node_modules/.bin/ngc --noEmit -p tsconfig.app.json`, códigos de salida 0.
- **Build Angular PASS:** `CI=true npm run build -- --no-progress`, código 0; bundle de producción generado en `RuttoWeb/dist/angular`. El build de desarrollo sin `CI=true` había terminado en deadlock esbuild; el modo CI recomendado por el handoff de SPEC03 evitó el fallo. No se alteraron dependencias ni flags permanentes.
- **Dev server/proxy PASS:** `ng serve --port 4301` arrancó y compiló los cuatro chunks lazy. GET `http://localhost:4301/api/rutto/catalogos/operadores` sin bearer devolvió `401`, confirmando el paso por el proxy al API publicado. GET directo sin bearer a los cuatro recursos (`operadores`, `unidades`, `ubicaciones`, `rutas`) también devolvió `401`. El endpoint `/swagger/RAG-RUTTO/swagger.json` en 15010 enumera GET/POST por colección y PUT/DELETE por ID. El preflight CORS directo del API no declara allow-origin para `localhost:4301`, razón por la cual se usa el proxy local.
- El servidor Angular de verificación se detuvo al finalizar la comprobación.

### Límites pendientes

- Developer no generó capturas a 390×844 ni 1440×900 porque su sesión carece de navegador automatizable y de Administrador sintético. El CSS incluye cortes responsivos y las tablas usan `table-responsive`; la evidencia visual independiente del Tester consta en `TEST_REPORT.md` y sus capturas. La navegación móvil del menú ilustrativo tiene un paso BLOCKED pendiente de conciliar para T006.
- Developer no ejecutó CRUD autenticado. Tester sí ejecutó ciclos independientes con identidades sintéticas y documentó 503 en Operadores, SQL 1934 y resultados positivos de los otros tres catálogos en `TEST_REPORT.md`. La ejecución y cleanup del Tester se registran allí; T016 del Developer sigue pendiente.
- **No es QA independiente** y no se marca QA Tester. El Tester debe ejecutar pruebas con identidades/fixtures sintéticos propios y registrar resultados en `TEST_REPORT.md` y `QA_COVERAGE.md`.

## Corrección de fuente · SQL 1934 en alta de Operador

Tester reportó que `Catalog_Operador_Save` falló al escribir sobre la tabla con el índice filtrado `UX_Operador_Company_User`. El error señaló `QUOTED_IDENTIFIER` y el inventario previo mostró `uses_quoted_identifier = 0` en 13 de 13 módulos. Según el reporte de Tester, la prueba se revirtió sin filas QA residuales.

- Se corrigieron `00_require_administrator.sql` y los cuatro `catalog.sql` de Operador, Unidad, Ubicación y Ruta. Cada archivo inicia con `SET ANSI_NULLS ON` y `SET QUOTED_IDENTIFIER ON`, seguido de `GO`. La sesión de despliegue debe conservar la conexión entre ese lote y todos sus lotes `CREATE OR ALTER PROCEDURE`. SQL Server captura ambos valores al crear o alterar el módulo. [CREATE PROCEDURE](https://learn.microsoft.com/en-en/sql/t-sql/statements/create-procedure-transact-sql?view=sql-server-ver16)
- `Catalog_Operador_Save` y `Catalog_Operador_Deactivate` también fijan al entrar `ANSI_PADDING`, `ANSI_WARNINGS`, `ARITHABORT` y `CONCAT_NULL_YIELDS_NULL` en `ON`, y `NUMERIC_ROUNDABORT` en `OFF`. Esas opciones se evalúan durante la ejecución y completan la configuración exigida por el índice filtrado. [CREATE INDEX, opciones para índices filtrados](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-index-transact-sql?view=sql-server-ver15#required-set-options-for-filtered-indexes)
- **Verificación estática PASS.** Cinco prefijos SET, 13 lotes de módulos únicos, opciones de ejecución limitadas a las dos escrituras de Operador y cuerpos SQL previos conservados fuera de las instrucciones SET. `git diff --check` pasó. Los SHA-256 de la migración 002 siguen iguales. No hubo cambios de API_dev, DDL ni despliegue. La compilación en SQL Server y el caso funcional esperan la reaplicación aprobada.

Plan para la siguiente ejecución autorizada: comprobar DB efectiva contra SECRET, capturar definiciones y flags previos de los 13 módulos para reversión, y reemitir primero el SP común y luego los cuatro catálogos. Ejecutar todos los lotes en una misma conexión con un cliente consciente de `GO` y detener ante error. Verificar `uses_ansi_nulls = 1` y `uses_quoted_identifier = 1` en los 13 módulos, repetir alta/edición/baja de Operador con fixture sintético, verificar su limpieza y entregar la candidata a Tester para retest independiente.

## Reaplicación en DEV · opciones SET de módulos

**Productor:** Coordinator. Tester confirmó que no había CRUD/SQL de QA en curso y que su limpieza dejó cero filas sintéticas antes de reemitir los módulos.

- Destino: el `ConnectionStrings__DefaultConnection` de `mantarraya-dev-2` apuntó a `sql-dev:1433`, y DB_NAME en la conexión autorizada de SECRET coincidió con `MarVirtualDb_Dev`. Guardia de destino incluida en el lote completo.
- Primer preflight de escritura se detuvo antes de DDL porque la condición local esperaba erróneamente `ANSI_NULLS OFF`. La consulta fue solo lectura: resultado 13 procedimientos, 13 `QUOTED_IDENTIFIER OFF` y 0 `ANSI_NULLS OFF`. Se corrigió la condición de preflight y se ejecutó de nuevo; no hubo DDL en el intento detenido.
- Se reemitieron los cinco archivos fuente en una conexión `sqlcmd` persistente para conservar `SET` entre lotes `GO`: el SP común y cuatro scripts de catálogo. La ejecución final terminó con código 0. Solo se alteraron las definiciones de SP; no se cambió API_dev, contenedor, esquema migrado ni filas de negocio.
- Postcondición select-only PASS: los 13 nombres esperados están presentes, 13/13 tienen `uses_quoted_identifier = 1`, 13/13 `uses_ansi_nulls = 1` y definiciones visibles. Los procedures `Operador_Save` y `Operador_Deactivate` incluyen opciones requeridas en runtime para el índice filtrado.
- Tester recibió autorización para retestar solo casos de Operador y mantener el FAIL inicial en historial. Aún no hay resultado del retest; no se reinició ni redesplegó API porque el cambio fue solo en módulos de base de datos.

## Incidente de listados posteriores a mutación · 2026-12-13

- En `RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts`, las lecturas GET ahora usan `cache: 'no-store'` para evitar reutilizar listados viejos tras alta/edición/baja.
- En `locations-routes.component.ts` se añadió el control de secuencia ya usado en Operadores/Unidades: solo la solicitud más reciente actualiza el catálogo, y `finalize` libera el indicador de carga tanto en éxito como en error. Las respuestas inválidas y fallos de red/timeout muestran un mensaje recuperable.
- **Smoke DEV autenticado PASS por la misma URL de proxy del navegador (`localhost:4200/api`)**: listados GET HTTP 200 de los cuatro recursos; Operador y Unidad alta 201 → listado encontrado 200 → edición 200 → listado actualizado 200 → baja lógica 204 → listado inactivo encontrado 200. Se quitaron únicamente las dos filas sintéticas de esta corrida y se comprobó residuo 0; la sesión de prueba se revocó. No se tocaron `mantarraya-dev`/15008 ni otros registros de negocio.
- **Compilación de Angular:** `tsc --noEmit`, `ngc --noEmit` y compilación incremental del `ng serve` activo PASS (Angular 22.1.3, chunks de ambas pantallas regenerados y recarga enviada). Los intentos de build de producción tanto junto al servidor como desde una copia temporal no mostraron progreso y se cancelaron; no se acredita build de producción en esta corrección.
- **Límite:** después del HMR la sesión visible de Safari quedó en `/` y no se repitió una operación visual autenticada. El smoke por proxy prueba API/DB, no la interacción completa del navegador; no se declara QA ni T016 completo.


## Corrección reproducida del refresco de vista · 2026-12-13

El PO confirmó que el ajuste anterior no resolvía el incidente. Se reprodujo en Chromium 151 sobre `localhost:4200`, con login real de la cuenta QA autorizada y escrituras sintéticas a `mantarraya-dev-2`/15010. Después del POST y GET HTTP exitosos, la inspección del componente mostró `loading=false`, `saving=false` y el nuevo registro en `operators`, mientras el DOM todavía mostraba «Cargando catálogo». La prueba intentó editar esa fila y venció esperando el botón porque la tabla seguía oculta. El fallo es de notificación del render después del guardado; las hipótesis anteriores de caché y respuestas fuera de orden no acreditaban su causa.

Se inyectó `ChangeDetectorRef` en las dos pantallas de catálogo y se añadió `markForCheck()` al finalizar el listado más reciente y al mostrar errores de guardado/baja. Así Angular recibe la notificación de que cambió el estado después de cerrar el modal Bootstrap y completar HTTP.

**Verificación Developer en navegador, con backend real: PASS.**

- Se repitió primero el mismo caso fallido: alta de Operador y edición desde su popup. `loading=false` y spinner ausente tanto en alta como en edición.
- Regresión completa ejecutada dos veces: alta y dos ediciones consecutivas de Operador, alta/edición de Unidad, dos altas/edición de Ubicación y alta/edición de Ruta. Se esperó a que el popup y su fondo terminaran de cerrarse; se comprobó que las filas mostraran el valor nuevo sin clic adicional ni recarga manual.
- Se simuló HTTP 503 solo para el GET del navegador: el indicador desapareció, se mostró el error y el botón de reintento volvió a mostrar las filas al retirar el fallo. Esto acredita recuperación de interfaz, sin promover QA-08 de caída real.
- No hubo errores de página JavaScript. `tsc --noEmit` y `ngc --noEmit` terminaron con código 0; el servidor Angular regeneró ambos componentes. No se atribuye un nuevo build de producción a esta corrección.
- Se eliminaron selectivamente las filas sintéticas de las corridas, incluidas las usadas al reproducir el fallo. Comprobación posterior: 0 residuos. La sesión de la regresión completa se cerró con `/api/Auth/logout`. No se modificaron API, SP, DB de destino ni contenedores.

Evidencia de navegador: [Operador tras segunda edición](evidence/catalog-refresh-operadores.png), [Unidad editada](evidence/catalog-refresh-unidades.png), [Ruta editada](evidence/catalog-refresh-rutas.png). Prueba técnica Developer; no reemplaza el dictamen independiente Tester ni cierra el SPEC.

## Ajuste visual de confirmación de baja · 2026-12-13

La confirmación de baja en ambas pantallas ya empleaba el modal Bootstrap oficial de la plantilla: `.modal.fade`, `.modal-dialog.modal-dialog-centered.modal-sm`, `.modal-content` y `.modal-body.text-center`. Su estructura del icono (`avatar bg-danger` con `ti ti-trash fs-24`) coincide con el modal de eliminación de `Plantilla/angular/src/app/features/pages/application/todo/todo.component.html`.

La causa del icono invisible era que RuttoWeb usaba las clases `ti` pero no incluía la hoja de mapeo Tabler ni la fuente correspondiente. Se agregó `src/assets/icons/tabler-icons/tabler-icons.css` a `angular.json` y se copiaron su CSS y fuentes a `RuttoWeb/src/assets/icons/tabler-icons/`, sin referencia en tiempo de ejecución a la plantilla ni a otra ruta.

**Verificación Developer:** `ng serve` recompiló desde `/Volumes/Proyectos/Rutto/RuttoWeb`; la hoja servida incluye `.ti-trash` y la familia `tabler-icons`; la fuente WOFF2 generada se sirvió HTTP 200. El catálogo `/catalogos/operadores-unidades` respondió HTTP 200. El modal no se abrió visualmente en esta sesión; requiere recargar Safari y abrir una baja para confirmar el aspecto en pantalla. No se modificaron API, DB ni fixtures.

## Menú lateral y perfil de sesión · 2026-12-13

A petición del PO, se replicó en Panel Operativo y ambas pantallas de catálogos el comportamiento observado en `MarVirtualWeb`: el menú inicia compacto, el botón del logotipo alterna el estado, hover expande temporalmente mientras el cursor permanece en el menú, y al salir se repliega. El avatar superior abre el menú de perfil; el clic fuera y Escape lo cierran. «Cerrar sesión» invoca el `AuthSessionService.logout()` existente, limpia/revoca la sesión con el endpoint ya configurado y navega al login (`/`).

El avatar `user-01.jpg` se copió a `RuttoWeb/public/assets/template/users/user-01.jpg` para que RuttoWeb lo sirva desde su propio árbol, sin dependencia en tiempo de ejecución de MarVirtualWeb. El estado del shell vive en `core/shell/rutto-shell-state.service.ts`; el estilo compartido se aplica también al panel.

**Verificación Developer:** `ng serve` recompiló las tres vistas afectadas y notificó HMR sin errores Angular; el recurso del avatar respondió HTTP 200 desde `localhost:4200`. No se ejecutó un flujo autenticado de navegador para abrir/cerrar perfil o cerrar sesión; no se declara QA de ese flujo.

## Ajuste del menú lateral por referencia del PO · 2026-12-13

Se reemplazaron los grupos del menú en las tres pantallas por «MENÚ PRINCIPAL» y «1. PREPARAR OPERACIÓN», con enlaces a Panel Operativo, Operadores y Unidades, y Ubicaciones y Rutas. Se quitaron las entradas ilustrativas de Viajes y Jornadas del menú. Se ajustaron iconos Tabler, espaciado y ancho del panel al ejemplo, y cada pantalla conserva su opción activa. El comportamiento compacto/hover y el desplegable de perfil se mantienen.

**Verificación Developer:** Angular recompiló las tres vistas en el servidor compartido sin errores y envió HMR. No se ejecutó una nueva sesión autenticada de navegador ni QA independiente.

## T016 · Smoke de catálogos y disponibilidad de fixture · 2026-12-14

**Productor:** Developer, Tribu 01. Corrida limitada a preflight de solo lectura y comprobación del mecanismo autorizado de identidad sintética. No se ejecutaron escrituras ni se alteraron API, SP, migraciones o contenedores.

| Caso | Resultado | Evidencia |
|---|---|---|
| Destino API/DB DEV | PASS | `mantarraya-dev-2` estaba Up en `127.0.0.1:15010`; Swagger `RAG-RUTTO` devolvió HTTP 200. La configuración efectiva del API apunta a `sql-dev` y al mismo catálogo indicado por SECRET. Autenticación SQL de solo lectura con `sqlcmd -K ReadOnly`: `DB_NAME()` coincidió con SECRET y los 13 SP de catálogo están presentes. Ningún valor de credencial se registró. |
| Sin prueba concurrente | PASS | `CURRENT_TASK.md` no registra CRUD/fixtures QA activos; escaneo local de procesos no encontró corrida de smoke/playwright de SPEC04 antes de cualquier escritura. No se inició ninguna prueba mutante. |
| Rutas y Swagger | PASS | Swagger enumera 16 operaciones de catálogo. GET anónimo a Operadores, Unidades, Ubicaciones y Rutas devolvió 401 en los cuatro recursos, confirmando que la frontera requiere autenticación. Esto no acredita operación CRUD. |
| Cuenta sintética RUTTO | BLOCKED | El único `Credenciales.env` de RUTTO contiene dos grupos de login rotulados QA FARO y credenciales DB; no contiene una cuenta Administrador sintética de RUTTO. No se usó cuenta FARO, cuenta real ni credencial ajena al SPEC. |
| Provisionamiento por API/SP | BLOCKED | La inspección de solo lectura encontró `POST /api/Auth/register`, que acepta `RoleName` y `CompanyId` en el request, invoca los SP genéricos `security.User_Create`/`security.User_AssignRole` y encola correo de activación. No constituye un flujo aislado de alta de fixture RUTTO ni controla de forma segura el rol de Administrador para una prueba reproducible. No se encontró un endpoint/SP RUTTO dedicado a aprovisionar fixtures. No se invocó dicho registro ni se modificaron filas de seguridad. |
| CRUD, duplicados, validaciones, bajas lógicas y aislamiento en cuatro catálogos | NO REPETIDO EN ESTE CORTE | GET sin bearer no puede validar estas reglas; no se enviaron POST/PUT/DELETE. El `TEST_REPORT.md` ya documenta QA-03/05/06 independiente previo: primer corte con Unidad, Ubicación y Ruta positivos y retest de Operador positivo. Esa evidencia pertenece al Tester y no se presenta como ejecución Developer ni se cambia su dictamen. |
| Limpieza de esta corrida | PASS | No se crearon fixtures, cuentas, compañías ni filas en esta corrida; por tanto no quedaron residuos de escritura propios que limpiar. Los residuos previos de pruebas se dejan bajo las evidencias de sus respectivos productores y no se infiere un conteo global nuevo. |

**Resultado de esta corrida Developer:** preflight PASS; no se realizó un smoke autenticado nuevo. SECRET no contiene un Administrador sintético RUTTO y no se identificó un provisionamiento RUTTO seguro/reproducible, así que no se enviaron mutaciones.

### Reconciliación de escenarios T016 contra evidencia ya registrada

La lectura de solo reportes muestra cobertura funcional existente de los escenarios enumerados en la tarea: Tester documentó CRUD, baja/reactivación, duplicados aplicables, validaciones y aislamiento A/B para los cuatro recursos en QA-03/05/06; el retest corrige y aprueba Operador. QA-07 confirma Swagger con 16 operaciones. Este DEV_REPORT ya conserva smoke anterior de lectura de los cuatro catálogos, ciclo CRUD autenticado de Operador/Unidad, regresión de altas/ediciones de los cuatro y cero residuos de esas corridas. No se encuentra un escenario de negocio de la lista sin evidencia dentro del conjunto de reportes. Esta corrida Developer no repitió la mutación autenticada. Recomiendo que Coordinator concilie T016 usando la evidencia existente y no exija otra escritura; la autoría y los dictámenes Tester se conservan.

### QA-08 · viabilidad de indisponibilidad real aislada

Con la infraestructura y límites aprobados actuales, QA-08 no se puede ejecutar como fallo real aislado: hay una instancia SQL `sql-dev` compartida y el API autorizado `mantarraya-dev-2` también está activo y es compartido. Interrumpir cualquiera afectaría servicios concurrentes; no se crea otra DB ni se corta/reinicia servicio. No hay candidata API/DB aislada ni procedimiento de rollback aprobado para esa simulación. Se conserva `PARTIAL`; solo está acreditado el 503 inyectado en navegador reportado por Tester.

## Ajuste de navegación móvil · barra lateral horizontal

**Productor:** Developer. Cambio limitado a [catalog-shared.scss](../../RuttoWeb/src/app/features/catalogs/catalog-shared.scss), compartido por Panel Operativo y las dos vistas de catálogos. El defecto señalado por Tester se explica por el logo sidebar usando `width: calc(100% + 2px)` incluso en el breakpoint móvil, consumiendo el espacio flex e impulsando los enlaces fuera del viewport.

- En móvil el sidebar ahora es una barra horizontal compacta con scroll interno y `overflow-y: hidden`; el logo tiene una base fija de 112 px para que no desplace los enlaces al ancho de pantalla y el icono compacto conserva 36 px. Los tres vínculos mantienen texto y área de activación; el contenido mayor al ancho se desplaza dentro de la barra. Las reglas desktop de logo/flecha permanecen fuera de este media query.
- **Compilación PASS:** desde `RuttoWeb/`, `CI=true npm run build -- --no-progress`, salida 0, generación de producción completada en 75.698 s, artefactos en `dist/angular/`. Los tres chunks lazy del shell contienen el override `flex:0 0 112px`, el ancho fijo, `overflow-x:auto` y `touch-action:pan-x`. No se ejecutaron pruebas de UI en esta corrida.
- **Revalidación independiente:** Tester intentó Safari a 390×844 y 1440×900, pero el entorno informó que la Mac está bloqueada e impidió el acceso. Registró el intento como `BLOCKED` en `TEST_REPORT.md`/`QA_COVERAGE.md`; las reglas compiladas no se atribuyen como verificación visual. T006 conserva su estado previo hasta repetir en una Mac desbloqueada.
