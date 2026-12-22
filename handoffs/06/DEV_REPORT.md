# DEV Report — SPEC 06 Operación en curso

**Rol**: Developer  
**Fecha/zona**: 2026-12-16 · America/Mexico_City  
**Estado**: EN_DESARROLLO · RuttoWeb y API compilan en local; sin candidata DEV integrada
**Autorización**: PO indicó “Listo inicia con el desarrollo”. Alcance limitado a SPEC 06 y DEV; no producción.

## Preflight

| Área | Evidencia | Resultado y límite |
|---|---|---|
| RuttoWeb | Checkout en rama `main`; `RuttoWeb/package.json` y `node_modules` presentes. Implementación local en `features/operations/`; `git diff --check` sin errores. | Disponible para trabajo Angular independiente. La base ya contiene cambios locales previos de SPEC05; se conservan. |
| API DEV | `docker ps` muestra `mantarraya-dev-2`, imagen `mantarraya-rutto-dev:spec04-20261212`, bind `127.0.0.1:15010->8080`, activo. | Identidad de imagen/puerto coincide con handoff histórico; este turno aún no revalidó Swagger. |
| Source API | El checkout compartido `/Volumes/Proyectos/API_dev` está en `codex/spec014-role-screen-link` y tiene cambios ajenos. Se creó `/Users/snivper/.codex/worktrees/spec06-operacion-en-curso/API_dev` en `codex/spec06-operacion-en-curso`, desde `229e198`. | T001 resuelto mediante worktree aislado; el checkout compartido permanece intacto. No se fusionó ni publicó la rama. |
| API local | `dotnet build Mantarraya.Auth.Api.csproj --no-restore -v:q` en el worktree terminó con 0 errores. | Build PASS. Presenta 51 advertencias heredadas (incluyen licencia de ImageSharp y nulabilidad); ninguna bloqueó la compilación. No se desplegó. |
| DB DEV | No hay `sqlcmd`; el contenedor `mantarraya-dev-2` y Swagger DEV responden. Una consulta solo de metadatos ejecutada en el contenedor con el catálogo configurado y `ApplicationIntent=ReadOnly` verificó que el catálogo coincide y que existen `Ubicacion`, `Ruta`, `Jornada`, `Viaje`, `EventoJornada` y `Ubicacion.Activa`. El túnel SSH alterno falló por validación de host key; no se desactivó ni modificó `known_hosts`. | Esquema objetivo DEV verificado por metadatos read-only; no se leyeron filas ni se hicieron escrituras. `Ubicacion.Activa` está en DEV aunque falta en la migración local 001; la migración histórica está desfasada. Confirmar restricciones/valores iniciales antes de aplicar scripts. |
| Google Maps/Places y Routes | SPEC05 carga Maps JavaScript/Places en el navegador. SPEC06 agrega Routes `ComputeRoutes` server-side, con configuración separada. En la consola autenticada del proyecto ElFaroMV, la ficha Routes mostró “Habilitar esta API”; la sesión después pasó a un diálogo de protección de clave y no se guardó ningún cambio. `gcloud` no está disponible. | La ficha indica Routes no habilitada al momento de la lectura, sujeto a reconfirmar al salir del flujo actual. Proyecto/billing, clave dedicada/restricción definitiva/cuotas/alertas no verificados; cero llamadas Google. No reutilizar clave browser. |
| Build Angular | `npm run build --prefix RuttoWeb` terminó con `Application bundle generation complete`; salida `RuttoWeb/dist/angular`. | Build local PASS. No comprueba endpoints API operativos ni conexión con DEV. |
| Swagger local | Host HTTP temporal del test runner generó `RAG-RUTTO/swagger.json`; los endpoints y paths del grupo se comprobaron sin invocar repositorios. | Verificación local PASS; no implica publicación en API DEV. |
| Navegador/servidores | Safari ya tenía RuttoWeb autenticado en `localhost:4200`; se verificó menú y ambas rutas. La pantalla de viajes mostró error recuperable al consultar el endpoint de viajes, aún no publicado en DEV. | Smoke de navegación PASS; smoke de operaciones bloqueado. El `npm start` adicional no arrancó porque 4200 ya estaba ocupado; no se detuvo ese proceso. |

