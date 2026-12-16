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
