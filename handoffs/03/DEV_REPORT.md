# Informe técnico · Bootstrap inicial SPEC 03

**Responsable** Developer · **Fecha** 2026-12-10, America/Mexico_City

**Resultado** PASS para la asignación inicial en DEV. Este informe cubre solo el bootstrap de aplicación y rol solicitado por el PO; no acredita la implementación del login ni QA del SPEC 03.

## Destino y preflight

- Conexión realizada desde la Mac al contenedor existente `sql-dev`, usando el cliente SQL instalado en ese contenedor. Ninguna credencial se incluyó en salida o evidencia.
- `DB_NAME()` devolvió `MarVirtualDb_Dev`; coincidió con el nombre DEV de SECRET y contiene el marcador `Dev`.
- La consulta select-only encontró una cuenta no eliminada para la dirección proporcionada por el PO, sin ambigüedad. Estado observado: activa, aprobada (`SalesActivationStatus=1`), correo confirmado, no bloqueada y no eliminada. El identificador personal se omite de este reporte para evitar incorporarlo a artefactos de alcance o QA.
- Antes del cambio, la aplicación RUTTO existía y estaba activa; la cuenta no tenía membresía en esa aplicación. No existían los roles RUTTO `Administrador` ni `Operador`.

## Cambio transaccional y verificación

En una sola transacción idempotente:

1. Se creó la membresía activa de la cuenta del PO a la aplicación RUTTO.
2. Se crearon los roles de aplicación `Administrador` y `Operador`.
3. Se asignó solo `Administrador` a la cuenta del PO. `Operador` quedó sin asignar.

Después del commit, las verificaciones devolvieron: aplicación activa `1`; membresía activa de la cuenta `1`; asignación de `Administrador` `1`; rol `Operador` existente `1`; asignación de `Operador` a la cuenta `0`.

No se modificaron contraseña/hash, estado de la cuenta, CompanyId, compañías, otras cuentas ni otras aplicaciones. No se creó ni cambió asociación de compañía. La transacción se confirmó y no requirió rollback.

Después de la transacción se agregó [el script DEV de bootstrap](../../db/bootstrap/003_rutto_auth_dev.sql) como artefacto reproducible con guard de base y precondición de elegibilidad. El script no fue el archivo ejecutado en esta transacción; los pasos y postcondiciones efectivos son los descritos arriba.

## Disponibilidad API DEV durante el bootstrap inicial (antes de la implementación)

Solo se hicieron peticiones GET a `http://127.0.0.1:15008`:

| Ruta | Resultado |
| --- | --- |
| `/swagger/index.html` | HTTP 200 (`text/html`) |
| `/health` | HTTP 404; esa ruta no está expuesta |

En esa etapa no se hicieron cambios en `API_dev`; la implementación posterior se registra en la sección de candidata API_DEV.

## Límites

- El bootstrap concede membership y rol en la aplicación; no valida el flujo HTTP de credenciales ni Google.
- En ese punto del bootstrap, el API aún requería cambios para admitir RUTTO; las modificaciones posteriores se describen abajo.
- La compañía activa del administrador no se persistió en la membresía de seguridad y sigue dependiendo de la resolución server-side acordada para este SPEC.
- En el corte inicial (2026-12-10) no se ejecutó QA independiente; el estado en ese momento era IN_DEVELOPMENT. El QA parcial posterior consta en `TEST_REPORT.md` y `QA_COVERAGE.md`.

## T012 · Preflight del contrato Google en DEV

Developer ejecutó consultas de catálogo y conteos proyectados mediante `sqlcmd` con intención de solo lectura en el contenedor SQL autorizado. La ejecución final terminó con código 0. La base efectiva coincidió con SECRET, ProductVersion `12.0.2000.8`, EngineEdition `5` y visibilidad de definiciones confirmada. Se consultaron definiciones de módulos sin ejecutar procedimientos ni cambiar datos o esquema. No se consultaron registros de códigos, hashes, identidades ni otros datos personales.

