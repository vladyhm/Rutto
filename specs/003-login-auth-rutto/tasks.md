# Tasks · SPEC 03 Autenticación RUTTO

**Input**: [SPEC](spec.md), [plan](plan.md), [research](research.md), [data model](data-model.md), [contract](contracts/auth-api.md)  
**Nivel**: L3 · **Tests automatizados**: no se agregan en esta generación; matriz de ejecución manual independiente en `quickstart.md`.

## Phase 1 · Setup

**Purpose**: registrar destino y preparar configuración existente para RUTTO.

- [x] T001 Verificar baseline de contenedores, API Swagger DEV y contrato publicado de `/api/Auth` en `specs/003-login-auth-rutto/quickstart.md`.
- [x] T002 [P] Definir origen Google permitido y configuración DEV por entorno sin guardar secretos en `RuttoWeb/src/environments/` ni en repositorio. `http://localhost:4200` autorizado; Client ID público configurado en web/API, secreto privado solo en configuración backend.

## Phase 2 · Foundational

**Purpose**: establecer el catálogo RUTTO, compañía y sesión común que necesitan las tres historias.

- [x] T003 Crear script transaccional e idempotente `db/bootstrap/003_rutto_auth_dev.sql` para registrar RUTTO si falta, habilitar membership, crear roles `Administrador` y `Operador` y asignar el rol autorizado en DEV sin tocar password/company/otras apps.
- [x] T004 Ejecutar el bootstrap DEV con destino `DB_NAME()` cotejado contra SECRET; guardar resultado saneado en `handoffs/03/DEV_REPORT.md`.
- [x] T005 Resolver compañía default desde configuración de servidor y validarla contra `security.CompanyApplications` en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/AuthController.cs` y `Data/AuthRepository.cs`.
- [x] T006 Extender el contrato interno de sesión para devolver roles RUTTO y compañía validada, y definir el manejo de refresh token en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/AuthController.cs`.
- [x] T007 Añadir/ajustar el modelo y servicio de sesión Angular compatible con política de refresh aprobada en `RuttoWeb/src/app/core/auth/`; comprobación `tsc`/`ngc` PASS.

## Phase 3 · US1 · Login de credenciales en DEV (P1)

**Goal**: validar credenciales y elegibilidad RUTTO en servidor; ambos roles llegan a Principal.

**Independent Test**: cuentas sintéticas: password correcto para Administrador/Operador, password incorrecto, inactiva/bloqueada/eliminada/no aprobada/no verificada y cuenta sin rol/membership; una sesión válida debe incluir compañía aprobada y permitir Principal.

- [x] T008 [US1] Adaptar `POST /api/Auth/login` para aceptar usuario o correo en `userName`, resolver el usuario dentro de RUTTO y validar estados de cuenta, membership, rol y asociación de Operador en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/AuthController.cs`, `Data/AuthRepository.cs` y el origen del procedimiento `security.Auth_GetUserWithRoles`.
- [x] T009 [US1] Aplicar errores de credencial/no elegibilidad no enumerables y asegurar que no se emita refresh token al fallar en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/AuthController.cs`.
- [x] T010 [US1] Conectar el formulario existente a Auth con validación requerida, bloqueo de doble submit, limpieza de password y lectura de “Mantener sesión iniciada” en `RuttoWeb/src/app/features/auth/cover/login/login.component.ts` y `login.component.html`; comprobación `tsc`/`ngc` PASS.
- [x] T011 [US1] Implementar la respuesta de credenciales en servicio Angular; access token solo en memoria y refresh persistido en `localStorage` únicamente si “Mantener sesión iniciada” está marcado, en `RuttoWeb/src/app/core/auth/`; comprobación `tsc`/`ngc` PASS.

## Phase 4 · US2 · Login con Google (P1)

**Goal**: reutilizar challenge y login Google existentes con validación segura y vínculo explícito.

**Independent Test**: identidad vinculada, invitación válida usada una vez, identidad sin vínculo/invitación, token/audience/nonce inválido, origen denegado y API/provider caído.