## Cambios en curso

- **Completado en RuttoWeb**: quitar entrada manual de distancia/duración del modal Ruta; dejar mensaje de cálculo/espera, omitir esos campos del payload y mostrar errores recuperables.
- **Completado en RuttoWeb**: servicio Angular tipado, selección de recursos click/drag, armado y confirmación de viaje contra contrato, lista de viajes, Jornadas/Eventos de solo lectura, rutas protegidas, links de navegación y estilos responsivos.
- **Completado en el worktree API aislado**: cliente Google Routes server-side configurado por `GoogleRoutes:ApiKey` (sin valor ni clave en Angular), cálculo de estimado en POST/PUT existentes de Ruta solo al crear o cambiar extremos, endpoints de viaje/jornada/eventos, DTOs y repositorios de procedimientos.
- **Completado en RuttoSystem DB**: procedimientos versionados para confirmar/listar viajes, listar jornadas y leer eventos; no crean tablas ni alteran esquema. Los scripts no se aplicaron ni se ejecutaron contra DB.
- **Verificación**: build Angular local PASS; build API local PASS; siete pruebas locales SPEC06 PASS (cliente Routes simulado y Swagger temporal, sin red Google ni conexión DB). `git diff --check` se corrió en ambos repositorios y no reportó errores.
- **Smoke visual**: Safari mostró las dos pantallas tras expandir la barra lateral. La selección por clic llenó el bloque y calculó el fin con los 90 minutos guardados. El arrastre no se pudo confirmar con Safari; no se hizo clic en Confirmar Viaje ni se persistieron datos.

## Bloqueos y siguiente paso

- Por instrucción del PO, continuar T021 para viajes/jornadas/eventos en DEV con datos sintéticos, sin bloquearlo por la configuración/egress de Routes. Antes de aplicar los procedimientos operativos, reconfirmar el esquema DEV, módulos existentes y constraints relevantes, y dejar plan transaccional/rollback; no se autorizan escrituras fuera de esos procedimientos/fixtures DEV.
- El cálculo Google Routes queda diferido: no incluir/invocar `GoogleRoutesClient` ni cambiar el guardado de Ruta en esta candidata. Para reanudarlo, verificar proyecto, billing, clave server-side, Routes habilitada, egress estable, cuota y alertas.
- Coordinator debe conservar la integración en el worktree aislado y resolver cómo integrar la rama sin sobrescribir los cambios pendientes de SPEC014 en el checkout compartido.
- Después: Swagger de la candidata integrada, smoke Developer y QA L3 contra datos sintéticos propios; ningún resultado local se reporta como integración DEV.

## Revisión del fallo reportado en Programación de Viajes

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- Safari en `localhost:4200/operacion/programacion-viajes` carga los catálogos (operadores, rutas y camiones), pero muestra el error genérico al confirmar y listar viajes.
- El contenedor API activo es `mantarraya-dev-2`, imagen `mantarraya-rutto-dev:spec04-20261212`, publicado en `127.0.0.1:15010`.
- GET a `/swagger/RAG-RUTTO/swagger.json` respondió 200 y listó 8 rutas, todas de catálogos; ninguna de viajes, jornadas o eventos.
- GET a `/api/rutto/operacion/viajes` y `/api/rutto/operacion/jornadas` respondió 404. El Angular solicita esas rutas y POST `/api/rutto/operacion/viajes` para confirmar.
- Diagnóstico: el código SPEC06 de operaciones existe en el worktree aislado, pero no está integrado/desplegado en el API DEV. La clave de Maps del navegador no explica este 404. No se ejecutó POST ni hubo escritura en DB.
- Límite: el endpoint de eventos no se probó directamente; su ausencia también se refleja en Swagger. La lista/confirmación requiere integrar esos endpoints y procedimientos en una candidata DEV, previa reconfirmación del esquema y plan transaccional/rollback. El cálculo Routes queda fuera de esta candidata.

