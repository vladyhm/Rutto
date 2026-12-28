# SPEC010 · entrega Developer actual

Corte 2026-12-26 America/Mexico_City. Candidata local, sin despliegue ni migración persistente. El historial inferior corresponde a la candidata previa.

## Cambios

- T003/T004: sesión web admite permiso efectivo de Operadores y Unidades para vincular. Se revalida en SQL por aplicación, rol, pantalla y compañía. El rol Administrador conserva la administración ordinaria existente.
- T005: alta/edición muestran el selector cuando hay permiso de vínculo. Un usuario con permiso solo de vínculo edita la asociación en un operador existente y conserva los demás campos. El servidor rechaza cambios mixtos no autorizados.
- T011/T012: smoke SQL sintético de permiso, revocación, aislamiento, elegibilidad, vínculo, desvinculación sin revocar membresía, resolución móvil y rechazo de PUT mixto.
- API [SPEC010-api.patch](api/SPEC010-api.patch) SHA256 6f1f59c6affc409cb6bcb47a4ff0acda36713d0a4aaef55b1b77a1b0fc3f532a. Baseline de fuente de preflight SPEC09 rev.2, con [hashes por archivo](api/BASELINE-SHA256.txt). Parche verificado con git apply en copia aislada. La versión pre-screen se conserva como histórico.
- DLL de build Release SHA256 488f41e191ba148d07d5a19a956ea09021b443d22e786098dedd21f08dad9ceb. El archivo privado de licencia se utilizó mediante SixLaborsLicenseFile sin copiar su contenido.

## Verificación técnica

- Angular npm run build correcto. API .NET 8 Release 0 errores, 50 advertencias del proyecto compartido.
- Cinco pruebas locales de identidad y restricciones de CatalogScope correctas. Cubren estructura de claims, sin sustituir la autorización SQL.
- [Smoke SQL](sql-screen-permission-smoke-rollback.sql) ejecutado en MarVirtualDb_Dev dentro de transacción externa con fixtures sintéticos. Permiso de pantalla sin rol Administrador, lista de compañías, rol revocado, selector, vínculo y desvinculación, operación móvil y rechazo de cambio mixto verificados. Baseline de definiciones y ausencia de tabla nueva comprobados después del rollback. Las inserciones pueden consumir valores IDENTITY aunque se reviertan las filas.
- [Runner SQL](sql-runner/Program.cs) limita destino a MarVirtualDb_Dev, exige tabla nueva ausente, aplica los cuatro archivos de prueba en transacción y compara definiciones tras rollback. Requiere conexión DEV autorizada por entorno sin imprimirla.

## Límites y siguientes entregas

- Sin prueba HTTP autenticada ni navegador integrado con esta candidata. No hay QA independiente.
- T010 requiere inventario de asignaciones iniciales aprobado antes de activar. No se infieren ni se escriben membresías reales.
- T013 requiere acceso autorizado al proyecto RUTTOAPP para integrar selección y renovación. La API y el contrato móvil están preparados.
- T006 queda parcial hasta reunir cliente móvil e inventario. No activar migración ni publicar. T007 y cierre siguen pendientes.

## T006 · preparación independiente completada

Coordinator y Developer ejecutaron en este ciclo la preparación local disponible. [LOCAL_CANDIDATE.json](LOCAL_CANDIDATE.json) registra hashes de fuentes, SQL, parche, build Angular y DLL Release. [Verificador](verify-local-candidate.py) comprobó los hashes, incluida la DLL local. La candidata sigue parcial hasta integrar RUTTOAPP y las asignaciones aprobadas.

La prueba de reversión detectó que la definición anterior de Mobile_RequireOperator del rollback correspondía a una versión previa. Se restauró desde la definición efectiva DEV de SPEC09 rev.3, validada contra su hash de guardia. Se conserva el objeto mediante ALTER. El runner verificó la reversión SQL en una transacción externa, con coincidencia de definiciones al normalizar CREATE/ALTER para ese procedimiento y restauración exacta del estado tras rollback externo. Se repitió el smoke funcional con baseline restaurada.

[Preparador SQL](prepare-sql-staging.py) genera los archivos para los modos smoke y reversal sin conectarse a la DB. El runner requiere conexión DEV autorizada por entorno. No se activó la candidata ni se modificaron datos persistentes. Para activar, verificar nuevamente hashes de procedimientos y preservar asignaciones existentes.

## Historial de candidata anterior

# SPEC010 · entrega Developer

Corte 2026-12-26, America/Mexico_City. Candidata local, sin publicación del API ni migración permanente.

## Entrega

