# SPEC010 · T007 · Tester independiente

Resultado: **PARTIAL** global. API web disponible verificada en DEV; móvil y Google pendientes. No se declara QA_PASS ni cierre.

## Entorno y preparación

- API: mantarraya-dev-2, 127.0.0.1:15010. DLL observada SHA256 488f41e191ba148d07d5a19a956ea09021b443d22e786098dedd21f08dad9ceb; coincide con DEV_DEPLOY_RECEIPT.json.
- Se crearon dos compañías aisladas y seis identidades sintéticas propias en DEV, con roles existentes y membresías limitadas a sus compañías. No se modificaron roles, permisos ni pantallas globales. Credenciales y tokens no se registran aquí.
- Inicio de sesión y llamadas HTTP autenticadas reales contra la API DEV. Se crearon únicamente operadores sintéticos propios. Las verificaciones de UI en navegador anteriores no sustituyen esta ejecución HTTP.

## Ejecución y resultados

1. Login web multiempresa: seleccionar A y B; renovar B y comprobar compañía; token de selección rechazado como acceso y compañía ajena rechazada. PASS limitado a esos pasos.
2. Consultar selector en A con permiso de pantalla sin rol administrador: aparecen solo dos cuentas móviles activas libres de A; no aparecen cuenta B ni inactiva. Crear operadores propios sin vínculo, vincular, verificar exclusión del selector y conservación al editar. PASS.
3. Cambiar y desvincular; cuenta vuelve a estar disponible y conserva acceso RUTTOAPP a A. PASS.
4. Dos PUT concurrentes para la misma cuenta: respuestas 200 y 409. PASS para unicidad observada.
5. Sin token 401; usuario administrador sin permiso de pantalla 403; usuario con solo pantalla no puede crear operador (403). Intento de cambio mixto de nombre y vínculo 403 y lectura posterior conserva ambos valores. Intento de modificar operador B desde A denegado. Revocar únicamente el rol de la identidad sintética y comprobar que sesión anterior recibe 403 y nuevo login 401. PASS.
6. No se ejecutó el cliente móvil, jornada móvil por compañía ni login Google. No se emiten llamadas a Google ni se usan datos reales.

## Limpieza

Al terminar, se eliminaron únicamente los operadores, tokens, relaciones, identidades y compañías sintéticos de esta ejecución mediante IDs y códigos propios, con comprobaciones de propiedad y transacción. Limpieza confirmada; consulta posterior confirmó cero usuarios, compañías y operadores de los fixtures. Se preservaron datos y permisos globales preexistentes. Las inserciones pueden consumir valores IDENTITY.

Ver [QA_COVERAGE.md](QA_COVERAGE.md) para los límites por criterio.

## Continuación independiente · SC-002 y SC-005

Se preparó una identidad sintética con acceso web y móvil en dos compañías aisladas. Cada compañía recibió un operador, una unidad y una jornada propios. La DLL verificada mantiene el hash indicado arriba.

- SC-002 PASS. Tras emitir selección y renovación para B, se desactivó solo la membresía web B del fixture. Seleccionar B con el token previo y renovar B devolvieron 401. Un nuevo login web conservó acceso a A.
- SC-005 FAIL en API. Login RUTTOAPP y selección de A y B devolvieron 200 con rol Operador. GET /api/rutto/mobile/jornada/actual devolvió 403 en ambas sesiones. La ejecución directa de Mobile_RequireOperator y Operacion_Mobile_Jornada_Actual con los mismos identificadores sintéticos terminó sin error SQL. El origen exacto del 403 requiere diagnóstico del código de autorización de la candidata. La UI móvil sigue pendiente de T013.
- SC-007 conserva resultado parcial. Revocar exclusivamente la pantalla del rol compartido alteraría permisos globales. Para verificar ese caso se requiere un rol y pantalla exclusivos de prueba o un entorno aislado autorizado.

Se retiraron los fixtures propios mediante sus identificadores y códigos verificados. La consulta posterior confirmó ausencia de usuarios, compañías, operadores, unidades y jornadas propios. No se modificaron roles ni pantallas globales. No se usaron Google ni producción.

## Retest SC-005 · hotfix DEV

DLL observada SHA256 0cc4ace50021ceee970a018409aa5a694966b0ef0530112698778d4e89061551 en mantarraya-dev-2/15010.