## Publicación SPEC06 en DEV

**Fecha/zona**: 2026-12-17 · America/Mexico_City

- **Autorización/destino**: PO autorizó publicación sin nueva aprobación. Se reemplazó únicamente `/app` del contenedor `mantarraya-dev-2` (15010); `mantarraya-dev`/15008 permaneció Up y sin cambios. Imagen declarada del contenedor conserva etiqueta `mantarraya-rutto-dev:spec04-20261212`; la candidata efectiva es el DLL copiado a ese contenedor. SHA-256 de `Mantarraya.Auth.Api.dll`: `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`.
- **Base DEV**: conexión SQL read-only confirmó `MarVirtualDb_Dev` y tablas `RUTTO.Jornada`, `Viaje`, `EventoJornada`, además de FKs/PK/unique constraints; `Catalog_RequireAdministrator` existe. No hay checks ni defaults de estado y no existían procedimientos de operación. No se leyeron filas.
- **Cambios DB**: se aplicaron cuatro SP ya versionados: `Operacion_Viaje_Confirm`, `Operacion_Viaje_List`, `Operacion_Jornada_List`, `Operacion_EventoJornada_List`. No se crearon tablas ni se escribieron filas. Rollback: ejecutar `DROP PROCEDURE` solo para esos cuatro nombres (ausentes antes de esta publicación).
- **API**: GET `/swagger/RAG-RUTTO/swagger.json` devuelve 200 y anuncia las rutas de viajes, jornadas y eventos. GET sin autenticación a viajes, jornadas y eventos devuelve 401, confirmando rutas protegidas registradas en vez del 404 anterior.
- **RuttoWeb**: se corrigieron los estados de error: conteo pasa a “no disponibles”, no se presenta empty state junto al error y se agregaron botones Reintentar para viajes, jornadas y eventos; 404 tiene texto de servicio no disponible, sin culpar a conexión genérica. `npm run build --prefix RuttoWeb` PASS y `git diff --check` limpio.
- **Build API**: `dotnet build` y `dotnet publish -c Debug` PASS; 0 errores y 51 advertencias de nulabilidad/licencia preexistentes. Se retiró registro/inyección del cliente Google Routes de la candidata; no hubo llamadas Google.
- **Límites**: no se ejecutó confirmación POST ni se leyeron datos empresariales; smoke autenticado queda pendiente. Tester no ha ejecutado QA independiente. No se declara `DEV_VERIFIED`/`QA_PASSED`.

## Smoke de lectura autenticado en Safari

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Entorno**: Safari con RuttoWeb en `http://localhost:4200`; sesión ya abierta en la aplicación. Se usó Web Inspector > Red para observar solicitudes GET, incluyendo refresh explícito de Jornadas/Eventos y carga de Programación de Viajes. Las solicitudes salen desde el host local; no se expuso token ni cabeceras de autenticación.
- **Viajes**: GET `viajes` → HTTP 200; respuesta 677 B. La vista terminó con un registro y sin alerta de error.
- **Jornadas**: GET `jornadas` → HTTP 200; respuesta 506 B. La vista terminó con una jornada abierta.
- **Eventos**: GET `eventos` → HTTP 200; respuesta 214 B. La vista indica que no hay eventos registrados para la jornada seleccionada.
- **Límites**: las vistas y status 200 quedaron visibles en Web Inspector; no se exportó HAR ni se incluyó el cuerpo de respuesta para evitar datos identificables. No hubo POST, confirmación de viaje, escritura en DB ni llamada a Google Routes. Esto es smoke técnico del Developer, no QA independiente. La verificación de HTTP 200 confirma éxito de estas lecturas desde el navegador, pero por sí sola no acredita exhaustividad de casos ni cierre de SPEC06.

## T022 · corrección responsive de tablas

**Fecha/zona**: 2026-12-17 · America/Mexico_City