| Estructura | Garantía observada |
| --- | --- |
| `security.GoogleLoginChallenges` | PK única `ChallengeHash`, `ApplicationId`/expiración obligatorios, `ConsumedAt` nullable. `Auth_Google_StoreChallenge` asigna TTL de cinco minutos y admite exclusivamente ELFARO activo. |
| `security.GoogleLoginInvitations` | PK `InvitationId`, índice único `CodeHash` y asociación obligatoria de app y usuario. `Auth_Google_CreateInvitation` fija TTL de quince minutos y exige ELFARO activo y membership elegible. |
| `security.UserExternalIdentities` | PK única `(Provider, ProviderSubject)`, con `UserId` obligatorio. La identidad es global; la tabla carece de `ApplicationId`. |
| `security.Auth_Google_CompleteLogin` | Actualización atómica de challenge por hash y aplicación, vigente y sin consumo, con una fila exigida. El procedimiento consulta identidad/invitación con bloqueos dentro de la misma transacción. Cuando vincula una identidad, consume la invitación y registra el vínculo en esa transacción. Los intentos sin elegibilidad pueden consumir el challenge para impedir su repetición. |
| `security.Auth_Google_GetEligibleSessionUser` | Filtra membership activa, estados de cuenta y roles de la aplicación solicitada, pero el filtro explícito `Code = 'ELFARO'` excluye RUTTO. |

**Dictamen T012.** PASS. El preflight de solo lectura acreditó controles de consumo en el flujo de ELFARO y detectó el alcance inicial de las rutinas y la clave global de la identidad. En este preflight no se ejecutaron procedimientos Google ni se modificó la base. Posteriormente el PO autorizó adaptar las rutinas existentes solo en DEV y reutilizar una identidad global ya vinculada explícitamente cuando su misma cuenta interna cumple la elegibilidad de RUTTO. La evidencia del ajuste y sus pruebas consta en T013.

**Dependencia de credenciales al momento de T012.** El conteo de asociaciones activas de compañía para RUTTO devolvió 0. Falta una asociación DEV y una compañía predeterminada autorizada para el smoke funcional. El repositorio y la API deben rechazar una configuración ausente o una compañía no habilitada.

## Implementación frontend · SPEC 03

**Productor:** Developer frontend · **Entorno:** macOS, Node.js 24.23.0, npm 11.21.3, Angular CLI 22.1.3 / Angular 22.1.1.

- T007/T010/T011: el formulario existente usa el endpoint Auth de DEV; el access token queda en memoria y el refresh se persiste en `localStorage` solo con “Mantener sesión iniciada”. Se incluyeron rotación/renovación, expiración, logout programático y limpieza ante rechazo definitivo.
- T014/T015: el botón Google solicita challenge y presenta la credencial al endpoint existente, usando nonce. No envía email como clave de vínculo ni añade entrada/código de invitación al diseño. El `googleClientId` público de DEV ya está configurado en la web y el Client ID/API allowlist corresponden al origen autorizado `http://localhost:4200`. El secreto OAuth no se incorpora a Angular.
- T016–T018: ruta `Principal` protegida; la vista queda vacía. T019 limpia/revoca la sesión por el servicio y redirige a Login tras fallo definitivo de renovación.
- `tsc --noEmit -p tsconfig.app.json`: PASS. `ngc --noEmit -p tsconfig.app.json` (verificación Angular de templates y tipos): PASS.
- Intentos iniciales de `ng build --configuration development` terminaron con código 134 sin diagnóstico. El 2026-12-11, `CI=true npm run build -- --no-progress` terminó con código 0 en 8.349 s y generó chunks de Login y Principal. No se cambiaron fuentes, dependencias, flags persistentes ni servicios.
- En el primer entorno aislado no se pudo conectar a Swagger; esta limitación se resolvió ejecutando integración en el entorno macOS con el contenedor DEV. Los resultados HTTP/browser actuales están en la sección `DEV-CONFIG y T021 · Integración DEV`; QA independiente aún no se ejecutó.