- Angular incorpora Usuario de aplicación opcional en alta y edición de Operadores. El selector consulta solo cuentas RUTTOAPP habilitadas en la compañía, con rol Operador y sin otro operador asignado. Conserva el vínculo al editar y pide confirmar cambios o desvinculación.
- API candidata reutiliza catálogo de operadores, agrega consulta de opciones y valida compañía, rol y unicidad mediante procedimientos. El vínculo no concede permisos a una cuenta.
- Se preparó sesión por compañía para RUTTO y RUTTOAPP, selección cuando hay varias compañías, renovación con revalidación y resolución móvil por compañía. Google web conserva la validación del proveedor y revalida la pertenencia.
- Parche API [SPEC010-api.patch](api/SPEC010-api.patch), generado contra la copia aislada SPEC09 rev.2, baseline local ca96171480905862de9ec79f8f77110d145148c1. SHA256 89781f0e01dc4f32955e459c23a90f9906d671839a4199daba0451d5adccf3c8. Aplicar únicamente sobre fuente coincidente y revisar diferencias antes de publicar.
- Migración 003 y procedimientos en db/procedures/rutto/multiempresa. El código móvil requiere enviar el token de compañía emitido por la API. Si hay varias compañías, el cliente móvil debe mostrar las opciones y enviar selectionToken y companyId a POST /api/Auth/login/company. La adaptación del cliente móvil se mantiene pendiente fuera de este repositorio.

## Verificación técnica

- npm run build Angular correcto.
- dotnet build Release net8 correcto, con licencia privada SixLabors por MSBuild. 0 errores, 50 advertencias en el proyecto compartido.
- Preflight SQL y [smoke sintético](sql-smoke-rollback.sql) ejecutados en MarVirtualDb_Dev dentro de una transacción externa con rollback. Compilaron migración y procedimientos; se verificaron dos compañías web, aislamiento móvil, filtro del selector, alta vinculada, disponibilidad al editar, autorización móvil y desvinculación. Se confirmó ausencia de la tabla nueva tras rollback. La inserción de prueba consume valores IDENTITY aunque se reviertan las filas.
- No se ejecutó login HTTP, prueba de navegador ni QA independiente. No se publicaron contenedores ni se modificaron asignaciones persistentes de seguridad.

## Condiciones de publicación

Preparar el inventario de relaciones históricas y aprobar asignaciones concretas web y móvil por compañía. No habilitar usuarios en todas las compañías ni inferir acceso web desde un operador. Preparar despliegue coordinado de API, SQL y clientes. La tabla compartida inicialmente estará vacía y activarla sin asignaciones bloquearía el acceso RUTTO. Capturar respaldos y hashes de procedimientos y versión de API antes de aplicar.

Para revertir, retirar primero la candidata de API y clientes, restaurar los procedimientos de rollback-baseline.sql y retirar los nuevos con rollback-new-objects.sql después de verificar dependencias. La migración down se niega a eliminar relaciones existentes. Las asignaciones requieren un plan aprobado de conservación o reversión selectiva.

## Inventario de solo lectura

En MarVirtualDb_Dev se observó una compañía activa con RUTTO o RUTTOAPP, cero operadores activos con UserId y cero candidatos históricos móviles verificables por vínculo. No se infirió acceso web ni se modificó ninguna cuenta. Antes de activar el modelo hay que identificar explícitamente administradores web y usuarios móviles autorizados para cada compañía.

## Contrato de pantalla

El modal selecciona un usuario existente. Al guardar, operatorUserId vincula el usuario; clearUserLink=true desvincula. Omitir ambos conserva la relación. La pantalla no crea cuentas, roles ni autorizaciones de compañía. Si el usuario aún no pertenece a la compañía para RUTTOAPP, deberá habilitarse por el canal autorizado de administración de seguridad antes de aparecer.

## Corrección de visibilidad del selector · 2026-12-27

El formulario ocultaba el selector si la sesión no incluía canManageOperatorLinks. Se muestra ahora en alta y edición, deshabilitado con explicación cuando falta el permiso. El backend conserva la autoridad sobre el vínculo. Build Angular y diff-check correctos.

Swagger RAG-RUTTO en 15010 expone operadores y operadores/{id}, sin usuarios-disponibles. El GET sin autenticación al selector respondió 405. La API candidata SPEC010 y la migración siguen sin activar. Se requiere integración coordinada y una sesión nueva con permiso de pantalla para probar la selección real. Sin cambios persistentes ni despliegue.

## Preflight de publicación solicitado por PO · 2026-12-27