- **Preflight**: RuttoWeb ya estaba servido en Safari Responsive Design Mode desde `http://localhost:4200`, viewport de 390×844 CSS px. `lsof` confirmó el listener existente en 4200 (PID 3976); se conservó y no se arrancó/reemplazó otro servidor. El árbol de Git está en `main` con múltiples cambios preexistentes de SPEC05/SPEC06 y artefactos de seguimiento; no se limpiaron ni sobrescribieron. La corrección se limitó a los seis archivos de HTML/SCSS indicados abajo. No se modificaron contratos, API, DB, credenciales ni cliente Google.
- **Cambio**: Operadores, Unidades, Ubicaciones, Rutas y Viajes Programados ahora marcan su viewport de tabla como región focusable y con nombre accesible; agregué instrucción móvil de deslizamiento. Para los cinco viewports se explicita overflow horizontal, desplazamiento táctil de Safari, contención del overscroll y foco visible. Min-width existentes mantienen el contenido de columnas en su tamaño legible.
- **Archivos**: `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.html` y `.scss`; `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.html` y `.scss`; `RuttoWeb/src/app/features/operations/trip-scheduling/trip-scheduling.component.html` y `.scss`.
- **Verificación de build**: `npm run build --prefix RuttoWeb` terminó correctamente; bundle Angular generado en `RuttoWeb/dist/angular`. `git diff --check` pasó en los seis archivos modificados.
- **Verificación visual/geométrica Developer**: en Safari Responsive Design Mode a 390×844, la tabla de viajes mostró `clientWidth=363`, `scrollWidth=760`, `overflowX=auto`; el DOM permitió llevar `scrollLeft` al extremo (máximo efectivo 397 px) y la captura mostró las columnas `Horario` y `Estado` con su estado. La instrucción de deslizamiento se ve bajo la tabla. La captura geométrica fue de Programación de Viajes; no sustituye retest independiente del Tester en las cinco vistas ni un gesto táctil real de dispositivo.
- **Verificación adicional a 390×844**: las tablas de Operadores y Unidades exponen viewport accesible y mostraron `clientWidth=363`, `scrollWidth=680`, `overflowX=auto`. Ubicaciones expone encabezados hasta Estado/Acciones y la instrucción táctil, con siete filas disponibles; su estructura conserva wrapper `mobile-table-scroll`, overflow y `min-width:700px`, pero no obtuve una medición de geometría en Safari para esta pantalla. La pestaña Rutas indica cero registros y muestra el empty state, así que su tabla no se monta y no se pudo hacer verificación visual de scroll; su rama del template usa el wrapper y el mismo CSS responsive de Ubicaciones.
- **Candidata/distribución**: RuttoWeb local en `localhost:4200` actualiza desde la carpeta de trabajo; el build candidato queda en `dist/angular`. La búsqueda de flujo no encontró destino frontend, pipeline, host ni instrucciones de publicación compartida en SPEC06/README/handoffs; no desplegué a Azure ni al contenedor API (15010 es destino de API, no un host frontend documentado). Requisito para publicar fuera de `localhost:4200`: proporcionar/identificar el destino DEV de frontend y su flujo con rollback. API DEV/DB permanecen intactos. El Tester puede retestar la candidata local en Safari a 390×844; Rutas necesita una fila existente para probar el gesto de la tabla.
- **Rollback**: no requiere DB/API ni cambio de servidor. Para revertir únicamente esta corrección, quitar en los cinco wrappers las clases `mobile-table-scroll`, atributos `role="region"`, `tabindex="0"`, `aria-label` y párrafos `table-scroll-hint`, y eliminar las reglas CSS `.mobile-table-scroll`/`.table-scroll-hint` añadidas en los tres SCSS; no restaurar los archivos completos porque contienen cambios anteriores ajenos a T022.
- **Límites/estado**: no hubo escrituras, fixtures, confirmación de viajes, llamada a Routes ni publicación en producción. El build y la comprobación local son evidencia de Developer; T022 permanece sujeto al retest independiente del Tester y no se marca PASS.

