# Tasks — SPEC 09 Registro de jornada

**Prerequisitos**: spec.md, plan.md, research.md, data-model.md, contracts/mobile-jornada-api.md, quickstart.md.
**Level**: L3. Desarrollo autorizado por PO. No aplicar DDL ni publicar a DEV Mac hasta comprobar DB/host exacto, mecanismo de deploy y rollback.

## Phase 1 — Setup y preflight

- [x] T001 Inventariar controllers, policies y contratos del source API elegido por el PO en D:\Proyectos\API_dev, preservar sus cambios locales preexistentes, no modificar RuttoWeb y registrar paths/contratos en handoffs/09/API_SOURCE_MAP.md
- [ ] T002 **PARCIAL** El PO autorizó usar la sesión SSMS existente sin leer/usar credencial de SECRET. DB `MarVirtualDb_Dev` responde. Catálogos y agregados: `Abierta`=2, `Programado`=2, cero eventos, 1 grupo con 2 jornadas abiertas. Falta conciliar ese caso y terminar states/contrato. Sin DDL/DML.
- [ ] T003 **PARCIAL** La inspección estática de `API_dev` no encontró rutas operativas de jornada. Falta contrastar contra API/DB DEV los eventos InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada, reglas, errores, dedupe y origen autorizado del contador de incidencias en `contracts/mobile-jornada-api.md`.
- [x] T004 Verificar componente durable cifrado compatible con MAUI Android/iOS, licencias y almacenamiento de claves, y registrar la decisión en specs/009-registro-jornada/research.md

## Phase 2 — Fundamento compartido

- [x] T005 [P] Crear modelos DTO de perfil, compañía, asignación, jornada, viaje, estado de flujo y acción para `contracts/mobile-jornada-api.md` en `RuttoApp/Rutto/Models/JornadaModels.cs`. Visual Studio completó build y deployment al Samsung `R5CY91NEE2P`; contrato provisional hasta T003.
- [x] T006 Configurar DI/HttpClient de operaciones con bearer y errores tipados en `RuttoApp/Rutto/MauiProgram.cs` y `RuttoApp/Rutto/Services/JornadaApiService.cs`; suite 38/38 y Visual Studio build/deployment a Samsung PASS. Sin llamadas API DEV, rutas provisionales hasta T003.
- [x] T007 [P] Añadir fixtures sintéticos reutilizables de contexto asignado/sin asignación y request de acción en `RuttoApp.Tests/JornadaTestFixtures.cs`; no se inventan estados `flowState` adicionales. `dotnet test` pasó 31/31 (suite total), con NU1900 por feed de vulnerabilidades inaccesible.

## Phase 3 — US1 Contexto de asignación y mínimo UI (P1)

**Prueba independiente**: contexto autorizado devuelve nombre, empresa, unidad y el único viaje/jornada pendiente; usuario sin asignación muestra vacío y nota exacta; cross-company no revela asignación.

- [x] T008 [P] [US1] Añadir pruebas de parseo y contexto de asignación/ausencia en `RuttoApp.Tests/JornadaModelsTests.cs`. Tester pasó 31/31 suite total; dictamen limitado al contrato local propuesto y fixtures sintéticos, sin API/DB/UI.
- [x] T009 [P] [US1] Implementar GET de estado actual y manejo de error/empty en `JornadaApiService`; incluye respuesta sintética con `assignment:null` y mapeo 503. Pruebas locales 40/40. Contrato/ruta y semántica real siguen pendientes de T003.
- [x] T010 [US1] Reemplazar el contexto hardcodeado de Registro por `JornadaDemoProvider` para mostrar usuario, compañía, unidad o “Sin unidad asignada al momento”; datos sintéticos rotulados DEMO hasta validar API DEV. Tests/build locales pasan.
- [x] T011 [US1] Renderizar “Iniciar jornada” solo para viaje Programado + Jornada Abierta simulados; sin asignación, sin acciones; simular el flujo local y distinguirlo de persistencia real. T010–T011 pendientes de QA independiente y captura Samsung.

## Phase 4 — US2 Inicio, pausa/espera y fin (P1)