## T005–T006, T008–T009 y T013 · Candidata API_DEV

- Credenciales RUTTO resuelven usuario o correo mediante una búsqueda parametrizada en membership activa. Una coincidencia ambigua se rechaza. La consulta reutiliza `Auth_GetUserWithRoles` para obtener la cuenta, sus estados y roles en la aplicación sin alterar ese procedimiento. Usuario ausente, contraseña inválida y cuenta no elegible devuelven el mismo 401. El cálculo de contraseña se realiza también cuando no hay usuario. El login de invitado y los contratos de otras aplicaciones conservan su comportamiento previo.
- La API deriva `companyId` de `Auth:RUTTO:DefaultCompanyId` y exige compañía y asociación activas en `security.CompanyApplications`. Operador requiere vínculo activo en `RUTTO.Operador` para esa compañía. Un Administrador también asignado como Operador sigue pudiendo entrar como Administrador aunque el vínculo de Operador no esté activo. Login y refresh comparten contrato y claim de compañía. Refresh rechaza un token de otra aplicación, compañía, expirado o revocado, y su actualización condicional e inserción del reemplazo usan una transacción para impedir dos renovaciones concurrentes. El servidor guarda solo el hash del token.
- Las dos rutas Google reutilizadas validan configuración de audiencia y origen por aplicación. RUTTO usa las claves `Auth:RUTTO:Google:ClientId` y `Auth:RUTTO:Google:AllowedOrigins`; ELFARO conserva las claves legadas. La identidad Google global ya vinculada se admite únicamente para la misma cuenta interna elegible en RUTTO. Una nueva identidad exige una invitación de la aplicación y se vincula al usuario de la invitación dentro de la transacción de consumo. No se usa el correo del ID token para asociar cuentas, ni se registra credencial, nonce, código de invitación o refresh en las rutas nuevas para RUTTO.
- En DEV se adaptaron en una transacción las rutinas existentes `Auth_Google_StoreChallenge`, `Auth_Google_CreateInvitation`, `Auth_Google_GetEligibleSessionUser` y `Auth_Google_CompleteLogin`. No se crearon tablas, columnas o endpoints. Se conservaron las firmas legadas y se agregó un parámetro final opcional de compañía en las dos rutinas que determinan elegibilidad. Para RUTTO, una compañía ausente o sin asociación activa no puede completar vínculo o sesión. La aplicación web/API valida además la compañía predeterminada del servidor antes del challenge y del login. Catálogo verificado después de aplicar.

No se localizaron fuentes separadas originales de las cuatro rutinas en `API_dev/DataBase`. Se guardaron la alteración combinada y la reversión de las definiciones DEV originales en ese directorio. La reversión tiene guarda de destino y es transaccional. Está disponible para una recuperación autorizada y no se ejecutó en DEV.

| Artefacto en API_DEV | SHA-256 |
| --- | --- |
| `Mantarraya.Auth.Api/Controllers/AuthController.cs` | `ad5718b734bca21f12a820c1cae04f53808d4713a7329bf8583ad57f5ec4d322` |
| `Mantarraya.Auth.Api/Data/AuthRepository.cs` | `c1bf678f49ee09440c6c1072b8a84968b294d666454f80265340b432251fda26` |
| `Mantarraya.Auth.Api/Services/GoogleIdTokenValidator.cs` | `dc17e3cb8d3b44133757e92ba7acf2b4a261b0e1bf6be6afc6eca7e41939a9b6` |
| `DataBase/security.Auth_Google_Rutto.Dev.Alter.StoredProcedure.sql` | `332c4d5d61d11d1f777b5264a11e06eaabc6f7add690af97cc7831f58015fe7f` |
| `DataBase/security.Auth_Google_Rutto.Dev.Rollback.StoredProcedure.sql` | `372aa37d1531b380417290996094d20527740504e7d43b0102fa197f607f4ea0` |

