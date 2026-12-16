# Tasks: Catálogos operativos RUTTO

**Input**: Design documents from `/specs/004-catalogos-operativos/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/catalog-api.md`, `quickstart.md`.

**Organization**: Tasks are grouped by user story. L3 QA is an independent Tester responsibility under the RUTTO SDD blocks.

## Phase 1: Setup y preflight

- [x] T001 Confirmar de solo lectura que `mantarraya-dev-2` responde por `127.0.0.1:15010`, comparar la DB efectiva con SECRET sin imprimir secretos, verificar estructura/duplicados para migración, revisar si existen SP RUTTO reutilizables y el árbol compartido API_dev; registrar evidencia saneada en `handoffs/04/DEV_REPORT.md`.

## Phase 2: Fundacional

- [x] T002 Implementar acceso ADMINISTRADOR solamente: verificar rol RUTTO `Administrador` antes de crear sesión web, revocar mediante `/api/Auth/logout` el refresh token de una respuesta que solo tenga `Operador`, limpiar la sesión, mostrar error de acceso y proteger `/principal` en `RuttoWeb/src/app/core/auth/auth-session.service.ts`, `RuttoWeb/src/app/core/auth/session.guard.ts`, `RuttoWeb/src/app/app.routes.ts` y `RuttoWeb/src/app/features/auth/cover/login/login.component.ts`.
- [x] T003 Crear y aplicar, tras preflight correcto, la migración aditiva con bloqueo/transacción, columna `RUTTO.Ubicacion.Activa` default 1 e índices únicos por compañía en los códigos existentes en `db/migrations/002_rutto_catalogos.up.sql` y `db/migrations/002_rutto_catalogos.down.sql`; el down debe abortar sin cambios si hay ubicaciones inactivas; nunca corregir filas ni continuar si el preflight detecta diferencias/duplicados.
- [x] T004 Agregar `SwaggerDoc` y `SwaggerEndpoint` seleccionables como `RAG-RUTTO` en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Program.cs`; no modificar otros grupos.

**Checkpoint**: API/DB destino y código compartido verificados; acceso web de operador denegado; migración segura aplicada; Swagger listo.

## Phase 3: User Story 1 - Panel Operativo estático (Priority: P1)

**Goal**: Presentar el panel con contenido sintético, siguiendo visualmente la plantilla y sin lógica de negocio.

**Independent Test**: ADMINISTRADOR abre `/principal` a 1440×900 y 390×844; ve datos ficticios definidos en `spec.md`; inspección de red confirma cero llamadas a endpoints de negocio y no hay overflow horizontal.

- [x] T005 [P] [US1] Implementar tarjetas, comparativa, viajes y eventos con los valores ficticios de `spec.md` y sin handlers de negocio en `RuttoWeb/src/app/features/principal/principal.component.ts`, `principal.component.html` y `principal.component.scss`, tomando componentes/estilos exclusivamente de `/Volumes/Proyectos/Plantilla/angular`.
- [ ] T006 [US1] Validar el panel en 390×844 y 1440×900, confirmar navegación a los dos catálogos del SPEC y ausencia de acciones de negocio en los demás accesos; registrar capturas/red saneadas en `handoffs/04/DEV_REPORT.md`.

**Checkpoint**: Story 1 funciona y puede demostrarse independientemente con fixtures estáticos.

## Phase 4: User Story 2 - Operadores y Unidades (Priority: P1)

**Goal**: Listar, buscar, crear, editar, desactivar y reactivar operadores/unidades de la compañía autorizada.

**Independent Test**: ADMINISTRADOR sintético consulta ambos catálogos y CRUD; OPERADOR y un ID ajeno son rechazados; SQL conserva filas y relaciones tras la baja.

- [x] T007 [US2] Implementar SP versionados y endpoints de Operadores para listar/buscar, crear, editar/reactivar y baja lógica. Los SP realizan reglas de dominio, aislamiento tenant y escrituras atómicas; el repositorio solo los invoca mediante `CommandType.StoredProcedure` sin SQL inline. Archivos: `db/procedures/rutto/catalogos/operador/`, `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/RuttoCatalogController.cs`, `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Data/RuttoCatalogRepository.cs`, `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Models/RuttoCatalog/CatalogContracts.cs`, `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Program.cs`.
- [x] T008 [US2] Implementar los SP y endpoints de Unidades en `db/procedures/rutto/catalogos/unidad/`, `Controllers/RuttoCatalogController.cs`, `Data/RuttoCatalogRepository.cs` y `Models/RuttoCatalog/CatalogContracts.cs` de `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/`, después de T007 para serializar cambios en archivos comunes; llamadas del repositorio únicamente por `CommandType.StoredProcedure`.
- [x] T009 [P] [US2] Implementar la pantalla conjunta de Operadores y Unidades, búsqueda, estados y tablas con patrones oficiales de la plantilla en `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.ts`, `.html` y `.scss`.
- [x] T010 [US2] Implementar formularios CRUD con modales oficiales, validación de experiencia del cliente, consumo del contrato y rutas del catálogo en `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.ts`, `.html`, `.scss`, `RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts` y `RuttoWeb/src/app/app.routes.ts`.

**Checkpoint**: La UI y API de Operadores/Unidades están listas para integración DEV.

## Phase 5: User Story 3 - Ubicaciones y Rutas (Priority: P1)

**Goal**: Listar, buscar, crear, editar, dar de baja y reactivar ubicaciones/rutas; mapa informativo inerte.

**Independent Test**: ADMINISTRADOR sintético administra ubicaciones/rutas propias, valida coordenadas y tenant; el mapa no realiza llamadas; OPERADOR/tenant ajeno se deniega.

- [x] T011 [US3] Implementar SP versionados y endpoints de Ubicaciones en `db/procedures/rutto/catalogos/ubicacion/`, `Controllers/RuttoCatalogController.cs`, `Data/RuttoCatalogRepository.cs` y `Models/RuttoCatalog/CatalogContracts.cs` de `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/`. La regla `409 IN_USE`, tenant y cambios atómicos viven en SP; el repositorio no contiene SQL CRUD inline.
- [x] T012 [US3] Implementar SP versionados y endpoints de Rutas en `db/procedures/rutto/catalogos/ruta/`, `Controllers/RuttoCatalogController.cs`, `Data/RuttoCatalogRepository.cs` y `Models/RuttoCatalog/CatalogContracts.cs` de `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/`. Los SP validan ambas ubicaciones, compañía, estados y cambios atómicos; el repositorio solo invoca SP.
- [x] T013 [P] [US3] Implementar la pantalla Ubicaciones y Rutas, filtros, estados, tablas y formularios oficiales de plantilla en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`, `.html` y `.scss`.
- [x] T014 [US3] Implementar modales oficiales, validación de experiencia del cliente para Ubicación/Ruta, panel de mapa informativo sin SDK/listeners/llamadas externas, consumo API y rutas en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`, `.html`, `.scss`, `RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts` y `RuttoWeb/src/app/app.routes.ts`.

**Checkpoint**: Los cuatro catálogos están listos para publicación y pruebas integradas.

## Phase 6: Integración y verificación L3

- [x] T015 Aplicar en DEV los SP versionados, compilar Release y publicar la API candidata únicamente en `mantarraya-dev-2` (`127.0.0.1:15010`) después de verificar que no hay conflicto concurrente en API_dev y confirmar el estado de la migración 002; registrar orden, build, contenedor, imagen y rollback sin secretos en `handoffs/04/DEV_REPORT.md`; no tocar `mantarraya-dev`/15008.
- [x] T016 Conciliar como completo por evidencia acumulada el smoke técnico de los cuatro catálogos, duplicados, validaciones, baja lógica, Swagger `RAG-RUTTO` y aislamiento multicompañía con fixtures sintéticos; resultados y productores diferenciados en `handoffs/04/DEV_REPORT.md`, `TEST_REPORT.md` y `QA_COVERAGE.md` (2026-12-14).
- [ ] T017 Ejecutar build Angular y verificar diseño responsive en 390×844 y 1440×900 usando solo la plantilla; actualizar `handoffs/04/DEV_REPORT.md`. Build PASS; capturas responsive pendientes.
- [ ] T018 En rol Tester, reconocer candidata, entorno y fixtures y ejecutar independientemente QA-01 a QA-09; registrar `PASS/FAIL/PARTIAL/BLOCKED` por caso en `handoffs/04/TEST_REPORT.md` y `handoffs/04/QA_COVERAGE.md`.
- [ ] T019 En rol Coordinator, conciliar criterios, reportes, bloqueos y tareas en `handoffs/04/CURRENT_TASK.md`; mantener estado formal permitido y solicitar cierre a PO solo después del QA L3.

## Dependencias y orden

- T001 precede cualquier trabajo API/DB. Si API/DB no están disponibles, registrar el bloqueo y continuar solo tareas locales independientes.
- T002–T004 son base transversal. T003 requiere destino, estructura y duplicados verificados; nunca ejecutar DDL ante diferencias.
- T005–T006 requieren T002 para restringir web a ADMINISTRADOR, pero no requieren endpoints de negocio; T006 valida la implementación de T005.
- T007, T008, T011 y T012 modifican SP y archivos API compartidos y van en serie; los scripts SQL versionados se aplican al DEV aprobado antes de publicar la API.
- T009 puede avanzar junto con T007/T008 tras congelar contratos; T010 requiere T007, T008 y T009 para integrar UI, API service y rutas.
- T013 puede avanzar junto con T011/T012 tras congelar contrato; T014 requiere T011, T012 y T013, y debe ir después de T010 porque comparte `app.routes.ts` y `rutto-catalog-api.service.ts`.
- T015 publica todo el API y requiere T007–T012 y T001 sin conflicto; T016 requiere la candidata publicada; T017 se ejecuta después del smoke para mantener escritura secuencial del DEV_REPORT; T018 requiere los resultados Developer.

## Oportunidades paralelas

- Tras T001–T004, T005 puede avanzar en `principal/` mientras se construyen los endpoints.
- T005, T009 y T013 usan archivos Angular distintos de sus tareas API y pueden avanzar en paralelo después de congelar los contratos.
- No paralelizar tareas que modifiquen `RuttoCatalogController.cs`, `RuttoCatalogRepository.cs`, `CatalogContracts.cs`, `Program.cs`, `rutto-catalog-api.service.ts`, `app.routes.ts` o el mismo componente Angular.

## Estrategia incremental

1. Completar preflight, guard de acceso y migración segura.
2. Implementar y demostrar Panel Operativo estático.
3. Construir catálogos de Operadores/Unidades y Ubicaciones/Rutas.
4. Publicar solo a `mantarraya-dev-2`, validar smoke Developer y ejecutar QA L3 independiente.
5. No promover a cierre con caso obligatorio fallido, parcial o bloqueado.