**Prueba independiente**: inicio activa una asignación una vez; pausa/espera no se solapan; cierre con estado abierto pide confirmación; fin devuelve resumen; máximo una Jornada abierta por chofer incluso con concurrencia.

- [x] T012 [P] [US2] Añadir pruebas de máquina de estados e idempotencia local de demo para inicio/pausa/espera/fin en `RuttoApp.Tests/JornadaTransitionTests.cs`; suite 52/52, tres corridas. No acredita idempotencia API/DB.
- [x] T013 [P] [US2] **PASS limitado SQL/SP DEV rollback-only** Migration 003 aplicada/verificada y SP compilados/desplegados en DEV. PO decidió `Jornada.Estado='Finalizada'`. Tester ejecutó independientemente el script rollback-only versionado. Pasaron las seis acciones, replay, cierres compuestos, rechazos sin confirmación y rechazo de doble jornada; agregados de siete tablas iguales. No valida HTTP/API ni dispositivo. Migration 004 no se ejecutó.
- [x] T014 [US2] **COMPLETA source/contrato local** Endpoints móviles RUTTO y repository SP añadidos; policy deriva usuario/compañía/aplicación/rol de claims y no acepta scope en body. API build 0 errores. Developer y Tester ejecutaron runner focal 21/21. Sin API/DB DEV ni deployment.
- [x] T015 [US2] Añadir GET/POST de cliente con bearer/refresh interno de `AuthSessionService`, token por request y `operationId` serializado en `JornadaApiService.cs`; suite sintética 56/56. Ruta y contrato siguen provisionales hasta T003.
- [x] T016 [US2] Conectar el flujo de inicio/pausa/espera/cierre a simulación local en `RuttoApp/Rutto/Screens/RegistroJornadaPage.cs`, con confirmaciones. No acredita POST API ni persistencia real; T013/T014/T017 siguen requeridas.
- [x] T017 [US2] Verificar con fixtures sintéticos que Mobile recibe y conserva estado de jornada demo y que replays concurrentes iguales no duplican transición. Tester PASS local: 32 llamadas concurrentes del mismo operationId dejan una transición. No valida dos viajes distintos ni unicidad/concurrencia API/DB real.

## Phase 5 — US3 Pausa, espera, navegación y offline (P1)

**Prueba independiente**: pausa/espera siguen eventos del diagrama y no se superponen; el acceso abre la ruta Incidencias existente sin cambios; las transiciones offline sobreviven reinicio y se reenvían en orden una sola vez.

- [x] T018 [P] [US3] Probar store offline en `RuttoApp.Tests/JornadaOfflineStoreTests.cs`: persistencia tras reopen, FIFO, dedupe, aislamiento/tampering de scope, AES-GCM y ack selectivo; expiración/conflicto/retry corresponden a T020.
- [x] T019 [P] [US3] Implementar `RuttoApp/Rutto/Services/JornadaOfflineStore.cs` con SQLite (`JornadaOperationOutbox`, `JornadaStateCache`), AES-GCM/AAD, llave SecureStorage, scopeHash, FIFO/operationId y limpieza al acuse. Falta validar Keychain iOS físicamente.
- [x] T020 [US3] Implementar sincronizador con bearer vigente, backoff y reporte tipado de conflicto en `RuttoApp/Rutto/Services/JornadaSyncService.cs`. Tester PASS sintético/local, suite 63/63 y build Android; cubre FIFO, retry Network/500/503, conflicto y ack solo con operationId coincidente. No hay integración API/DB real.
- [ ] T021 [US3] **PARCIAL** Migration 003 (OperationId único por compañía) aplicada/verificada en DEV con rollback preparado. Migration 004 (una jornada abierta por operador) no aplicada; preflight detectó un grupo con dos jornadas abiertas, por lo que queda bloqueada hasta conciliación PO.
- [x] T022 [P] [US3] Implementar tarjeta Incidencias como entrada de Reportar incidencia y remover Incidencias de Acciones de ruta, reemplazando por Finalizar jornada en RegistroJornadaPage. Solo demo.
- [x] T023 [US3] Implementar y probar navegación demo a Incidencias; al volver conserva el estado de jornada y actualiza conteo sintético. La pantalla Incidencias no se modificó. No acredita conteo autoritativo.
- [x] T024 [US3] Conectar acciones de UI demo al outbox local, mostrar estado/errores y simular/reintentar conflicto sin transmitir al API real; tests sintéticos de workflow. No implica acuse ni sincronización real desde UI.