## T022 · segunda iteración responsive móvil

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Motivo**: Tester confirmó que arrastre y scroll horizontal no eran una interacción confiable en Safari Responsive Design Mode, y que algunas columnas seguían fuera de vista. Esta iteración reemplaza la solución horizontal anterior por registros apilados que muestran cada campo y acción.
- **Cambio**: a anchos de hasta 575.98 px, las filas de Operadores, Unidades, Ubicaciones, Rutas y Viajes Programados se presentan como tarjetas de una columna. Cada valor tiene su etiqueta visible; los encabezados de tabla se conservan para tecnología asistiva, y los botones de cada fila quedan agrupados y visibles. En escritorio la tabla mantiene su presentación original. No se alteraron contratos, API, DB, generación de datos ni acciones de negocio.
- **Archivos**: `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.html` y `.scss`; `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.html` y `.scss`; `RuttoWeb/src/app/features/operations/trip-scheduling/trip-scheduling.component.html` y `.scss`.
- **Verificación visual Developer**: Safari Responsive Design Mode, viewport indicado por Web Inspector de 390×844 CSS px, RuttoWeb local en `http://localhost:4200`. Se observaron tarjetas completas en las cinco ramas: Operadores (1 registro), Unidades (3), Ubicaciones (7), Rutas (1) y Viajes Programados (1). Etiquetas, estados y acciones de las filas de catálogo caben dentro del viewport, y Estado de Viajes Programados aparece completo. Para llegar a la tabla de viajes se desplazó la página verticalmente. Solo se navegaron pantallas y pestañas; no se pulsó ningún botón de negocio ni se alteraron datos. Safari RDM no acredita interacción táctil en un dispositivo físico.
- **Build y diff**: `npm run build` desde `RuttoWeb` terminó con “Application bundle generation complete” y emitió `RuttoWeb/dist/angular` (sin errores). `git diff --check` para los seis archivos del cambio no reportó errores.
- **Candidata y distribución**: la app observada es candidata local en `localhost:4200`; no se hizo publicación remota. No se identificó destino ni procedimiento documentado de hosting frontend DEV; el contenedor/API 15010 no es un destino de frontend confirmado. Se mantienen intactos API, DB, 15008, producción y Routes.
- **Rollback**: retirar de los seis archivos solo el bloque T022 de presentación móvil: los wrappers/clases `mobile-record-list`, `mobile-cell-label` y `mobile-row-actions` y sus atributos ARIA/roles añadidos, así como las reglas móviles de tarjetas y la nota `table-mobile-hint`; restaurar el wrapper y reglas anteriores de tabla según el historial T022 arriba. No restaurar archivos completos ni resetear el árbol, porque contienen cambios previos SPEC05/SPEC06 ajenos. No requiere rollback de servidor, API ni DB.
- **Estado/límites**: candidato local y autoverificación de Developer; no es publicación ni QA independiente. T022 permanece pendiente del retest de Tester, incluyendo revisión visual de las cinco vistas. No hubo fixtures, POST, escritura de DB, Google Routes ni producción.


## Ajuste de escala tipográfica solicitado por PO · SPEC06/T022

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Cambio**: la base del theme RUTTO pasa de 14 px (`0.875rem`) a 16 px (`1rem`), alineada con la tipografía base Bootstrap de la plantilla Angular. En tablas, formularios, menús y textos normales de Catálogos/Operación se elevó la escala explícita de 14→16 px; las etiquetas compactas 12→14 px y las insignias pequeñas conservan tamaño compacto. En tablas, oculté en escritorio las etiquetas accesibles que solo deben aparecer dentro de las tarjetas móviles.
- **Archivos**: `RuttoWeb/src/assets/css/rutto-theme.css`; `RuttoWeb/src/app/features/catalogs/catalog-shared.scss`; `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.scss`; `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.scss`; `RuttoWeb/src/app/features/operations/trip-scheduling/trip-scheduling.component.scss`; `RuttoWeb/src/app/features/operations/journeys-events/journeys-events.component.scss`.
- **Build**: `npm run build` PASS; salida `RuttoWeb/dist/angular`, 2026-12-17 02:46 UTC.
- **Revisión Developer en Safari RDM**: 1440×900 CSS px, el texto normal se observa a escala legible y las columnas/acciones de Ubicaciones se conservan separadas; 390×844 CSS px, tarjeta con etiquetas, valores, estado y acciones completa dentro del viewport. En el momento de la captura el inspector reportó canvas a 78% (1440) y 96% (390) para encajar en ventana; DPR 1x. Captura visual del mismo Developer, requiere retest independiente.
- **Límites**: candidata local `localhost:4200`; no se publicó el frontend remotamente. No se realizaron acciones de negocio ni escrituras, no se invocó Routes, no se tocaron API/DB ni credenciales.
- **Rollback**: revertir el override `--pr-body-font-size`, restaurar en los SCSS los tamaños anteriores de 14px/12px y retirar `.mobile-cell-label { display:none; }` (solo el bloque de este ajuste). No revertir los cambios previos del SPEC05/SPEC06 ni los wrappers móviles.
- **Estado**: build y revisión propia PASS; retest independiente del Tester solicitado; no equivale a QA ni a despliegue remoto.

