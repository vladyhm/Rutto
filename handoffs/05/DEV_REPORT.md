# DEV report — SPEC 05 / Captura de coordenadas con Google Maps

Productor: Developer. Fecha: 2026-12-14, America/Mexico_City.

## Alcance autorizado

El PO autorizó comenzar el desarrollo. Implementación limitada a RuttoWeb DEV. Se conservó el formulario y el contrato CRUD existentes. No se modificó API, DB, SP, datos persistentes ni configuración de Google Cloud. La clave no se copió a reportes ni salidas.

## Implementación

- `RuttoWeb/angular.json`: reemplazo de entorno solo para `development`.
- `RuttoWeb/src/environments/environment.base.ts`: valores públicos compartidos.
- `RuttoWeb/src/environments/environment.ts`: base de producción con `mapsBrowserKey` vacío.
- `RuttoWeb/src/environments/environment.development.ts`: valor de clave local exclusivamente DEV.
- `RuttoWeb/scripts/write-maps-local.mjs` y `RuttoWeb/package.json`: preparación previa a `npm start`; lee el identificador `#ID GOOGLEMAPS`, no imprime el valor y permite arrancar sin clave para conservar el formulario manual.
- `RuttoWeb/.gitignore`: excluye `src/environments/maps-local.ts`; `git check-ignore` confirmó que el archivo local queda ignorado.
- `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`, `.html` y `.scss`: carga diferida del SDK al abrir el formulario Ubicaciones, widget Places Autocomplete (New), mapa DEV con `DEMO_MAP_ID`, clic para seleccionar punto, marcador avanzado arrastrable, coordenadas a seis decimales, sincronización y centrado al editar manualmente, validación de rangos, estados de carga/error y respaldo manual. El script genera archivo con permisos solicitados `0600`; el volumen compartido lo presenta como `0700` (solo propietario).

## Verificación Developer

| Comprobación | Resultado | Evidencia saneada |
|---|---|---|
| Preparación local de Maps | PASS | `npm run prestart` generó configuración y solo imprimió confirmación genérica. Archivo local ignorado por Git. No se mostró ni registró la clave. |
| Tipos TypeScript | PASS | `./node_modules/.bin/tsc --noEmit --pretty false -p tsconfig.app.json` terminó con código 0 después de los cambios finales. |
| Sintaxis de plantilla Angular | PASS | `parseTemplate` del compilador Angular aceptó `locations-routes.component.html`; no sustituye el type-check del build completo. |
| RuttoWeb local | PASS limitado | `http://127.0.0.1:4200/` devolvió HTTP 200. Esto solo acredita respuesta del servidor, no compilación nueva ni operación del mapa. |
| API DEV existente | PASS limitado | Swagger en `http://127.0.0.1:15010/swagger/index.html` devolvió HTTP 200. No se modificó ni invocó CRUD para este SPEC. |
| Compilación Angular completa | BLOCKED | Un primer `ng build` detectó errores de tipos; se corrigieron. Los intentos posteriores de build de desarrollo y `ngc` permanecieron sin salida útil durante varios minutos al leer/compilar desde `/Volumes/Proyectos` (SMB) y se detuvieron. No hay evidencia de build Angular completo PASS. |
| Maps/Places en navegador | NO EJECUTADO | No se confirmó el control de alertas/cuotas de consumo, por lo que no se hizo una llamada real a Maps/Places. Safari disponible no tenía una sesión administrativa utilizable para abrir el formulario. |
| Responsive visual | NO EJECUTADO | Requiere compilación Angular verificable y sesión Admin en 390×844 y 1440×900. |
| Frontera API/DB | PASS por alcance | Solo se editaron archivos RuttoWeb y documentación SPEC05; no se ejecutó SQL ni se cambió código/configuración de API. |

## Dictamen

**Implementación de fuente completada; candidata todavía no verificada para uso.** La verificación estática de tipos pasa y la configuración DEV está aislada, pero el build Angular completo no terminó y el flujo con Google Maps no se probó con una llamada real. No declarar `DEV_VERIFIED`, no promover a QA y no afirmar que el mapa ya funciona en navegador.

## Seguimiento del fallo reportado en Agregar ubicación

Fecha: 2026-12-14, America/Mexico_City. El PO adjuntó una captura del alta donde el mapa aparece como no disponible y no muestra el buscador; previamente reportó que editar sí cargaba el mapa. El código anterior cargaba Maps, Places y marker en un único `Promise.all`, así que un fallo al iniciar Places o el marcador también bloqueaba el mapa. Además, el alta creaba un AdvancedMarkerElement sin un punto seleccionado.