## Phase 6 — QA L3 y cierre de diseño/entrega

- [ ] T025 **PARCIAL** Azul verificó en Mac que el worktree original SPEC06 produce exactamente el DLL activo RUTTO (`6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`) y contiene `RuttoOperationController`/`RuttoJourneysEventsController`. Azul está trasladando únicamente `T025-T014-runtime-delta.zip` (SHA-256 `CE4D93BC947F264F45485115D62348EAF5800803195BD12962AFE7659D75224F`); Mac recibió instrucción de compilar copia aislada. Falta recibir/validar candidata. No usar b705 ni tocar el contenedor hasta que candidata, canal RUTTO y rollback estén verificados.
- [ ] T026 **QA ANDROID PARCIAL** Ejecutar y documentar integración autenticada real en Samsung con fixture sintético. Ya pasaron login, my-screens, contexto, inicio, pausa, espera, transición confirmada, cierre e idempotencia exacta por API/DB. Pendientes: navegación a Incidencias, offline físico/API y concurrencia de dos jornadas por HTTP. iPhone queda para PO.
- [x] T027 Registrar PASS/FAIL/PARTIAL/BLOCKED por caso en `handoffs/09/QA_COVERAGE.md`, con alcance y límites de la evidencia.
- [ ] T028 Conciliar estado de todas las tareas y recomendación de cierre en handoffs/09/CURRENT_TASK.md

## Dependencias y ejecución

- T001–T004 son preflight. T001/T002 verifican la unicidad existente que el PO indica en Web. Sin alterar Web. T002/T003 deben concluir antes de T013/T014.
- T005–T007 preceden las historias.
- US1 es MVP y puede probarse sin ejecutar escrituras.
- US2 depende de US1 y preflight de API/DB. US3 depende de US2 para conservar el estado previo y cerrar cola con resultado autoritativo.
- Incidencias y su persistencia son explícitamente ajenas a este SPEC. T022/T023 solo implementan/verifican el enlace y retorno, sin cambiar esa pantalla.
- No se planifican nuevas tablas en SQL Server. SQLite móvil tendrá solo `JornadaOperationOutbox` y `JornadaStateCache`, cifradas; T004 verifica librería/licencia y protección de clave antes de fijar implementación.
- API y DB se despliegan en DEV de la Mac. No publicar ni aplicar scripts hasta identificar la DB exacta, validar el mecanismo de deploy y preparar rollback.
- Tester QA independiente inicia después de una build/candidata identificada y DEV reportado. Un build por sí solo no acredita integración.
- Paralelo: T005/T007; dentro de US1 T008/T009 tras contratos; dentro de US2 T012/T013 después de data-model contract; dentro de US3 T018/T019 solo tras decidir cifrado local.
- Estrategia MVP: US1 contexto y estados vacíos; luego US2; después US3/offline .

## Estado de la ejecución

El PO autorizó desarrollo en RUTTO DEV, con DB/API desplegadas a la Mac para pruebas y datos sintéticos. T001, T004–T012, T014–T020 y T022–T024 tienen resultados documentados, con T010–T011 PARTIAL por falta de captura/recorrido Samsung. T017/T020/T022–T024 mantienen PASS solo local. T002 y T003 están PARCIAL; no se identificó fuente de contador, por lo que se representa `null`. T013 tiene PASS limitado SQL/SP DEV rollback-only, con verificación independiente del Tester; migration 003 está aplicada y SP compilados/desplegados. PO decidió `Finalizada`. T014 está completa solo para source/contrato local y su retest Tester 21/21. T021 parcial: migration 004 sigue bloqueada por duplicidad. T025 es PARCIAL tras confirmar Azul el baseline SPEC06 exacto en Mac; transferencia de delta T014/build aislado pendientes. T026 tiene plan Samsung preparado, pero no hay dispositivo enumerado ni candidata integrada. iPhone queda para PO. No inferir integración real.