Se crearon dos compañías, una identidad móvil y operadores, unidades y jornadas sintéticos propios. Login RUTTOAPP devolvió 200 con selección de compañía y rol Operador. La selección A y B devolvió 200. GET /api/rutto/mobile/jornada/actual devolvió 503 con código UNAVAILABLE para ambas compañías. Dictamen SC-005 FAIL API. La comprobación de aislamiento por lectura cruzada queda pendiente de respuestas válidas. UI móvil T013 sigue pendiente.

Se retiraron los fixtures propios en transacción tras cada ejecución y se verificó ausencia de usuarios, compañías, operadores, unidades y jornadas. No se alteraron permisos globales. No se usaron Google ni producción.

## Diagnóstico focal SC-005 · Dapper

Con la DLL 0cc4ace50021ceee970a018409aa5a694966b0ef0530112698778d4e89061551 se repitió únicamente la consulta focal. Los parámetros se extrajeron de los claims efectivos de las sesiones RUTTOAPP A/B. Se cargó el tipo MobileJourneyCurrentRow de la DLL activa y se ejecutó QuerySingleOrDefaultAsync con el procedimiento y parámetros del repositorio.

- Ambas consultas devolvieron una fila tipada sin excepción SQL o Dapper. Las propiedades CompanyName, UnitLabel y FlowState tenían valor. UserName, JornadaId, ViajeId, JornadaState, TripState, UnitId, fechas e IncidentCount eran nulos.
- Las columnas SQL observadas coinciden por nombre con las propiedades del tipo. El GET HTTP siguió devolviendo 503 UNAVAILABLE para A y B. El origen de la diferencia sigue sin identificar.
- Se retiraron los fixtures y se verificó cero residuos tras cada ejecución. No se alteraron procedimientos ni permisos globales.

## Retest SC-005 · DLL 5dba0c738fbd3319233911c58269f15c84d07ff2cb96aec1ad23f5fde0d35f30

En mantarraya-dev-2/15010 se crearon dos compañías propias, una identidad móvil, y un operador, unidad, ruta, jornada y viaje sintéticos por compañía. Se verificaron los IDs propios mediante lectura SQL limitada al fixture.

- Con Users.Name NULL, login y selección A/B funcionaron. GET /api/rutto/mobile/jornada/actual devolvió 200 en ambas sesiones y el nombre del usuario autenticado como respaldo.
- Con Name explícito, se repitió login y selección A/B. GET devolvió 200 y el nombre configurado.
- En las cuatro lecturas, la jornada correspondió a la compañía seleccionada y excluyó la otra. Un companyId ajeno en la query no cambió el ámbito de la respuesta.
- Dictamen SC-005 PASS API. La interfaz del cliente móvil permanece pendiente de T013.

Limpieza selectiva confirmada. Verificación posterior sin usuarios, compañías, operadores, unidades, rutas, ubicaciones, jornadas ni viajes de los fixtures. Sin cambios de permisos globales ni llamadas Google o producción.

## Interacción web SC-003/SC-004

Se intentó abrir Safari para verificar alta y edición autenticadas en una pestaña separada. La herramienta de control informó que el Mac está bloqueado y no pudo desbloquearlo automáticamente. No se abrió una pestaña ni se introdujeron credenciales. No se crearon fixtures en este intento. La prueba visual queda pendiente hasta que el Mac esté desbloqueado. Las comprobaciones API ya documentadas permanecen vigentes.

## SC-003 y SC-004 · interacción web independiente

Se utilizó Safari en una ventana privada separada, en RUTTO DEV 192.168.3.182:4200. La sesión habitual permaneció abierta. Se prepararon dos compañías y cinco identidades sintéticas, con permisos existentes asignados únicamente a las identidades de prueba.

- SC-003 PASS UI. En alta, el selector mostró las dos cuentas libres de A. Excluyó la cuenta ya vinculada y la de B. Se eligió una cuenta y se guardó un operador propio.
- SC-004 PASS UI. Al reabrir edición se mostró la cuenta guardada. Se cambió a la otra cuenta libre y se confirmó el diálogo. Al reabrir se observó la nueva selección. Se eligió Sin vincular, se confirmó la desvinculación y se reabrió edición. El campo mostró Sin vincular y ambas cuentas volvieron a estar disponibles.
- La concurrencia 200/409 conserva el resultado API documentado anteriormente. No se repitió por UI.

Se cerró únicamente la ventana privada. Se eliminaron los operadores y las identidades y compañías sintéticas de la ejecución. La verificación posterior confirmó cero residuos. Los permisos globales y los datos preexistentes no se modificaron.