Corrección aplicada en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`: inicializar Maps y el listener de clic antes de cargar Places; tratar Places y marker como mejoras opcionales, sin desmontar el mapa; crear el pin solo al tener coordenadas; centrar el alta en Ciudad Lázaro Cárdenas (17.962334, -102.197981). La captura manual permanece disponible.

Verificación acotada: `tsc --noEmit -p tsconfig.app.json` PASS; parser de plantilla Angular PASS; `git diff --check` PASS; el servidor local responde HTTP 200 y sirve el chunk actualizado de Ubicaciones (incluye el centro nuevo y las ramas independientes de mapa/Places). La pantalla en Safari todavía debe comprobarse; no hay evidencia de que Maps base haya inicializado después de este cambio. No se hizo una nueva llamada de consumo a Google, ni cambios de Cloud/API/DB.

## Siguiente acción

1. Developer debe completar el build y abrir el formulario en una sesión ADMIN de `localhost:4200`, una vez que el compilador responda en el volumen compartido.
2. Antes de cargar Maps/Places, verificar en Google Cloud las alertas/cuotas del proyecto `RuttoWebMaps`; no alterar restricciones ni facturación. Si no hay límite de consumo confirmado, mantener el mapa externo sin probar y usar la captura manual.
3. Después del smoke Developer, entregar candidata y evidencia a Tester para QA independiente L2, con 390×844 y 1440×900.

## Corrección confirmada — primera apertura de Agregar (2026-12-14, 21:50 America/Mexico_City)

La hipótesis anterior sobre Places/marcador no resolvía la primera apertura. Se reprodujo el fallo en Chromium contra `localhost:4200` con el SDK real de Google: al dispararse `script.onload`, `google.maps.importLibrary` aún no existía; el formulario pasaba a `unavailable`. Un instante después el SDK ya estaba disponible y una segunda llamada al loader funcionaba. Esto explica la diferencia reportada entre Agregar y Editar. La [documentación de Google](https://developers.google.com/maps/documentation/javascript/load-maps-js-api) indica usar `callback` para conocer la disponibilidad al cargar con `loading=async`.

Se corrigió `loadGoogleMapsSdk` en `locations-routes.component.ts`: esperar `callback=__ruttoMapsReady`, resolver únicamente al estar disponible `importLibrary`, y limpiar script/callback/promesa tras error o timeout para permitir reintento. No se añadieron mensajes de diagnóstico al código del producto.

Candidata de fuente: SHA-256 `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc` del componente TS. El dev server recompiló y sirvió esta candidata para el smoke. `tsc --noEmit -p tsconfig.app.json`: PASS. El build CLI completo se comprobó por separado: un intento terminó con SIGABRT/código 134 de Node sin salida de compilador; no se cuenta como PASS.

Un segundo intento del build con dos workers y memoria limitada permaneció sin salida durante varios minutos, en espera de I/O sobre la unidad compartida, y terminó también con código 134/SIGABRT. El reporte nativo del primer fallo indica un problema de liberación de memoria en el módulo de callbacks del watcher (`BUG_IN_CLIENT_OF_LIBMALLOC_POINTER_BEING_FREED_WAS_NOT_ALLOCATED`), no un diagnóstico de TypeScript. Este bloqueo de build se conserva como pendiente separado del mapa ejecutado en el dev server. El `ng serve` del PO sigue activo; `localhost:4200/catalogos/ubicaciones-rutas` respondió HTTP 200 al finalizar.

Se ejecutaron pruebas acotadas de navegador conforme a la instrucción del PO de completar las pruebas. El mapa y Places fueron reales. La sesión y el catálogo se simularon mediante respuestas interceptadas **solo en `http://localhost:4200/api/**`**, con datos sintéticos; no se interceptó Google. Cero escrituras de backend, cambios de API, DB o Cloud. Estos resultados son smoke Developer del mapa, no QA independiente ni prueba de persistencia.