### Resultados técnicos actuales

| Verificación | Resultado |
| --- | --- |
| Restauración y build de API_DEV | PASS. Primer build sin restaurar falló por una ruta de caché NuGet de Windows presente en los assets existentes. Restauración con caché temporal y build `--no-restore` posterior terminaron con código 0, 0 errores y 57 advertencias. La restauración siguió la referencia de proyecto ya declarada a Hineba.AlphaInventory para generar sus artefactos de compilación; no se editaron sus fuentes. NuGet reportó advertencias de seguridad preexistentes para ImageSharp 3.1.12. |
| T012 · Catálogo Google | PASS. Preflight de solo lectura realizado y decisión PO sobre ámbito global incorporada. |
| T013 · Challenge | PASS en SQL DEV. Para RUTTO y ELFARO se confirmó la firma anterior y TTL de 5 minutos. Aplicación incorrecta y challenge expirado no consumieron, aplicación correcta consumió una vez, replay no cambió el consumo y sujeto sin invitación no creó identidad. Rollback y cero fixtures verificables. |
| T013 · Invitación | PASS en SQL DEV. Invitaciones RUTTO y ELFARO con TTL de 15 minutos. RUTTO rechazó una invitación ELFARO y una llamada sin compañía. El positivo RUTTO consumió challenge e invitación y creó el vínculo global en una transacción. Reutilizar invitación para un segundo sujeto no creó vínculo ni cambió el consumo. ELFARO completó con la firma anterior. La ejecución final hizo rollback y comprobó cero cuentas, roles asignados, memberships, compañía, asociación, invitaciones, challenges e identidades sintéticos. El primer intento revirtió por la opción `QUOTED_IDENTIFIER` requerida por un índice de compañía. |
| T005–T006/T008–T009 · Smoke del controlador | PASS con repositorio, compañía y validador simulados. Comprobó rechazo por compañía, contraseña, cuenta, usuario inexistente y operador sin vínculo. Comprobó sesión con compañía en contrato/JWT, rotación y rechazo de replay y el contrato común para Google con origen autorizado. Es una prueba directa del controlador compilado, sin HTTP ni tokens de un proveedor real. |
| T020 · Seguridad de código | PASS estático/simulado. Se corrigió el routing canónico para que una variante resuelta por SQL como RUTTO nunca caiga al handler legacy; login/refresh no enumeran cuentas; rechazos de login invalidan la sesión cliente previa y un refresh viejo no puede reponerla; logout y fallos Google usan respuestas genéricas; la UI usa mensajes controlados. No se encontraron escrituras de credenciales/tokens/invitaciones a logs directos. Los logs/respuestas HTTP reales quedan pendientes de T021. |
| T021 · Integración HTTP y matriz completa | Parcial. API_DEV fue publicada y solo `mantarraya-dev` se recreó con respaldo/reversión. Login de credenciales, Principal, refresh/replay/logout y challenge GIS se verificaron por HTTP/browser con datos sintéticos. Falta login Google exitoso con cuenta de QA e invitación sintéticas; la evidencia por caso aparece en `DEV-CONFIG y T021 · Integración DEV`. Build API y web PASS. |

### Estado previo a la integración

- Al inicio de la integración, la configuración no incluía compañía predeterminada ni parámetros Google RUTTO; la web se había confundido inicialmente con el demo de plantilla en 4301. La inspección identificó que `localhost:4200` es el servidor RuttoWeb y que el Client ID público OAuth de SECRET ya autoriza ese origen.
- El estado previo al smoke no habilitaba una sesión RUTTO. La configuración actual está en la sección `DEV-CONFIG y T021 · Integración DEV`: el API deriva compañía de configuración server-side y rechaza una compañía ausente/no activa. La audiencia Google es por aplicación; no se usa el Client ID legado como fallback.
- La integración reversible requiere conservar la imagen/configuración DEV anterior y aplicar el nuevo binario solo a un destino DEV autorizado después de confirmar configuración y fixtures. La reversión SQL restaura las cuatro definiciones originales, si se autoriza ejecutarla y se retira primero una candidata HTTP que dependa de las firmas nuevas.