## T022 · arrastre de recursos en Programación de Viajes

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Estado**: PARTIAL / BLOCKED · sin corrección de código.
- **Reproducción**: en Safari normal (sin Responsive Design Mode), sobre la candidata local `localhost:4200`, se intentó arrastrar una tarjeta de camión al slot CAMIÓN. La tarjeta no quedó seleccionada; no se pulsó Confirmar Viaje ni se hicieron escrituras.
- **Evidencia disponible**: el registro temporal del DOM mostró `mousedown` sobre un botón de recurso, `mousemove` sobre `SPAN` dentro del slot y `mouseup` en ese destino (coordenadas en viewport observadas: inicio 1515,310; destino 1515,624). La inspección Angular confirmó que `units-source` y `slot-unidad` tienen directivas `CdkDropList`, IDs y conexiones recíprocas configuradas (`units-source` ↔ `slot-unidad`), datos `unidad`, y la tarjeta tiene `CdkDrag`. Esto descarta IDs ausentes y ausencia de eventos mouse en DOM. No se recuperó una traza verificable de `pointerdown/move/up`, `isTrusted`, `CdkDrag.started/ended` ni `CdkDropList.entered/exited/dropped`; por ello no se puede concluir si CDK recibe el gesto como nativo y detectar una causa real. No se hizo un cambio especulativo.
- **Próxima acción/requisito**: Tester debe repetir en Safari con interacción física de mouse/trackpad (o un mecanismo de automatización que genere eventos trusted compatibles con Safari) y registrar si `CdkDrag.started` y `CdkDropList.entered/dropped` ocurren. Si falla con eventos trusted, adjuntar traza DOM/CDK y retomar diagnóstico/corrección; si funciona, registrar limitación de la automatización CUA. No confirmar viaje.
- **Archivos de la implementación**: sin cambios para esta investigación; siguen aplicando el HTML/TS/SCSS existente de `RuttoWeb/src/app/features/operations/trip-scheduling/`.
- **Build / rollback**: no hubo cambio de implementación, por lo que no se generó build específico ni se requiere rollback. El árbol previo quedó intacto.
- **Límites**: no API/DB, fixtures, Routes, acciones de negocio, confirmación ni publicación remota. Requiere retest independiente; no equivale a PASS ni QA.

## Alertas temporales y cerrables en Operación

**Solicitud PO:** hacer que las alertas de Operación aparezcan temporalmente y puedan cerrarse con un botón.

- Se agregó el componente reutilizable `TransientAlertComponent` para Programación de Viajes y Jornadas/Eventos. Las alertas se ocultan automáticamente a los 6 segundos y tienen botón accesible “Cerrar alerta”; las alertas de error conservan su acción Reintentar mientras están visibles.
- En los errores de carga, al cerrarse/desaparecer la alerta se conserva el estado “no disponible/no se pudo consultar” y una opción de reintento, para no presentar un resultado vacío como si la consulta hubiera tenido éxito.
- Mensajes de validación, conflicto y confirmación en el bloque de viaje también se ocultan tras 6 segundos o al cerrar manualmente.
- `npm run build --prefix RuttoWeb`: PASS. `git diff --check` sobre los archivos modificados: PASS. No se ejecutaron pruebas automatizadas ni escrituras API/DB; no se llamó Google Routes.
- La candidata quedó en `RuttoWeb/dist/angular`; cambio local en RuttoWeb, sin publicación remota de frontend verificada.