| Caso del mapa | Resultado | Evidencia |
|---|---|---|
| Primera apertura de Agregar, con navegador nuevo y SDK sin cargar | PASS | Mapa y buscador disponibles; coordenadas vacías y sin pin ficticio. |
| Clic en el mapa | PASS | Ambos campos actualizados y pin en el mismo punto a 6 decimales. |
| Arrastre real del marcador con mouse | PASS | Latitud/longitud y marcador coinciden tras soltar. |
| Captura manual de Lázaro Cárdenas | PASS | `17.962334, -102.197981` sincroniza el pin. |
| Buscar y elegir Lázaro Cárdenas, Michoacán, México | PASS | Sugerencia real seleccionada por teclado; punto devuelto `17.956765, -102.194348`. |
| Abrir Editar con fixture sintético | PASS | Conserva punto inicial y pin, sin duplicar SDK. No se leyó un registro real de DB. |
| Reabrir Agregar a 390×844 | PASS | Reinicia campos, sin pin; ancho de documento 390 y modal 374, sin desbordamiento. Captura adicional tras cargar las teselas en `map-mobile.png`. |
| Bloquear SDK de forma aislada | PASS | Aviso de error; campos manuales editables. Error de red esperado por el bloqueo de prueba. |
| Retirar bloqueo y reabrir sin refrescar la página | PASS | Mapa y buscador se recuperan; un solo script. |

Resultados: [map-smoke.json](evidence/map-smoke.json). Capturas saneadas: [alta escritorio](evidence/map-add-desktop-1440x900.png), [alta móvil con teselas visibles](evidence/map-mobile.png). Los scripts de reproducción están en `RuttoWeb/tmp/map-runtime-check.cjs` y `RuttoWeb/tmp/map-smoke.cjs`, ignorados por Git y ejecutados con la herramienta de navegador local, sin añadir dependencias a la aplicación.

Safari: no se pudo automatizar porque deshabilita tanto JavaScript por Apple Events como WebDriver remoto. No se cambiaron sus preferencias. El smoke anterior se ejecutó en Chromium; no afirmar una ejecución propia en Safari. La corrección usa el callback oficial y no depende del navegador.

**Dictamen actualizado:** fallo de primera apertura reproducido y corrección del mapa verificada en navegador real. Persistencia API/DB, QA independiente L2 y build CLI completo conservan su estado pendiente. El control de cuotas/alertas de Google Cloud sigue pendiente de comprobación administrativa; no se modificó.

## Revalidación de arranque y build — 2026-12-16, America/Mexico_City

Productor: Developer. Candidata: el hash SHA-256 de `locations-routes.component.ts` sigue siendo `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc`, coincidente con la candidata del smoke de navegador anterior.

| Comprobación | Resultado | Evidencia y límite |
|---|---|---|
| `npm start` / prestart | PASS | El prestart generó la configuración DEV desde `secrets/Credenciales.env` y no mostró el valor. La ruta se corrigió porque el script buscaba `.secrets/`, que no existe en este checkout. `secrets/` y `maps-local.ts` están excluidos por `.gitignore`. |
| Build Angular producción | PASS | `npm run build` terminó con código 0; el bundle de Ubicaciones/Rutas fue generado. |
| RuttoWeb local | PASS limitado | El servidor `localhost:4200` respondió HTTP 200 y compiló en modo watch. No acredita la operación autenticada del formulario. |
| Swagger API DEV | PASS limitado | `http://127.0.0.1:15010/swagger/index.html` respondió HTTP 200. No se autenticó ni se invocó CRUD en esta corrida. |
| Suite automatizada disponible | BLOCKED | `npm test -- --watch=false --browsers=ChromeHeadless` compiló el spec existente de login, pero Karma no pudo iniciar Chrome: falta `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`. No llegó a ejecutar pruebas. No hay spec unitario de Ubicaciones/Rutas. |
| Persistencia y casos negativos | NO EJECUTADOS | No hubo sesión ADMIN comprobada ni navegador automatizable para completar alta/edición/refresh, no-resultados, cancelación y validación manual. No se escribieron datos ni se consultó contenido de catálogos. |
| Google Maps/Places | BLOQUEADO | No se confirmó límite de consumo ni alertas/cuotas; no se abrió el formulario ni se hicieron llamadas a Google en esta revalidación. |
| Frontera API/DB | SIN CAMBIOS | No se modificó API, DB, SP ni datos persistentes. |

**Incidente de manejo de clave:** una salida de herramienta de inspección de nombres de campos incluyó el valor de la clave de navegador. El valor no se copia a este reporte ni se repetirá. Como la salida puede quedar registrada, tratar la clave como expuesta y rotarla/restringirla en Google Cloud antes de nuevas llamadas. No se modificó Cloud ni se hicieron llamadas de Maps después del incidente.