## T020 · Revisión estática de exposición de datos y enumeración

**Dictamen actualizado:** PASS estático/simulado después de aplicar las correcciones. Una revisión anterior registró los dos hallazgos como parciales; T021 añadió evidencia HTTP/browser que se resume abajo.

| Criterio | Dictamen actual | Evidencia y límite |
| --- | --- | --- |
| FR-003 · Denegaciones sin enumeración y sesión anónima | PASS de Developer estático/simulado + smoke HTTP | Login y refresh enrutan por aplicación canónica. Contraseña inválida y usuario inexistente dieron 401 equivalente; no crearon refresh. Angular invalida una sesión previa al intento y una restauración retrasada no puede reponerla. QA independiente pendiente. |
| FR-011 · Secretos en almacenamiento, URLs, logs y evidencia | PASS de Developer estático + revisión de logs HTTP | Requests usan cuerpos POST y rutas fijas. Logs del contenedor no contienen valores de login/token de la prueba; logout/errores usan mensajes controlados; access token solo en memoria y refresh solo persiste con la casilla. QA independiente pendiente; el login Google exitoso no se probó. |

T020/T021 no representan QA independiente. T021 está parcial: la integración, builds y limpieza de los casos ejecutados pasan; el único flujo funcional pendiente es el login Google exitoso, que requiere cuenta OAuth dedicada de QA y una invitación sintética. DEV_REPORT no contiene ID de compañía, Client ID, cuentas, contraseñas, tokens ni secretos.

## Preflight de compañía y Compose · 2026-12-11

- Consultas exacta y normalizada iniciales no encontraron `Transportes Minero`. La coincidencia activa `Transportes El Minero` fue mostrada al PO y confirmada explícitamente antes de cualquier inserción.
- La inspección inicial encontró `compose.yaml` y `compose.override.yaml` externos, `.env.dev` privado y ausencia de mounts. La configuración de DEV quedó persistida con respaldo privado; los valores y rutas externas se omiten del reporte.

## DEV-CONFIG y T021 · Integración DEV

**Productor** Developer de Tribu 01

**Fecha** 2026-12-11, America/Mexico_City

El PO confirmó el nombre canónico **Transportes El Minero**. La consulta proyectada devolvió un registro exacto y activo. La transacción con bloqueos y guardas de destino y cardinalidad insertó una sola fila en `security.CompanyApplications` para RUTTO. Una lectura posterior al commit confirmó la asociación activa única. No se cambió compañía, contraseña, estado, membership ni roles de cuentas existentes.

La configuración privada de Compose de DEV guarda el ID verificado en `Auth__RUTTO__DefaultCompanyId`. El contenedor efectivo coincide con la selección de SQL. Se añadió el origen CORS de 4301 y se conservó el origen de 4200. El servicio de 4301 sigue siendo la referencia de plantilla y RuttoWeb se verificó contra el servicio de desarrollo real de 4200. Para OAuth RUTTO se configuró exclusivamente el ID público autorizado de SECRET y `http://localhost:4200` en la API y el frontend. No se incorporó el secreto OAuth al frontend. No se cambió Google Console.

Se publicó API_DEV compilada en una imagen local `linux/arm64` derivada de la imagen anterior. La copia de publicación excluyó `appsettings*.json` para conservar los del contenedor base. Se recreó únicamente `mantarraya-dev` sin reconstruir ni reiniciar SQL o el frontend de plantilla. Swagger respondió 200 y CORS devolvió 204 con el origen solicitado tanto en 4200 como 4301.