## T022 · ajuste tipográfico contra la plantilla Angular

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Alcance**: se usó la medición independiente en `TEST_REPORT.md` como referencia. Base/nav pasa a 14 px con line-height heredado de 1.5 (21 px); valores de celdas quedan en 14/21 px; campos de búsqueda/formulario quedan en 12/18 px; botones de acción en 13/19.5 px. El título de página pasa de 24 a 20 px y mantiene su jerarquía tipográfica. Títulos de tarjetas semánticamente equivalentes quedan a 14 px. Los encabezados de tabla que ya medían 14/21 se mantienen.
- **Diferencias semánticas preservadas/documentadas**: el KPI numérico (30 px) y cifras de gráficos no se equiparan con texto de navegación o tabla. El encabezado de recursos “Operadores/Rutas/Camiones” permanece en 16 px: es una cabecera de sección, mientras el comparador de plantilla es un KPI (24 px), no un par semántico. Subtítulos/ayuda sin pareja en la vista de plantilla adoptan la base legible de 14 px, sin alegar equivalencia directa.
- **Archivos**: `RuttoWeb/src/assets/css/rutto-theme.css`; `RuttoWeb/src/app/features/catalogs/catalog-shared.scss`; `RuttoWeb/src/app/features/catalogs/operators-units/operators-units.component.scss`; `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.scss`; `RuttoWeb/src/app/features/operations/trip-scheduling/trip-scheduling.component.scss`; `RuttoWeb/src/app/features/operations/journeys-events/journeys-events.component.scss`; `RuttoWeb/src/app/features/principal/principal.component.scss`.
- **Build**: `npm run build --prefix RuttoWeb` completó con generación de bundle Angular en `RuttoWeb/dist/angular` (2026-12-17 04:13 UTC). `git diff --check` de los archivos del alcance no reportó errores.
- **Candidata/validación**: cambio en la candidata local servida por `localhost:4200`; no se publicó remotamente. No se volvió a medir `getComputedStyle` tras el ajuste. Se entrega para retest independiente en Safari, incluyendo CSS computado de base/nav, celdas, inputs, botones y título; no se declara QA PASS.
- **Rollback**: revertir solo los cambios tipográficos de esta entrega en los siete archivos listados, restaurando los valores anteriores de body 16 px, texto común 16 px, campos 16 px, botones heredados y título 24 px. Conservar el resto de cambios locales preexistentes en los mismos archivos; no restaurar archivos completos.
- **Límites**: solo estilos; no contratos/API/DB, comportamiento, producción, Routes ni writes de negocio.