**Dictamen:** build de producción y arranque local verificados. T007/T008/T012 no están completos; QA independiente L2 no ha comenzado. La clave y los controles de consumo deben resolverse antes de probar Google Maps/Places.

## Reanudación de smoke API — 2026-12-16, America/Mexico_City

El PO confirmó que el mapa y los controles de gasto/restricciones DEV ya se configuraron y ordenó conservar la clave actual en DEV. La captura compartida confirma carga inicial del mapa; no se cambiaron configuraciones de Google Cloud.

Se verificó el destino local autorizado: contenedor `mantarraya-dev-2`, imagen `mantarraya-rutto-dev:spec04-20261212`, puerto local `127.0.0.1:15010`; no se usó `mantarraya-dev`/15008 ni se consultó SQL directamente. Se probaron las credenciales de SECRET sin mostrar ni registrar usuario o contraseña. El login HTTP 200 emitió token, pero la lectura de la colección Ubicaciones, filtrada por nombre sintético único y sin recuperar filas, devolvió HTTP 403. La sesión se revocó por logout. No se hicieron POST/PUT/DELETE, no se leyeron registros de negocio y no hubo mutaciones.

**Resultado:** T007 bloqueada por autorización de catálogo; falta una sesión ADMIN sintética que el API DEV acepte. El navegador Safari está en la pantalla de inicio de sesión; Karma no puede iniciar ChromeHeadless en esta máquina. Persistencia UI, negativos pendientes y QA independiente permanecen sin ejecutar. No se atribuye la captura del PO a smoke Developer ni a QA Tester.


## Reanudación de pruebas UI reales en Safari — 2026-12-16, America/Mexico_City

Productor: Developer. Candidata `locations-routes.component.ts`, SHA-256 `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc`. El PO confirmó que la clave y los controles de gasto/restricciones ya están configurados en DEV y ordenó conservarlos. En Safari se habilitó JavaScript en Eventos Apple para automatizar la UI; al finalizar la prueba, el formulario quedó cerrado.

| Caso | Resultado | Evidencia y límite |
|---|---|---|
| Maps y widget Places reales en el formulario | PASS | Se cargaron en Safari DEV. No se alteró configuración de Google. |
| Crear ubicación sintética | PASS | POST 201, ID 30002; lectura posterior GET 200 mostró registro y coordenadas. |
| Editar sintético | PASS | Formulario restauró coordenadas persistidas; PUT 200 y GET 200 confirmaron nombre/coords nuevas. |
| Refrescar listado tras guardar | PASS | Datos actualizados visibles tras GET del catálogo. |
| Baja lógica | PASS | DELETE 204, GET 200; el registro quedó inactivo. |
| Latitud 91 / longitud 181 | PASS | Mensaje de validación; modal siguió abierto y no hubo mutación de catálogo. |
| Latitud vacía con longitud válida | PASS | Mensaje de validación; modal siguió abierto y no hubo mutación. |
| Cancelar formulario | PASS limitado | Cerró sin guardar. |
| Buscar una dirección sin resultados | NO EJECUTADO | El widget Places tiene shadow DOM cerrado y el intento sintético no produjo llamada a `places.googleapis.com` ni evento de selección. No se cuenta como caso negativo del proveedor. |
| Dos fixtures de prueba | LIMPIEZA LÓGICA PASS | IDs 30002 y 30003 inactivos. Revisión UI final: formulario cerrado, dos filas Codex-SPEC05 y cero activas. Contrato del catálogo usa baja lógica; no se ejecutó DELETE físico ni SQL directo. |

El registro ID 30003 se creó inadvertidamente cuando un Enter del widget enfocó el submit del formulario. Se detectó y se desactivó por la UI; no queda fixture sintético activo. No se informan detalles de filas ajenas ni secretos. El smoke Chromium anterior conserva PASS para clic físico, arrastre real, selección de sugerencia Places, viewport móvil, bloqueo del SDK y recuperación; esos son resultados Developer previos, no QA Tester. La ruta Safari verifica integración real UI/API en DEV para CRUD y validación, pero no sustituye la ejecución independiente L2.

**Dictamen Developer:** T007 PASS; T008/T012 parciales por el caso real de Places sin resultados pendiente. Build de producción sigue PASS según revalidación anterior. No hay QA independiente; T009/T013 pendientes. No se cambió Cloud, clave, API, DB ni SP.


## Conciliación con QA independiente — discrepancia de render Safari — 2026-12-16