- API SPEC010 con permiso de pantalla compilada en Release con licencia privada válida. DLL SHA256 488f41e191ba148d07d5a19a956ea09021b443d22e786098dedd21f08dad9ceb. Manifiesto local actualizado y verificado. Sin corte de servicio.
- Baseline efectivo DEV: mantarraya-dev-2/15010, DLL bd22c1eb95c3ab9895be2e4e014424c42e664eabb4dd047c222b7682f600504c.
- Consulta de solo lectura en MarVirtualDb_Dev: tabla UserCompanyApplications ausente, una compañía activa RUTTO/RUTTOAPP y un usuario web con permiso de pantalla. Inventario privado propuesto con dos combinaciones candidatas. Son propuestas, no pertenencias aprobadas.
- Publicación detenida antes del corte. La API candidata requiere la migración 003 y asignaciones aprobadas. Activar la migración vacía bloquearía sesiones existentes. No se modificó DB ni contenedor. Se conserva rollback del contenedor efectivo.
- T013 sigue pendiente de acceso autorizado al cliente móvil. Tras aprobación del inventario, preparar corte coordinado DEV, comprobar permisos y rollback, y ejecutar QA independiente sobre candidata integrada.

## Publicación DEV · aprobación PO «adelante»

- API y SQL activados en mantarraya-dev-2/15010. DLL 488f41e191ba148d07d5a19a956ea09021b443d22e786098dedd21f08dad9ceb. Recibo DEV_DEPLOY_RECEIPT.json.
- Preflight detectó un administrador activo sin pantalla que no figuraba en la propuesta inicial. Se preservó su acceso existente a la compañía predeterminada comprobada en la configuración efectiva. No se concedieron roles ni permisos de pantalla nuevos. Inventario privado final de tres relaciones.
- Ensayo SQL con rollback correcto. Migración 003, procedimientos y tres relaciones aplicados en transacción. Verificación posterior de las tres pertenencias, selector con una opción y denegación sin permiso de pantalla correctas. Swagger 200 y selector sin token 401, también a través del proxy Angular.
- Original SPEC09 conservado detenido como mantarraya-dev-2-spec09-rev2-rollback. Baseline y herramientas de reversión privados en ~/.codex/rutto-spec10-publish-B1coRC. La reversión SQL exige que las tres relaciones sigan intactas y que no existan vínculos nuevos de operadores. Si cambió algún dato, revisar la reversión selectiva antes de actuar.
- Falta verificar login y selección mediante navegador autenticado. El cliente móvil continúa pendiente de T013. No hay dictamen QA independiente.

## Verificación de flujo en Safari · posterior a publicación

- Safari DEV: alta y edición muestran Usuario de aplicación. En la sesión abierta el selector permanece deshabilitado. Se recargó la aplicación, se restauró la sesión y se repitió edición con el mismo resultado.
- La sesión muestra acciones de Administrador. El preflight DEV identificó un administrador web activo sin asignación explícita de la pantalla Operadores y un usuario de otro rol con pantalla asignada. El permiso de vínculo se calcula por RoleScreens. No se modificaron roles ni se enlazaron cuentas desde el navegador.
- La verificación positiva SQL del rol con pantalla y la negativa del administrador constan en DEV_DEPLOY_RECEIPT.json. No hay una cuenta sintética RUTTO con pantalla confirmada en el archivo local de credenciales. No se usaron credenciales de otros proyectos.
- Flujo navegador completo de selección/guardado pendiente con cuenta QA autorizada y fixtures propios. Resultado técnico parcial, sin dictamen independiente.

## Corrección de sesión móvil · candidata pendiente de despliegue

- Causa raíz del 403 reportado en T007: MobileJourneyScope.FromClaims exigía applicationCode RUTTO, aunque el login móvil emite RUTTOAPP.
- Cambio mínimo en MobileJourneyContracts.cs: exigir RUTTOAPP. Se conservan rol Operador e identificadores válidos de compañía, usuario y aplicación. La política RuttoMobileOperator usa el mismo método. El repositorio sigue enviando el contexto a los procedimientos existentes.
- [Parche](api/SPEC010-mobile-claim-fix.patch), SHA256 2ca76d6df858fb860a52e47fc632ef773dd143e183fa3f1f36a7e11ba84e7138. Aplicabilidad comprobada sobre la fuente base. Comparación de fuentes: un archivo cambiado.
- Release net8 compilado con licencia privada SixLabors por la ruta oficial. Cero errores y advertencias de licencia. DLL SHA256 0cc4ace50021ceee970a018409aa5a694966b0ef0530112698778d4e89061551.
- Comprobación focal de la función de claims: RUTTOAPP y rol Operador válidos, comparación sin distinción de mayúsculas, rechazo de RUTTO y otra app, rol incorrecto e identificadores inválidos. Ejecutada con runtime local .NET 9 mediante roll forward. Compilación de destino net8 correcta.
- DLL candidata privada en /Users/snivper/.codex/rutto-spec10-mobile-fix-1s941ysd/release/Mantarraya.Auth.Api.dll. No se modificaron DB, permisos ni contenedores. Sigue pendiente activar la candidata y retest HTTP independiente en DEV.