## Cierre de pruebas web independientes · SC-006 y SC-007

### SC-007 PASS

Se creó un rol exclusivo de prueba para RUTTO con una sola pantalla Operadores y una identidad sintética asignada solo a la compañía de prueba. La relación de pantalla utilizó la misma aplicación y el trigger de validación permaneció activo. No se modificaron roles ni pantallas compartidos.

La sesión obtuvo permiso, consultó el selector y vinculó un operador propio. Se retiró únicamente la relación Operadores del rol sintético. Con el token anterior, el selector y el intento de desvinculación devolvieron 403. La lectura SQL confirmó que el vínculo persistía y que el rol había perdido esa pantalla.

### SC-006 web PARTIAL

Login y renovación web constan en las pruebas anteriores. La revisión del repositorio no encontró un proveedor Google simulado autorizado para completar el flujo firmado y el desafío. Para verificar Google se necesita un proveedor de prueba autorizado o un entorno aislado con simulación documentada. No se usaron credenciales reales ni se hicieron llamadas externas a Google. RUTTOAPP queda fuera de este ciclo.

### Limpieza SC-007

Se retiraron el rol exclusivo, su asignación de pantalla, usuarios, operador y compañía propios. La verificación SQL posterior no encontró residuos. Identificadores saneados por SHA256 truncado de esta ejecución: compañía 64c8d61f85, actor 6f69a5dd65, objetivo d69dbb6a68, rol 187c300583. Los valores son huellas de identificación, no credenciales. Los datos compartidos permanecieron intactos.

## Regresión local de autenticación web · revisión independiente

Se ejecutó node scripts/test-auth-flow.mjs y la comprobación TypeScript de tsconfig.auth-tests.json. Las nueve pruebas existentes pasaron y TypeScript no informó errores. No hubo red, base de datos ni despliegue.

Se revisó selectCompany y se ejecutaron tres pruebas adicionales temporales con respuestas controladas.

- PASS. Una selección tardía después de iniciar una sesión nueva conserva la sesión y solicita revocar únicamente el refresh anterior.
- FAIL. Una selección tardía después de recibir una nueva lista de compañías borra la lista nueva. El callback limpia selectionState aunque storeResponse haya descartado la respuesta antigua.
- FAIL. Cancelar una selección en vuelo permite que su respuesta tardía restaure una sesión. cancelCompanySelection limpia la lista sin invalidar la generación.

La corrección requiere conservar la selección vigente ante respuestas obsoletas e invalidar la operación cancelada. Se recomienda incorporar los tres casos a la suite permanente. Las pruebas temporales se retiraron tras la ejecución.

## Retest independiente · carreras de autenticación web

**PASS local**. La suite actual ejecutó 13/13 pruebas y TypeScript pasó. Se revisó el diff de AuthSessionService y el manejo de selección en el componente de login.

- Una respuesta de selección antigua conserva la nueva lista de compañías y revoca el refresh anterior.
- Una selección cancelada no restaura una sesión al llegar su respuesta.
- Una sesión nueva conserva su compañía y su token. Solo se solicita revocar el token anterior.
- La prueba adicional incorporada a la suite con el mismo refresh token en ambas respuestas verificó que no se revoca el token vigente.

Las pruebas usan dobles locales. No hubo red, DB ni despliegue. Google real continúa sin proveedor sintético autorizado.

## Navegación por pantalla · QA local independiente

Tester · 2026-12-27 14:57 CST. Se ejecutaron `node scripts/test-auth-flow.mjs` y `npx --no-install tsc -p tsconfig.auth-tests.json --noEmit` en RuttoWeb. Resultado PASS local 14/14 y TypeScript sin errores. `git diff --check` sin errores.

La prueba de guard y estado de menú verificó administrador sin pantalla (denegado), administrador con pantalla (permitido), rol sin administrador con pantalla (permitido) y sin pantalla (denegado). Se revisaron estáticamente los enlaces laterales y el atajo principal, condicionados por `canAccessOperators()`, y la ruta con `requireRuttoSession`. Ambos usan `canManageOperatorLinks`. La sesión toma el indicador de la respuesta API. La definición versionada de `OperatorScreen_Access` consulta RoleScreens para la pantalla Operadores de RUTTO y la compañía.

Alcance limitado a pruebas locales con dobles y revisión estática. No se ejecutó navegador, API ni SQL en esta revisión. No se modificaron permisos ni se publicó la candidata.

## T007 · navegación por pantalla en DEV