El Tester registró en `TEST_REPORT.md` y `QA_COVERAGE.md` que, después de abrir Agregar y esperar 9 segundos, `mapLoadState=ready`, el SDK y el widget Places estaban presentes, pero el canvas no estaba conectado al DOM y medía 0×0. Lo clasifica como FAIL de render. En una apertura Developer posterior en la misma ventana de Safari, tras esperar 8 segundos, se inspeccionó visualmente el formulario: el mapa y teselas se veían. `mapLoadState=ready`, `mapInstance` existía y `mapCanvas.nativeElement` estaba conectado con 456×210 px y contenido DOM. No se conserva captura de esta revisión; no anula el FAIL del Tester. La discrepancia entre las ejecuciones queda sin causa identificada; el Developer sí vio mapa cargado en su apertura, pero no declara el resultado estable ni cierra el FAIL independiente.

El Tester sí ejecutó coordenadas fuera de rango y Cancelar: el formulario permaneció abierto, no agregó filas y Cancelar cerró sin guardar (PASS). No ejecutó búsqueda, selección, click/drag, fixture CRUD ni responsive. QA L2 no aprobado. Acción siguiente: Developer reproduce y diagnostica el ciclo de vida/rendereado del canvas en Safari y entrega candidata repetible; después Tester retesta con sus propios datos.


## Mejora visual de modal — 2026-12-16, America/Mexico_City

Solicitud PO: ampliar el popup de alta y edición de Ubicación para dar más espacio al mapa. Cambio localizado en `locations-routes.component.scss`: `#locations-routes-modal .modal-dialog` usa `max-width: 720px`; `.location-map-viewport` y canvas pasan de 210 a 260 px de altura mínima. En móvil se conserva el ancho disponible del modal y la altura móvil existente del mapa. No se cambiaron datos, API, DB, SP ni Cloud.

Nueva identificación de candidata: TS SHA-256 `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc`; SCSS SHA-256 `9851e4d63747b723f8d6a6e93196f5e2423ab16a80ed4ec4e722863c57836986`. `npm run build`: PASS, código 0. En Safari, ventana restaurada a 1920×1080 (viewport 1920×990), Agregar abrió con modal de 720 px; estado Maps `ready`, canvas conectado de 676×260 y contenido del SDK. Se cerró con Cancelar sin guardar. La QA independiente anterior corresponde a la versión CSS previa y debe repetirse; en esa versión se reportó mapa 0×0 en una de las sesiones.

**Siguiente acción:** Tester debe retestar la candidata actual en 390×844 y 1440×900; confirmar ancho del panel, visibilidad del mapa, ausencia de overflow y estados/acciones; repetir los casos funcionales afectados.


## Estado final del retest visual y límite de input Safari — 2026-12-16

QA independiente confirma visualmente el mapa en la nueva candidata a 390×844 (dialog 374×828, viewport mapa 332×190, superficie 330×190) y 1440×870 (dialog 720×814, viewport 678×260, superficie 676×260). Teselas, localidades, atribución y controles visibles; sin overflow horizontal. macOS no permitió el viewport exacto 1440×900. Los FAIL anteriores por consultar un `<canvas>` nativo quedan corregidos: Maps renderiza en divs.

QA también pasó validación/cancelación, fallback manual, alta/edición/refresh y baja lógica de su propio fixture UBI-30004, que permanece Inactiva. No logró poner foco interno en Places ni ejecutar puntero físico; no hizo búsquedas/selecciones ni simuló clic/arrastre por DOM. Safari tiene «JavaScript en Eventos Apple» habilitado, pero «Permitir automatización remota y agentes externos» está deshabilitado; para cerrar esas pruebas L2 se requiere habilitar temporalmente WebDriver Safari. No se cambió esa preferencia en esta tarea. La búsqueda Places sin resultado y el SDK fallback independiente siguen sin dictamen Tester.


## Inicio Angular desde raíz del repositorio — 2026-12-16

El PO reportó `ENOENT` al ejecutar `npm start` desde `RuttoSystem`, que no tenía `package.json`. Se agregó un paquete raíz privado con un solo script `start` que delega a `npm --prefix RuttoWeb start`, y se documentó el comando en `README.md`. El comando root ejecutó el `prestart` de RuttoWeb, lanzó `ng serve`, completó compilación de desarrollo y dejó el servidor en watch en `http://localhost:4200/`. Verificación HTTP: 200. `RuttoWeb/node_modules/.bin/ng` existe; no se instalaron paquetes ni se añadió lockfile en la raíz.