## Activación de corrección móvil DEV

DLL 0cc4ace50021ceee970a018409aa5a694966b0ef0530112698778d4e89061551 activa en 15010. Swagger y 401 sin token verificados. SQL intacto. Rollback preservado como mantarraya-dev-2-spec010-r1-rollback. Ver DEV_DEPLOY_RECEIPT.mobile-fix.json. Retest independiente SC-005 solicitado.

## Diagnóstico de 503 móvil · candidata local

- Tras el ajuste RUTTOAPP, Tester reportó 503 en jornada actual para A/B. El controlador devuelve 503 cuando faltan nombre de usuario o compañía, o ante una excepción SQL no recuperable.
- Inspección DEV de solo lectura confirmó que el procedimiento proyecta UserName desde security.Users.Name, columna nullable. Las 13 columnas y tipos corresponden al DTO. El procedimiento de autorización no emite resultsets. La consulta agregada no encontró operadores activos al terminar los fixtures, por lo que la causa del 503 de A/B queda pendiente de corroborar con evidencia del Tester.
- Candidata local con fallback de presentación al claim autenticado unique_name/ClaimTypes.Name único si el nombre está vacío. Se conserva la validación de compañía y autorización SQL. No se alteraron permisos, DB ni contenedores.
- [Parche](api/SPEC010-mobile-display-name.patch) comprobado sobre fuente de la DLL activa. Release con licencia privada oficial, SHA256 5dba0c738fbd3319233911c58269f15c84d07ff2cb96aec1ad23f5fde0d35f30. Nueve pruebas locales del controlador y claims con repositorio simulado correctas. Runtime local .NET 9 con roll forward para destino net8.
- Pendiente confirmar el origen con fixture del Tester y validar HTTP en DEV tras publicación autorizada. No se declara QA PASS.

## Activación de fallback de nombre móvil DEV

La consulta Dapper tipada devolvió UserName nulo y CompanyName presente en fixtures A/B. El controlador respondía 503 al faltar UserName. Se publicó fallback al claim autenticado validado cuando falta el nombre, conservando rechazo si falta compañía. DLL 5dba0c738fbd3319233911c58269f15c84d07ff2cb96aec1ad23f5fde0d35f30. SQL intacto, rollback mantarraya-dev-2-spec010-r2-rollback. Swagger 200 y 401 sin token. Retest independiente solicitado.

## Verificación focal web Google · dobles locales

- Ejecutadas 8 pruebas Node con los servicios Angular reales y dobles explícitos de HTTP, Google Identity, navegador y almacenamiento. Sin credenciales reales ni tráfico externo.
- PASS local del desafío y nonce entregado al proveedor simulado, callback, selección de compañía, rechazo de selección inválida, rotación de token, concurrencia de renovación, fallo de renovación y rechazo de rol/aplicación incorrectos. Una respuesta tardía no sustituye la sesión nueva.
- TypeScript estricto correcto con `tsc -p tsconfig.auth-tests.json`. Reproducir desde RuttoWeb con `node scripts/test-auth-flow.mjs`.
- Límite importante. No se verificaron Google Identity real, firma/validación de credenciales en servidor ni integración HTTP real. Este resultado de desarrollo no sustituye QA independiente de SC006.
- Observación adicional. La respuesta de un login supersedido se descarta sin revocar su refresh token en este flujo. La sesión nueva permanece intacta en la prueba local. Se registra para revisión de seguridad, sin modificar comportamiento productivo.

## Corrección local de login supersedido

- Confirmado que acceptLoginResponse descartaba la respuesta tardía antes de que storeResponse pudiera revocar el token emitido.
- El descarte ahora solicita revocar únicamente el refresh token de esa respuesta mediante el mecanismo de logout existente. Una selección de compañía supersedida no modifica sesión ni solicita revocación.
- Regresión con dobles comprueba que se envía el token anterior al logout y que la sesión y almacenamiento nuevos permanecen intactos. 9/9 pruebas locales PASS, TypeScript y build Angular PASS.
- La revocación se solicita con el manejo de errores existente y no se comprobó contra API real. Sin despliegue ni cambios de DB.

## Corrección local de selección de compañía supersedida