## T022 · inspección read-only de estímulos de error y rollback

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Alcance/resultado**: inspeccioné los fuentes RuttoWeb, procedimientos SQL de SPEC06, especificación/contratos y handoffs de DEV/QA. No encontré un interruptor, configuración ni procedimiento documentado para forzar temporalmente error en los GET de Viajes/Jornadas/Eventos; tampoco hay un failpoint documentado que provoque un error después de insertar Jornada y antes de insertar Viaje. No activé ni creé mecanismos y no ejecuté llamadas de prueba.
- **Lecturas GET**: `RuttoWeb/src/app/core/operations/rutto-operation-api.service.ts` usa `HttpClient.get` para `/viajes`, `/jornadas` y `/jornadas/{id}/eventos`; no declara stubs, interceptores de error o query flag. El único interceptor app localizado es el de token de autenticación (`RuttoWeb/src/app/core/auth/auth-token.interceptor.ts`). `app.config.ts` registra ese interceptor; no hay configuración de fault injection para estas rutas. Templates exponen Reintentar, y los componentes manejan errores 503, pero solo son comportamiento de recuperación.
- **Transacción**: `db/procedures/rutto/operacion/viaje/catalog.sql`, `Operacion_Viaje_Confirm`, abre transacción, inserta Jornada y luego Viaje, hace COMMIT al final y `ROLLBACK` en CATCH. Esto documenta el mecanismo normal de atomicidad, pero no trae un switch que fuerce fallo entre ambos INSERT. No ejecuté el SP ni alteré datos. Las listas de Jornadas/Eventos son de solo lectura (`jornada/catalog.sql`, `evento-jornada/catalog.sql`); no son failpoints.
- **Mecanismos/reversión**: no hay pasos de error simulado ni rollback de prueba descritos en `specs/006-operacion-en-curso/quickstart.md`, contratos o `handoffs/06/AUTHORIZATION.md`. Los scripts `db/procedures/rutto/operacion/*/catalog.sql` son de creación/actualización de procedimientos, no una instrucción de fault injection. El procedimiento de reversión real documentado en `CURRENT_TASK.md` corresponde a retirar los cuatro SP desplegados en DEV; no sirve para inducir/observar rollback de una llamada parcial.
- **Requisito PO para errores GET**: decidir y autorizar que Tester use Web Inspector de Safari para bloquear temporalmente solo el GET del endpoint de lectura elegido, en la sesión localhost/DEV, verificar el banner/Reintentar y retirar inmediatamente la regla; evidencias: respuesta UI durante el bloqueo y GET 200 tras retirarlo. No se altera API/config/DB ni se invoca POST.
- **Requisito PO para atomicidad persistente**: autorizar diseño/preparación de un failpoint de prueba limitado explícitamente a `MarVirtualDb_Dev`, con guardas que fallen cerrado fuera de ese DB, activación por una sesión/ejecución de prueba, y `THROW` después del INSERT de Jornada y antes del INSERT de Viaje. Antes de ejecutar, Developer documentaría aprobación, script reversible y pre/post conteos por identificadores sintéticos propios; Tester confirmaría ambas entidades ausentes tras el fallo. Retirar el failpoint al terminar. Sin decisión PO, fixture sintético y cleanup selectivo confirmados no se ejecutan writes.
- **Tipografía recibida del Tester (no reabrir)**: el último retest de `TEST_REPORT.md` registra cinco pares medidos alineados; deja tipografía `PARTIAL` únicamente porque el h1 de RuttoWeb mide 20/22 px frente al h4 de plantilla 20/24 px. Es una diferencia de line-height de 2 px con jerarquías HTML distintas. Registro el resultado como recibido; no reabrí ni repetí esa medición en esta inspección.
- **Límites**: revisión read-only del repositorio local, sin consultar secretos/config sensible, sin cambiar código/config/DB, sin activar endpoints, sin POST, sin Google Routes ni producción. Error GET y atomicidad continúan BLOCKED hasta decisiones/provisiones PO descritas arriba; SPEC06/T022 permanece PARTIAL y no se declara QA PASS.

## T022 · line-height residual del título principal

**Fecha/zona**: 2026-12-16 · America/Mexico_City

- **Cambio**: ajusté únicamente `.catalog-shell .page-title` en `RuttoWeb/src/app/features/catalogs/catalog-shared.scss` con `line-height: 24px`. Mantiene el tamaño de fuente existente de 20 px; no cambié estructura ni lógica. Esto atiende el residual Tester de 20/22 px en RUTTO vs 20/24 px en el h4 de plantilla.
- **Verificación**: `npm run build --prefix RuttoWeb` completó la generación Angular en `RuttoWeb/dist/angular` (2026-12-17 04:26:57 UTC). `git diff --check` pasó para el archivo CSS y este reporte.
- **Entrega/alcance**: candidata local únicamente; no medí de nuevo CSS computado y queda pendiente el retest independiente Tester. No hubo publicación remota, acciones/write de negocio, cambios API/DB ni Google Routes. No se declara QA PASS.
- **Rollback**: quitar solamente `line-height: 24px` de `.catalog-shell .page-title`; no requiere reversión de otros estilos o servicios.