| Evidencia | SHA-256 |
| --- | --- |
| DLL publicada de la API | `ea0ea57c4ae0f1e57f59181fb80778cac8d83ce47de604d4fb264f1ff00ea54f` |
| Imagen API DEV candidata | `2479cd878f2438dc6c85c72d1afc4ba5c42275fa5fd2ebfc91ba17be7225e680` |
| Imagen API DEV previa | `ad31386c14d8d55d49563b78c0db21daf7a16a3cabbd1a7cf7df7919bb1e0d86` |
| Manifiesto web final | `e4e128eadd86fb8253756c017dc5dc59e4a76ae0f6208be791fb44def002f3d3` |
| Índice del build Angular | `f798778227437b5e8276a5d56278ed6d04e7142e5a7ed92d771010bc41d8fa15` |
| [Reversión de asociación](../../db/bootstrap/003_rutto_company_dev.rollback.sql) | `e4ee86dd6c78ac3fed949c440969db891ffa0451f23818e1ae830efdba2c1061` |

| Caso | Resultado técnico |
| --- | --- |
| Publicación API y build web | PASS. `dotnet publish --no-restore -c Release` y `CI=true npm run build -- --no-progress` terminaron con código 0. |
| Credenciales negativas | PASS. Contraseña incorrecta y cuenta inexistente devolvieron 401 y el mismo cuerpo. Se verificaron cero filas de refresh para los fixtures al finalizar los rechazos. |
| Credenciales positivas | PASS. Administrador sintético por correo y Operador sintético por usuario, con asociación operativa activa, obtuvieron 200. Se compararon roles, aplicación y compañía tanto en respuesta como en JWT sin exponer sus valores sensibles. |
| Renovación y revocación | PASS. Ambos roles renovaron con token nuevo. El token previo devolvió 401 al reutilizarlo. Logout devolvió 200 y la renovación del token revocado devolvió 401. |
| Principal y persistencia | PASS. Chromium sobre el RuttoWeb real de 4200 redirigió el acceso anónimo a Login. Credenciales válidas abrieron Principal vacía. Tras recargar, la sesión sin casilla regresó a Login y la sesión con casilla se restauró mediante refresh rotativo. |
| Google en 4200 | PASS parcial del flujo. Chromium recibió challenge 200 con vigencia futura y cargó GIS con HTTP 200. La API rechazó el origen 4301 con 403 y una credencial inventada desde 4200 con 401. No se seleccionó una cuenta real. |
| Limpieza y revisión de logs | PASS. Eliminación selectiva de cuentas, roles asignados, membresías, operador, refresh y challenge sintéticos; cero filas residuales comprobadas. La búsqueda de valores literales de credenciales, identificadores de login y tokens de las pruebas HTTP en logs del contenedor devolvió cero coincidencias. |

**T021 parcial. Google E2E positivo BLOCKED** hasta disponer de un usuario OAuth autorizado de prueba y, para el primer vínculo, una invitación sintética. Quedan pendientes los casos de la matriz que no se ejecutaron contra HTTP y el QA independiente sobre la candidata.

Después de la ejecución del Developer, el PO informó que el login de Google funcionó. Se registra como observación del PO, sin datos de cuenta ni credenciales; no cambia el límite de evidencia de Developer/Tester porque el flujo exitoso no se reprodujo con identidad sintética de QA.

### Recuperación DEV preparada

La imagen previa sigue etiquetada `mantarraya-dev:rutto-spec03-previous`. Se conserva una copia privada de la configuración original de Compose con permisos 0600. Para revertir el runtime, verificar primero que no haya cambios de configuración posteriores que deban conservarse, restaurar la configuración privada anterior, retaggear la imagen previa como `mantarraya-dev:mac-arm64` y recrear solo `mantarraya-dev` sin dependencias ni descarga. Comprobar imagen y Swagger. La asociación se puede revertir por separado después de retirar la configuración que la usa. El script exige la base DEV y la marca privada de la fila exacta, conservada junto a la configuración local, y rechaza otra fila. No se ejecutó la reversión.