- [x] T012 [US2] Ejecutar el preflight DEV de solo lectura de quickstart para identificar tablas, índices y procedimientos Auth existentes de challenge, identidad e invitación; documentar nombres y garantías de unicidad, expiración y consumo único/atómico en `handoffs/03/DEV_REPORT.md`. No modificar API ni DB. Si falta una garantía, detener el subflujo y escalarlo al Coordinator/PO.
- [x] T013 [US2] Después de T009 y T012, adaptar la resolución de aplicación/guardas Google para RUTTO y reutilizar tablas/procedimientos Auth existentes en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/AuthController.cs`, `Data/AuthRepository.cs` y `API_dev/DataBase`. Se permite actualizar procedimientos existentes solo en DEV para generalizar el ámbito ELFARO/RUTTO y preservar compatibilidad ELFARO; no crear tablas, columnas ni endpoints. Mantener consumo único/atómico; si no puede garantizarse con el esquema actual, escalar al Coordinator/PO antes de aplicar SQL.
- [x] T014 [US2] Después de T010, conectar Google Identity Services al botón actual, obtener challenge/nonce y enviar credential al endpoint existente en `RuttoWeb/src/app/features/auth/cover/login/login.component.ts` y `login.component.html`; comparte esos archivos con T010 y debe ejecutarse en serie. GIS/challenge verificados en navegador/HTTP; login E2E positivo espera una identidad OAuth de QA sintética.
- [x] T015 [US2] Después de T011, unificar la respuesta Google con la sesión y compañía de credenciales en `RuttoWeb/src/app/core/auth/`; comparte el servicio de sesión con T007/T011 y debe ejecutarse en serie. Contrato/API integrados; validar acceso positivo cuando se disponga de identidad Google de QA e invitación sintéticas.

## Phase 5 · US3 · Llegar a Principal protegida y vacía (P1)

**Goal**: destino común de roles válidos y rechazo de acceso anónimo.

**Independent Test**: completar login por ambos métodos y comprobar Principal vacía; acceder directamente sin sesión y repetir con token vencido/revocado.

- [x] T016 [US3] Crear guard de sesión RUTTO que solo admita aplicación RUTTO y rol Administrador u Operador en `RuttoWeb/src/app/core/auth/`; comprobación `ngc` PASS.
- [x] T017 [US3] Añadir ruta `principal` protegida y redirección post-login en `RuttoWeb/src/app/app.routes.ts`; comprobación `ngc` PASS.
- [x] T018 [US3] Crear pantalla Principal vacía sin módulos funcionales en `RuttoWeb/src/app/features/principal/principal.component.ts`; comprobación `ngc` PASS.
- [x] T019 [US3] Integrar refresh/logout y retorno a Login en el servicio de sesión y en `RuttoWeb/src/app/app.routes.ts`; comprobación `ngc` PASS.

## Phase 6 · Polish L3

**Purpose**: comprobar errores, seguridad y evidencia en DEV antes de QA independiente.

- [x] T020 Revisar que logs/respuestas no expongan credenciales, tokens, invitaciones, secretos o existencia de cuenta en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Controllers/AuthController.cs` y `RuttoWeb/src/app/core/auth/`; revisión de código, smoke HTTP y logs saneados PASS. QA independiente documentada aparte.
- [x] T021 Ejecutar la matriz de `quickstart.md` con datos sintéticos; registrar build/API/DB y resultados por caso en `handoffs/03/DEV_REPORT.md`. PO instruyó omitir el retest de Google E2E por usar una cuenta personal y confirmó que funcionó; se conserva la limitación independiente en QA_COVERAGE/TEST_REPORT.
- [x] T022 Entregar candidata, accesos y preparación al Tester y solicitar casos independientes para `handoffs/03/CURRENT_TASK.md`. Handoff parcial iniciado; Google E2E positivo sigue bloqueado por falta de identidad Google sintética/invitación.

## Dependencies

- T001–T004 son prerrequisitos de integración DEV. T005–T007 son fundacionales y bloquean historias; T005→T006 son seriales porque comparten `AuthController.cs` y `AuthRepository.cs`. T006 debe terminar antes de T008–T009, que también modifican `AuthController.cs`; T007 debe terminar antes de T011/T015 y de T016 si estos reutilizan el servicio o los tipos creados allí.
- US1 y US2 comparten `AuthController.cs`, `AuthRepository.cs`, `login.component.ts/html` y el servicio de sesión. Sus cambios sobre esos archivos son seriales: API T008→T009→T013; web T007→T011→T015 y T010→T014. El preflight T012 debe completarse antes de iniciar cambios de Google en API; por ser de solo lectura puede correr en paralelo con trabajo US1. Se pueden ejecutar en paralelo únicamente tareas en archivos/áreas distintos con contratos ya acordados.
- US3 depende de T007 y del contrato de destino unificado; una historia puede habilitarse para QA solo cuando su flujo se puede ejecutar de extremo a extremo.
- T020–T022 requieren que las tres historias hayan llegado a smoke Developer.

## Parallel opportunities

- T002 puede ejecutarse junto con T003/T004. T005 y T006 se ejecutan en serie; las historias esperan a que T005–T007 terminen.
- Tras T005–T007, backend y frontend pueden avanzar en paralelo por historia mientras trabajen en archivos distintos; dentro de cada conjunto de archivos compartidos, respetar las cadenas seriales indicadas arriba.
- T016–T018 pueden avanzar en archivos separados mientras se implementa API, después de estabilizar el contrato de sesión. T019 espera a la integración de sesión y ruta para evitar solaparse con T007/T011/T015/T017.

## MVP recomendado

US1 (credenciales) + US3 (Principal protegida), después de bootstrap y selección de compañía. US2 sigue siendo parte obligatoria del SPEC y debe completarse antes de QA final/cierre.