Tester · 2026-12-27 CST. PASS integrado de navegación y selector en Safari privado contra RUTTO Web DEV 192.168.3.182:4200 y API DEV. La ventana habitual permaneció abierta.

Se preparó una compañía sintética propia, dos identidades web con roles existentes y una cuenta móvil elegible. Se creó un operador sintético de la compañía. No se alteraron definiciones de roles, asignaciones de pantalla compartidas ni permisos globales.

- Rol con pantalla Operadores. El menú lateral y el acceso del panel fueron visibles. Se abrió el catálogo, se editó el operador propio y el selector mostró la cuenta móvil elegible junto a Sin vincular.
- Administrador sin pantalla Operadores. El menú y el acceso del panel estuvieron ausentes. Al navegar directamente a /catalogos/operadores-unidades, el guard redirigió a /principal.
- Se cerraron las sesiones sintéticas y la ventana privada. La limpieza selectiva retiró operador, usuarios, relaciones, compañía, tokens y registros de dispositivo propios. Consulta posterior confirmó cero residuos en usuarios, compañía, operadores, tokens y membresías.

El bundle servido contenía el guard basado en canManageOperatorLinks. No se verificó aquí guardado del vínculo ni se modificó configuración de permisos existente. Los casos de guardado ya tienen su evidencia previa.

## T007 · QA independiente de autorización 012

Tester · 2026-12-27 15:33 CST. Resultado FAIL de la regla de permiso de pantalla.

Se ejecutó [fixture SQL](sql-screen-effective-qa-rollback.sql) en MarVirtualDb_Dev dentro de una transacción con ROLLBACK. Se crearon usuarios, compañías y relaciones sintéticos propios usando roles existentes. No se modificaron definiciones de roles ni asignaciones de pantallas compartidas.

| Comprobación | Observado | Resultado |
|---|---|---|
| Administrador sin RoleScreens de Operadores | 0 asignaciones, acceso 1 | FAIL |
| Rol con pantalla asignada | acceso 1 | PASS |
| Compañía ajena | acceso 0, opciones ajenas 0 | PASS |
| Cuenta móvil elegible propia | 1 opción | PASS |
| Revocar rol de identidad sintética | acceso 0 | PASS |

La función 012 admite Administrador por nombre aunque no tenga la pantalla asignada. La SPEC, FR-003/006/010 y aclaración de roles y pantallas, excluye expresamente esa excepción. El resultado anterior de SC-007 precede a 012. La selección real verificada por Developer acredita funcionamiento de la lista, pero no corrige esta regresión de autorización.

El SQL terminó con ROLLBACK. No se ejecutó navegación de navegador en este retest focal. Developer debe conciliar el acceso de navegación y servidor con RoleScreens; Tester repetirá los casos afectados sobre la candidata corregida. QA global PARTIAL.

## T007 · política administrativa vigente · solo lectura

Tester · 2026-12-27 15:42 CST. Retest independiente contra MarVirtualDb_Dev según [FARO_DECISIONS](FARO_DECISIONS.md). Se consultó la definición activa, relaciones vigentes y el procedimiento de cuentas disponibles. Solo se registran agregados. Sin escrituras ni cambios de asignaciones.

- SHA256 de OperatorScreen_Access: 241020FE92565200C1FD531666C6636C67F1CCF1BFE7FF674DACC806FEBBD7A7. Coincide con la decisión vigente.
- Dos membresías web activas con rol. Cero diferencias entre la función y la regla de administrador o pantalla asignada. Un administrador sin pantalla permitido y un rol con pantalla permitido.
- Se ejecutó Catalog_Operador_UsuariosDisponibles para un representante de cada categoría. Cada llamada devolvió una opción, idéntica al conjunto calculado de forma independiente con aplicación RUTTOAPP, compañía, rol Operador, estados activos y ausencia de vínculo. Cero duplicados.
- Se consultaron hasta 50 pares de usuario y compañía sin membresía activa. Cero accesos ajenos observados. No se muestran identificadores ni correos.
- No había en la muestra una membresía no administradora sin pantalla para comprobar una denegación en vivo. La consulta y la definición muestran que esa categoría requiere una asignación de pantalla. No se crearon fixtures.
- La revisión del guard, menú y atajo muestra que usan canManageOperatorLinks. No se repitió login ni interacción con navegador en este retest.

Resultado limitado a la política vigente y los datos disponibles. El FAIL anterior queda como historial de la política estricta. QA global continúa PARTIAL.