- Confirmadas las dos carreras reportadas. La respuesta anterior podía borrar la selección vigente o restaurar una sesión tras cancelar.
- Antes de almacenar la respuesta se comprueban generación e identidad de la selección. Una respuesta obsoleta solicita revocar solo su propio token y termina con COMPANY_SELECTION_SUPERSEDED. El login ignora esa cancelación y evita navegar por una respuesta obsoleta.
- Tres regresiones cubren selección nueva, cancelación en vuelo y sesión nueva conservada con revocación exclusiva del token anterior. 12/12 pruebas con dobles PASS, TypeScript estricto, build Angular y diff-check PASS.
- Sin llamadas reales, cambios de DB o despliegue. Revocación real pendiente de verificación integrada.
- Protección adicional comprobada. Si la respuesta antigua contiene el mismo refresh token que la sesión activa, no se solicita su revocación. Regresión con token compartido correcta. Total actualizado a 13/13 pruebas PASS y build/tsc correctos.

## Corrección de navegación por pantalla · local

- Se retiró la propuesta SQL 012 y sus pruebas. La autorización SQL existente por roles/pantallas permanece intacta, sin excepción nueva para Administrador.
- Menú lateral y acceso directo del panel muestran Operadores y Unidades solo con canManageOperatorLinks vigente. El guard de esa ruta exige el mismo indicador, incluido para Administrador. La API sigue comprobando RoleScreens y compañía al vincular.
- Administrador con pantalla asignada puede vincular. Sin pantalla no ve el acceso ni puede abrir la ruta. La autorización administrativa de otros campos y pantallas permanece sin cambios.
- 14/14 pruebas locales PASS, incluyendo guard y menú con dobles para administrador con/sin pantalla y otros roles con/sin pantalla. TypeScript, build Angular y diff-check correctos. Sin cambios de DB, permisos o despliegue. La verificación integrada requiere sesión actualizada.

## Corrección de acceso al selector · DEV

- Causa: la navegación administrativa existente permitía abrir la pantalla, pero OperatorScreen_Access exigía una fila RoleScreens también para ese administrador. Se alineó la función con la autorización efectiva de navegación ya existente, conservando pertenencia activa de aplicación y compañía y la asignación de pantalla para otros roles. No se modificaron roles, pantallas ni usuarios.
- Aplicada únicamente la definición versionada 012 en MarVirtualDb_Dev. Preflight y reversión probados en transacción con rollback; definición activa SHA256 241020FE92565200C1FD531666C6636C67F1CCF1BFE7FF674DACC806FEBBD7A7. Fuente 010_access sincronizada. Sin cambios de contenedor ni producción.
- Login real de la cuenta solicitada desde SECRET: HTTP 200, selector habilitado, listado HTTP 200 con una cuenta elegible. Safari DEV: alta y edición muestran la cuenta; selección en alta comprobada y cancelada sin guardar. No se expusieron credenciales ni tokens. Verificación técnica, sin dictamen QA independiente.

## T007 · corrección de regresión de autorización 012

- QA focal detectó acceso de Administrador sin RoleScreens. Se restauró OperatorScreen_Access mediante 012.down únicamente en MarVirtualDb_Dev. Preflight con transacción externa y rollback correcto; hash restaurado F2608ED2D1F861B71E9ED624B615C5660FB6231931B9302F7AA8A54C725AA126. 012.up queda bloqueada como supersedida.
- Fuente 010_access, guard Angular y menú alineados con canManageOperatorLinks / RoleScreens. No se modificaron asignaciones, permisos compartidos ni producción.
- Smoke SQL sintético con rollback confirmó rechazo de administrador sin pantalla, acceso del rol con pantalla, selección/vínculo y revocación. Build Angular, TypeScript, 14/14 pruebas locales y diff-check PASS.
- Consulta DEV de solo lectura de la cuenta indicada: una membresía web activa, cero accesos efectivos a pantalla. La cuenta no podrá usar selector al renovar sesión. Para habilitarla hace falta decisión PO sobre la asignación normal de pantalla al rol existente y su impacto compartido. No se aplicó esa asignación.
- Entrega para retest independiente T007 sobre autorización por pantalla; no se declara QA PASS.

## Reversión solicitada por PO · selector DEV

- Restaurada la definición de acceso previa en MarVirtualDb_Dev, hash 241020FE92565200C1FD531666C6636C67F1CCF1BFE7FF674DACC806FEBBD7A7, con preflight transaccional y reversión disponible. Fuente 010, guard y menú sincronizados. Sin cambios de asignaciones ni producción.
- Decisión y riesgo registrados en FARO_DECISIONS.md. Se conserva el dictamen QA histórico.
