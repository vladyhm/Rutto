# Test Report — SPEC 06 Operación en curso

### T022 · medición tipográfica contra plantilla en Safari (2026-12-16)

**Recepción/inicio:** comparación iniciada y ejecutada en Safari sobre RuttoWeb `http://localhost:4200/operacion/programacion-viajes` y plantilla `http://127.0.0.1:4301/clinical-labs/lab-tests`. Ambas se midieron en Safari Responsive Design Mode con viewport configurado de **1440×900 CSS px**, DPR seleccionado **1×**. `window.innerWidth/innerHeight`, `devicePixelRatio` y `visualViewport.scale`: RUTTO **1694×1057, 0.85, 1**; plantilla **1694×1058, 0.85, 1**. El inspector redujo el tamaño de presentación del canvas a **28%** (sin Inspector, Safari indicaba 83%); es la escala de ajuste visual de RDM/Inspector, no un valor de `visualViewport.scale`. No se alteró el zoom de página. Los estilos se leyeron con `getComputedStyle` en Web Inspector; solo lectura, sin controles de negocio, escrituras, auth ni Routes.

| Elemento correspondiente | RuttoWeb computed font-size / line-height | Plantilla computed font-size / line-height | Observación |
|---|---:|---:|---|
| Texto base `body` | 16 px / 24 px | 14 px / 21 px | RuttoWeb es 2 px mayor. |
| Navegación lateral (etiqueta de enlace) | 16 px / 24 px (`Panel Operativo`) | 14 px / 21 px (`Doctors`) | RuttoWeb es 2 px mayor. |
| Título de página | 24 px / 26.4 px (`h1`, `Programación Dinámica de Viajes`) | 20 px / 24 px (`h4`, `Lab Tests`) | RuttoWeb es 4 px mayor; jerarquías HTML distintas. |
| Encabezado de sección / KPI | 16 px / 17.6 px (`h2`, `Operadores`) | 24 px / 28.8 px (`h2`, KPI `28`) | No son equivalentes semánticamente; la plantilla eleva los KPI. |
| Encabezado de tabla | 14 px / 21 px | 14 px / 21 px | Coincide en tamaño y line-height. |
| Celda de tabla | 16 px / 24 px | 14 px / 21 px | RuttoWeb es 2 px mayor. |
| Campo de búsqueda | 16 px / 24 px | 12 px / 18 px | RuttoWeb es 4 px mayor. |
| Acción/botón | 16 px / 24 px (primer botón DOM) | 13 px / 19.5 px (`Order Lab Test`) | Las acciones medidas no son el mismo tipo de botón; diferencia orientativa. |
| Subtítulo de página | 16 px / 24 px (texto `Busca y arrastra…`) | No hay subtítulo correspondiente visible en `Lab Tests` | No se puede comparar directamente. |

**Dictamen del caso:** `PARTIAL` para equivalencia tipográfica exacta. Ambas páginas tienen escala CSS efectiva comparable (diferencia vertical de 1 px de `innerHeight`) y `visualViewport.scale=1`; RDM muestra el mismo canvas a 28% con Inspector. Las medidas muestran diferencias mixtas: RuttoWeb tiene texto base/nav/celda/campo mayores, y el título de página es mayor que el h4 de la plantilla; los encabezados de tabla coinciden. No se afirma igualdad general ni PASS. El subtítulo tampoco tiene pareja en la página de plantilla elegida.

**Límites:** las páginas están en servidores locales diferentes y son pantallas distintas; la comparación por categoría es aproximada, no comparación píxel a píxel ni medición de cada vista RUTTO. Sin cambios en estilos o datos. T022 global permanece `PARTIAL`; esta medición no es QA L3 completo.

### T022 · alertas y lecturas posteriores a reportes PO (2026-12-16)

**Recepción/inicio:** retest ejecutado en Safari sobre candidata local `localhost:4200`; publicación UI remota no verificada. No confirmé viajes, no cambié configuración/servicios, no hice escrituras de negocio ni llamé Routes.

| Caso | Resultado | Evidencia concreta y límite |
|---|---|---|
| Validación local de Programación: botón Cerrar | PASS limitado | Con borrador vacío pulsé Confirmar. AX mostró `Selecciona un operador, una ruta y un camión.` y botón `Cerrar alerta`. En un ciclo usé Cerrar y la alerta desapareció. No hubo POST. |
| Auto-cierre | PASS limitado | En otro ciclo la misma alerta local desapareció tras esperar 6.5 s. Los 2 viajes permanecieron listados. Esto no prueba temporizador de alerta HTTP. |
| Error de consulta Viajes / Reintentar / estado al ocultar | BLOCKED | El GET de Viajes y la página estaban sanos (200); no apareció error de consulta. No hay failpoint local seguro documentado. No se cambió config/servicio ni se repitió POST, así que Cerrar/Reintentar y el estado `Viajes no disponibles` no pudieron comprobarse. |
| Error de consulta Jornadas/Eventos / Reintentar / estado al ocultar | BLOCKED | El refresh fue sano y mostró 2 jornadas; sin fallo seguro no se probaron las acciones del banner de error. |
| Lectura/refresh Viajes posterior a reportes PO | PASS de lectura, no de idempotencia/traslape | Se conservaron 2 viajes: VIA-1 `7:17–8:47 pm` y VIA-2 `9:05–10:35 pm`; Network mostró GET `viajes` 200. Refleja el estado observado, no verifica el resultado manual del PO ni demuestra idempotencia/conflicto. |
| Lectura/refresh Jornadas/Eventos posterior a reportes PO | PASS de lectura, no de idempotencia/traslape | Se conservaron 2 jornadas abiertas JOR-1/2; JOR-1 seleccionada muestra `Sin eventos registrados`. No se alteraron filas ni se atribuye el estado a una prueba propia de idempotencia/traslape. |

**Reintentar antes del auto-cierre:** BLOCKED para alertas de error porque no se presentó una. La alerta local de validación no contiene acción Reintentar. Atomicidad sigue bloqueada hasta demostrar un failpoint seguro existente y documentado; no se creó uno.

**Entrega:** resultados locales limitados y bloqueos documentados; T022 global continúa PARTIAL.

### T022 · interacción local no persistente y consulta de Eventos (2026-12-17)

**Recepción/inicio:** recibí continuación para cerrar comprobaciones que no escriben; la inicié en Safari sobre `http://localhost:4200/operacion/programacion-viajes`. La candidata local Angular/Vite estaba activa; el proxy de API apuntaba a DEV. La página mostraba un viaje preexistente. No usé producción, Routes ni ejecuté mutaciones de negocio.

| Caso | Dictamen | Evidencia concreta y límite |
|---|---|---|
| Selección de recursos por clic | PASS | Seleccioné por clic el operador, la ruta y el camión disponible; los tres aparecen en sus espacios de borrador. No se confirmó. |
| Arrastrar y soltar | PARTIAL | Tres intentos de arrastrar la tarjeta de camión al espacio de Camión no cambiaron el borrador en Safari/CUA; la selección por clic sí funciona. No prueba otros navegadores/gestos. |
| Hora de fin calculada | PASS | Salida mostrada `16/12/26, 8:58 pm`; al seleccionar ruta de 90 min el texto mostró `Fin estimado: 16/12/26, 10:28 pm · 90 min desde la salida`. Aritmética consistente. |
| Limpiar borrador | PASS | Tras seleccionar los tres recursos pulsé Limpiar. AX mostró de nuevo los tres slots vacíos y el mensaje de no duración estimada. El contador/listado conservó el único viaje preexistente; ningún recurso se confirmó. |
| Confirmación incompleta sin escritura | PASS | Limpié el Network log; con todos los slots vacíos pulsé Confirmar. La UI mostró `Selecciona un operador, una ruta y un camión.` Network quedó en `0 recursos`, `0 B`, por lo que no hubo solicitud HTTP posterior al click. No intenté completar ni enviar la confirmación. |
| Jornadas/Eventos, solo lectura | PASS para consulta/empty state | Navegué a la vista. Network registró `jornadas` HTTP 200 y `eventos` HTTP 200, ambos GET. AX muestra 1 Jornada abierta, encabezado Eventos de Jornada y `Sin eventos registrados`; solo aparece control `Actualizar jornadas`, sin control para crear/editar/eliminar eventos. El servicio local implementa listJourneys/listJourneyEvents como GET. |
| Orden de eventos | BLOCKED | DEV devolvió 0 eventos; no se puede probar el orden cronológico sin filas sintéticas. No se crearon eventos. |
| 403 por rol | OMITIDA POR PO | Por instrucción del PO se saltó el caso; no cuenta como PASS y no se volvió a pedir la cuenta. |

**Pruebas de atomicidad/reintento/conflicto/tenancy:** no ejecuté una suite automatizada. En el checkout visible no hay proyecto de pruebas C# para SPEC06; el único spec Angular localizado es del login. El informe anterior de SPEC06 registra siete pruebas locales, pero usa HTTP handler falso y cubre parsing/contrato/errores, no transacción SQL, reintento persistente, traslape ni aislamiento entre tenants. No es evidencia suficiente para ejecutar o pasar esos casos. En el cliente, `confirmTrip` usa POST; listTrips/listJourneys/listJourneyEvents usan GET. Los casos de atomicidad, retry/idempotencia, traslape y tenant siguen `BLOCKED` hasta disponer de harness DB-free/in-memory demostrable para pruebas unitarias o, para integración, fixture sintético con IDs, tenant/claims separados y cleanup selectivo confirmado. No se usó CompanyId manipulado ni se lanzó suite.

**Límites/entrega:** solo estado local de borrador y GET de consulta; sin writes a DB de negocio, sin POST/PUT/DELETE, sin viaje confirmado y sin Google Routes. T022 global permanece `PARTIAL`; no `QA_PASSED`.

**Rol:** Tester (ejecución local en el mismo entorno de desarrollo; no constituye QA independiente)  
**Fecha/zona:** 2026-12-16 · America/Mexico_City  
**Dictamen:** PARCIAL · sin candidata integrada en DEV; no autoriza cierre ni despliegue.

## Evidencia ejecutada

- API aislada: `dotnet build Mantarraya.Auth.Api.csproj --no-restore -v:q` terminó con 0 errores.
- Pruebas locales SPEC06: `DOTNET_ROLL_FORWARD=Major dotnet run --project Mantarraya.Auth.Api.Tests/Mantarraya.Auth.Api.Tests.csproj -- --filter "SPEC06 "` — **7 passed**. El cliente Routes usa HTTP simulado; no hubo solicitud a Google. Las pruebas cubren request/parseo, ausencia de clave, error genérico, autorización/policy y contrato Swagger, lectura sin escritura y contrato de fecha local.
- Frontend: `npm run build --prefix RuttoWeb` completó la generación Angular.
- Navegador: Safari autenticado en `localhost:4200`; ambas opciones del menú abrieron. Selección por clic llenó el armado y la duración guardada de ruta calculó la hora final. Los endpoints operativos devolvieron estado recuperable porque no están publicados. El arrastre no se pudo confirmar; no se confirmó ningún viaje y no se escribieron datos.
- Swagger: host local temporal expuso las rutas del grupo `RAG-RUTTO`; no es Swagger de candidata DEV.

## Límites y dictamen

No se verificaron identidad ni esquema de DB DEV, no se aplicaron procedimientos, y no se hicieron llamadas reales a Google Routes. Por ello no se validaron persistencia de estimados, atomicidad de Jornada/Viaje, idempotencia, solapamientos, aislamiento de compañía, acceso/rotación de clave en ejecución, comportamiento ante fallo real de Routes ni limpieza de fixtures.

El código y las pruebas de API viven en un worktree aislado. Los resultados locales acreditan compilación y contratos simulados, no integración de DEV. T021/T022 permanecen parciales o bloqueados; se requiere ejecución por Tester independiente contra candidata identificada antes del cierre.

## Revisión visual independiente posterior a ajuste tipográfico

**Tester:** agente `tester_spec06_visual_qa` · **Fecha/zona:** 2026-12-17 · America/Mexico_City  
**Preparación:** Safari en la misma máquina, RuttoWeb `http://localhost:4200` con sesión ya abierta y plantilla `http://127.0.0.1:4301/clinical-labs/lab-tests`; zoom de ambas páginas 100% según menú del navegador mostrado por el PO. Lectura de UI únicamente; no se usaron credenciales, no se ejecutaron writes ni se modificó el viewport de dispositivo.

**Observaciones:**
- RuttoWeb refleja el ajuste en caliente: menú lateral aparece expandido con etiquetas, Programación de Viajes muestra 1 viaje y las tarjetas de operador/ruta/camión con texto legible; el listado API ya carga. No confirmé interacción de arrastrar, ni realicé acción de confirmar.
- Panel Operativo carga en Safari con tarjetas, gráficos y datos explícitamente ilustrativos; la jerarquía de títulos/labels queda visible. No validé cifras operativas (son demostrativas).
- La plantilla abierta es `Lab Tests`, con sidebar amplio, tarjetas de resumen y tabla densa. A simple cotejo visual escritorio, Rutto ahora está más próximo en escala de texto y menú; no hice medición de píxeles/estilos computados ni comparación automatizada. El inspector web estaba abierto y reduce el viewport visible.
- No navegué aún Operadores y Unidades, Ubicaciones y Rutas ni Jornadas y Eventos en esta revisión; no ejecuto cobertura de mapa ni de eventos.
- No se pudo configurar un viewport móvil en este pase. Móvil queda sin verificar.

**Dictamen de esta revisión visual:** PARCIAL. La principal y Programación de Viajes reflejan texto y menú ampliados en escritorio; falta observar catálogos/Jornadas y confirmar responsive móvil. Esto no cambia el resultado global QA L3 ni sustituye la matriz funcional.

## T022 · QA independiente en DEV (lecturas/visual)

**Tester:** agente `tester_spec06_visual_qa` · **Fecha/zona:** 2026-12-17 · America/Mexico_City  
**Inicio y preparación:** Safari local con sesión ya autenticada en `http://localhost:4200`; la página RuttoWeb navega por proxy a API DEV 15010. Leí la candidata desde Safari como entorno Tester separado del smoke Developer. No exporté HAR/cuerpos, no abrí detalles de personas, no ejecuté acciones de edición, alta, baja, confirmar ni mutaciones. No llamé Routes.

### Ejecución y resultados

- **Operadores y Unidades (escritorio 100%) — PARTIAL:** la pantalla carga; el tab Operadores indica 1 registro y tabla renderiza; tab Unidades indica 0. Solo lectura visual. El valor de contacto no se transcribió. No se valida disponibilidad ni operaciones de escritura.
- **Ubicaciones y Rutas (escritorio 100%) — PARTIAL:** lista 7 ubicaciones (activas/inactivas visibles) y tab Rutas lista 1 ruta con sus estimados. No se abrió el editor, ni mapa ni guardado. Datos visibles no fueron copiados al reporte.
- **Jornadas y Eventos (escritorio 100%) — PARTIAL:** lista 1 jornada abierta; seleccionada muestra estado vacío “Sin eventos registrados”. Esto acredita representación visual, no exactitud de valores de negocio. Sin acciones de mutación.
- **Móvil Safari Responsive Design Mode (390×844 CSS px, 100%) — PARTIAL:** modo responsivo disponible y se ejecutó. Jornadas/Eventos presenta columnas apiladas; tarjeta y estado vacío visibles. En Operadores y Unidades, tabla queda más ancha que viewport y se ve parcialmente; se requiere scroll horizontal para columnas restantes. La barra de navegación superior se desplaza horizontalmente y muestra enlaces parciales; comportamiento usable requiere confirmar gesto/teclado. No se comprobó Rutas/Viajes móvil.
- **Ubicaciones/Rutas móvil (390×844 CSS px, 100%) — PARTIAL:** en la pestaña Rutas se renderiza una ruta; la tabla muestra código, origen, destino y solo una parte de la columna de distancia antes de quedar recortada por el viewport. No verifiqué si el contenedor permite desplazamiento horizontal ni inspeccioné el mapa/editor. La pestaña Ubicaciones se había observado en móvil con columnas de tabla recortadas de forma similar.
- **Programación de Viajes móvil (390×844 CSS px, 100%) — BLOCKED:** no logré llegar a esa ruta dentro de la sesión de Responsive Design Mode; la navegación superior queda parcialmente fuera del viewport y los controles de navegación accesibles no dieron un destino verificable. No afirmo resultado visual ni funcional de esta pantalla en móvil. Requisito para cerrar: abrir la ruta en Safari Responsive Design Mode y registrar la vista sin confirmar viajes.
- **Continuación — Programación de Viajes móvil (390×844 CSS px, 100%) — PARTIAL:** abrí directamente `http://localhost:4200/operacion/programacion-viajes` desde el address bar manteniendo la sesión existente y Responsive Design Mode. Safari reportó esa URL en el árbol de accesibilidad. Captura: encabezado y descripción visibles; tarjetas de Operadores, Rutas y Camiones se apilan verticalmente; la primera tarjeta y la tarjeta de Ruta caben en el ancho, sin recorte horizontal visible en ese contenido; la tarjeta de Camiones continúa bajo el borde inferior (scroll vertical). Se observan 1 viaje listado en el AX tree y 3 espacios vacíos del bloque de armado; no se seleccionaron recursos ni se accionó Limpiar/Confirmar. Esta pasada confirma que abre y el flujo base se representa, no valida scroll/tabla inferior, arrastrar, error o confirmación.
- **Continuación de scroll — contenido bajo el pliegue:** desplacé verticalmente la vista en pasos dentro del viewport CSS 390×844 hasta el final (barra de desplazamiento 0 → 0.44 → 0.88 → 1). Se ven las tarjetas apiladas de Operadores (1 recurso), Rutas (1) y Camiones (2); el bloque de armado con hora de salida, botones, tres espacios vacíos y el mensaje/campo de fin programado; después, Viajes Programados con búsqueda, actualizar y una fila existente. En la captura final, por el ancho, quedan visibles las columnas Viaje/Ruta, Operador y Camión; Horario y Estado están fuera del área visible. No probé scroll horizontal. La barra de Responsive Design Mode muestra 390×844 CSS px, DPR 1x y escala de previsualización 40% (el porcentaje es el tamaño de previsualización de Safari); no se cambió la escala. Sin interacción con botones, tarjetas o campos y sin escrituras.
- **Permiso/autenticación — PARTIAL:** sesión activa permite lecturas. No se cerró sesión ni se probó cuenta sin permisos, 401, 403 ni aislamiento de compañía; no hay en esta ejecución credenciales/dataset sintético de Tester que permita esas pruebas con seguridad.
- **Errores/reintentos — BLOCKED:** no forcé indisponibilidad ni alteré el servicio para simular errores; no se probaron las ramas 401/403/404/503 ni reintento UI.
- **Confirmación/idempotencia/traslape/atomicidad/limpieza — BLOCKED:** se excluyeron POST y creación de fixtures para evitar escribir sobre registros existentes sin dataset sintético propio confirmado. No se usó el viaje existente como fixture.
- **Aislamiento multicompañía — BLOCKED:** requiere dos compañías y recursos sintéticos propios con control de preparación/limpieza; no disponible en el entorno de esta ejecución.
- **Google Routes — DIFERIDO/BLOCKED por decisión PO:** sin solicitudes externas; estimación no evaluada.

**Dictamen de entrega Tester:** PARCIAL. Los casos de lectura visual descritos se ejecutaron independientemente en la candidata DEV accesible por Safari. No es QA L3 completo, no constituye `QA_PASSED` y no habilita cierre. Resultados individuales en `QA_COVERAGE.md`.

## T022 · preflight de fixtures L3 y lectura de Eventos (2026-12-17)

**Acuse de candidata/acceso:** Safari conserva una sesión RUTTO activa en `localhost:4200`. El contenedor candidato `mantarraya-dev-2` responde por `127.0.0.1:15010`; el grupo Swagger RAG-RUTTO respondió 200. La etiqueta del contenedor sigue `mantarraya-rutto-dev:spec04-20261212`; SHA-256 observado en `/app/Mantarraya.Auth.Api.dll`: `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`.

**Preflight DB solo lectura:** reutilicé la cadena efectiva del contenedor sin imprimirla y consulté con `sqlcmd -K ReadOnly`. `DB_NAME()` confirmó `MarVirtualDb_Dev`. Verifiqué por metadatos las siete tablas RUTTO (`Ubicacion`, `Operador`, `Unidad`, `Ruta`, `Jornada`, `Viaje`, `EventoJornada`), los cuatro procedimientos publicados (`Operacion_Viaje_Confirm`, `Operacion_Viaje_List`, `Operacion_Jornada_List`, `Operacion_EventoJornada_List`), las FKs esperadas y los índices únicos por compañía/código de Operador, Unidad y Ruta. El contenedor anuncia `Auth__RUTTO__DefaultCompanyId`; no consulté ni enumeré filas de negocio. Esta corrida no hizo DML.

**Identidad Tester y datos:** no encontré una cuenta ADMIN sintética RUTTO propia verificable. Los bloques de cuenta del archivo privado local están rotulados para QA de portal FARO y se descartaron por pertenecer a otro proyecto; no se usaron sus credenciales. No provisioné usuarios, claims ni una segunda compañía. El acceso de navegador ya abierto permite la lectura de UI, pero no acredita un ADMIN Tester propio ni habilita escrituras en nombre de esa identidad.

**Plan de fixture que queda bloqueado antes de cualquier write:** dentro de la compañía DEV autorizada, crear únicamente recursos RUTTO sintéticos con prefijo único `Q06T22-20261217-<nonce>`: dos Ubicaciones identificadas por `Nombre` (`...-ORI`, `...-DES`), un Operador por `CodigoOperador`, una Unidad por `CodigoUnidad`/placas, una Ruta por `CodigoRuta`; obtener y registrar los IDs identidad devueltos por DB/API. La confirmación API produciría IDs concretos de Jornada/Viaje. Un evento de prueba, si se requiere para la consulta, se insertaría solo como fixture identificado con su propio `EventoId`/JornadaId; no se añadiría endpoint de escritura. Limpieza estrictamente selectiva usando los IDs capturados, en orden EventoJornada → Viaje → Jornada → Ruta → Unidad → Operador → Ubicaciones, comprobando antes el match exacto de IDs/códigos y después cero residuales propios. No se ejecutó este plan: falta una identidad Tester RUTTO autorizada y el acceso/mecanismo seguro de provisión de segundo tenant necesario para las aserciones de aislamiento.

| Caso independiente | Resultado | Evidencia/límite |
|---|---|---|
| Candidata y destino DEV | PASS | Contenedor/puerto, Swagger 200 y hash de DLL observados arriba; sin cambios. |
| Identidad de DB y metadatos para fixture | PASS | DB_NAME `MarVirtualDb_Dev`, tablas, SP, FKs/índices verificados en solo lectura; no se consultaron filas de negocio. |
| Cuenta ADMIN Tester RUTTO y segundo tenant sintético | BLOCKED | No disponibles/verificables; la lista local de credenciales encontrada corresponde a FARO. Requisito: PO/Developer provea o habilite una identidad sintética RUTTO de QA y una segunda compañía sintética con mecanismo de retiro selectivo documentado. |
| Atomicidad Jornada+Viaje, retry/idempotencia y overlap/conflict | BLOCKED | No se hizo POST ni se prepararon recursos propios. Salida: cuenta autorizada y fixture anterior creado con IDs de cleanup registrados; luego ejecutar cada caso con solicitudes controladas y verificar conteos por IDs. |
| Compañía autorizada/no autorizada | BLOCKED | Falta segundo tenant y token/cuenta sintética asociada exclusivamente a cada compañía. Requisito: segundo tenant de prueba y claims/token emitidos por flujo seguro aprobado; no aceptar CompanyId del cliente como sustituto. |
| Vista de Eventos solo lectura | PARTIAL | Safari muestra una Jornada abierta y estado vacío “Sin eventos registrados”; fuente del feature usa GET para Jornada/Eventos y no define POST/PUT/DELETE de EventoJornada. Es evidencia UI de lectura/empty-state, sin fixture de evento ni observación independiente del status HTTP. No se mutó. |
| Limpieza | PASS · no aplica | No se creó ningún fixture en esta corrida; no había IDs propios que retirar. No se ejecutó DELETE. |
| Google Routes | DIFERIDO por PO | Ninguna llamada ni cambio de configuración. |

**Dictamen de T022 en este corte:** PARCIAL. El preflight de DB/candidata sí se completó; fixtures propios, permisos/tenant y casos de escritura continúan BLOQUEADOS por la falta de identidad y datos de QA RUTTO seguros. No es `QA_PASSED` ni cierre global.

### Continuación T022 · scroll horizontal móvil (2026-12-17)

**Inicio:** recibí la continuación del encargo T022 y comencé la inspección en Safari Responsive Design Mode. Viewport confirmado por controles de Safari: 390×844 CSS px, zoom 100%, DPR 1x. Sesión RUTTO existente; únicamente navegación y observación visual, sin activar acciones, escribir datos ni llamar Google Routes.

| Vista / tabla | Columnas visibles en 390 px | Resultado del intento de desplazamiento horizontal | Dictamen |
|---|---|---|---|
| Operadores | Código, Nombre completo y parte de Teléfono; Estado y Acciones quedan fuera del marco | Gesto de scroll a la derecha sobre fila/tabla no desplazó el contenido observable | PARTIAL: no se alcanza el resto de columnas por scroll probado |
| Unidades | Código, Placas, Marca y parte de Modelo; Estado y Acciones quedan fuera | Gesto a la derecha no desplazó el contenido observable | PARTIAL |
| Ubicaciones | Clave y Nombre; Tipo, Coordenadas, Estado y Acciones quedan fuera | Gesto a la derecha no desplazó el contenido observable | PARTIAL |
| Rutas | Código, Origen, Destino y parte de Distancia; Duración, Estado y Acciones quedan fuera | Gesto a la derecha no desplazó el contenido observable | PARTIAL |
| Viajes Programados | Viaje/Ruta, Operador y parte de Camión; Horario y Estado quedan fuera | Tras scroll vertical hasta la tabla, gesto a la derecha no desplazó el contenido observable | PARTIAL |

La barra de Safari indicó `390×844`, `100%` y `1x` durante la revisión. En cada caso el intento se hizo sobre el área de tabla/fila; no afirmo que no exista otro método de desplazamiento no probado. Defecto observable: columnas informativas/operativas esenciales quedan recortadas sin que el gesto horizontal probado las haga accesibles. No accioné los controles de la tabla. Capturas visuales de esta ejecución fueron observadas en Safari; no se guardaron como archivos de evidencia independientes.

**Identidad de pruebas y bloqueo:** el inventario local de `secrets/Credenciales.env` contiene solo cuentas etiquetadas para QA FARO; se descartaron y no se usaron entre proyectos. No hay cuenta Tester RUTTO ni gestor de secretos conectado. No creé fixtures ni hice writes. Los casos de permiso, segundo tenant, atomicidad, retry/idempotencia y solapamiento siguen BLOCKED hasta obtener una identidad sintética QA RUTTO y un segundo tenant con tokens/claims seguros y plan de limpieza selectivo.

**Entrega de esta continuación:** revisión móvil ejecutada y resultado registrado aquí y en `QA_COVERAGE.md`; `CURRENT_TASK.md` actualizado para Coordinator. T022 sigue PARTIAL; no es QA L3 completo ni `QA_PASSED`.

### Continuación T022 · autenticación y lecturas autorizadas en DEV (2026-12-17)

**Inicio:** recibí y ejecuté la continuación con las dos cuentas de QA ahora etiquetadas RUTTO en `secrets/Credenciales.env`; los valores no se copiaron a salida ni evidencia. Destino verificado: API DEV `127.0.0.1:15010`. Se hicieron dos intentos válidos de login ADMIN requeridos para mantener tokens en memoria durante las lecturas; la API crea el registro/sesión de refresh al aceptar el login. No se ejecutó logout porque la instrucción excluye POST adicionales. Las lecturas fueron GET únicamente; sin operaciones de catálogo que escriban, viaje, Routes o producción.

| Identidad/caso | Endpoint | HTTP | Resultado |
|---|---|---:|---|
| ADMIN QA RUTTO | `POST /api/Auth/login` | 200 | Login aceptado; access token recibido y usado solo en memoria. No se expuso token ni perfil. |
| ADMIN QA RUTTO | `GET /api/rutto/catalogos/operadores` | 200 | Lectura autorizada; 1 elemento. |
| ADMIN QA RUTTO | `GET /api/rutto/catalogos/unidades` | 200 | Lectura autorizada; 3 elementos. |
| ADMIN QA RUTTO | `GET /api/rutto/catalogos/ubicaciones` | 200 | Lectura autorizada; 7 elementos. |
| ADMIN QA RUTTO | `GET /api/rutto/catalogos/rutas` | 200 | Lectura autorizada; 1 elemento. No se invocó cálculo de distancia. |
| ADMIN QA RUTTO | `GET /api/rutto/operacion/viajes` | 200 | Lectura autorizada; 1 elemento. |
| ADMIN QA RUTTO | `GET /api/rutto/operacion/jornadas` | 200 | Lectura autorizada; 1 elemento. |
| ADMIN QA RUTTO | `GET /api/rutto/operacion/jornadas/{jornadaId}/eventos` | 200 | Lectura autorizada de la jornada devuelta por el GET anterior; 0 eventos. El ID no se registró. |
| SIN ACCESO QA RUTTO | `POST /api/Auth/login` | 401 | Login rechazado; no se emitió access token. La API no permite distinguir en el cuerpo saneado credencial inválida de denegación de rol; el caso confirma el rechazo, no la causa interna. |
| Anónimo | `GET /api/rutto/catalogos/operadores` | 401 | Requiere autenticación. |
| Anónimo | `GET /api/rutto/operacion/viajes` | 401 | Requiere autenticación. |
| Anónimo | `GET /api/rutto/operacion/jornadas` | 401 | Requiere autenticación. |

**Límites:** no se obtuvo un token autenticado de la identidad SIN ACCESO, así que no se pudo medir 403 para esa identidad. Tampoco se probó aislamiento cruzado: no se dispone de segundo tenant/token separado y no se alteró CompanyId. El login ADMIN produce sesión de refresh del lado API, efecto previsto por la autenticación solicitada; no se hizo limpieza mediante logout por la prohibición de llamadas POST adicionales. No se intentaron POST/PUT/DELETE de negocio, alta de usuario/register, confirmación de viaje, evento ni Routes.

**Entrega:** caso de autenticación y lecturas ejecutado y documentado en `TEST_REPORT.md`/`QA_COVERAGE.md`; `CURRENT_TASK.md` actualizado. T022 global sigue PARTIAL, no es `QA_PASSED`. Quedo a la espera de la candidata responsive del Developer para retest visual.

### Continuación T022 · retest responsive de columnas en candidata local (2026-12-17)

**Recepción e inicio:** recibí la orden de retest independiente y la inicié en Safari Responsive Design Mode, RuttoWeb `localhost:4200`, vista configurada en 390×844 CSS px, zoom 100%, DPR 1x. Candidate frontend ejecutándose en modo Angular dev; no se cambió viewport. Lectura/navegación solamente; sin acciones de negocio, cambios, confirmación de viaje ni solicitudes Google Routes.

**Métodos:** observación del render y árbol de accesibilidad de Safari; foco mediante clic en celdas informativas pasivas (no botones); intento `app.scroll(..., 'right', 400)` y gesto de arrastre sobre barra/fila en una vista. El click pasivo hace que Safari desplace algunas columnas a la vista. El gesto/scroll directo probado no desplazó la tabla; el arrastre seleccionó texto. Flecha derecha con foco se había probado en el pase previo y no produjo desplazamiento. Esto no es una prueba de dedo en dispositivo real. No se confirmó que scroll táctil se comporte igual en iOS/Android.

| Vista | Columnas accesibles/observadas | Resultado del acceso horizontal | Dictamen |
|---|---|---|---|
| Operadores | Foco pasivo en la celda Estado desplaza a Teléfono, Estado y Acciones; botones Editar/Baja quedan visibles, sin activarse. | Scroll/arrastre directo no movió la tabla; AX cell-focus sí. | PARTIAL: columnas alcanzables por foco AX, gesto real no demostrado. |
| Unidades | Foco pasivo en Estado desplaza a Modelo, Estado y Acciones; aparecen las tres filas y sus iconos, sin activación. | Igual; el método directo no desplazó. | PARTIAL: columnas alcanzables por foco AX, gesto real no demostrado. |
| Ubicaciones | Foco en Coordenadas permite leer coordenadas y Estado; quedan cortadas parte de Tipo a la izquierda y Acciones a la derecha. | Scroll directo sin desplazamiento visible; AX cell-focus desplaza parcialmente. | PARTIAL: no se alcanzaron todas las columnas en una sola vista; Acciones continúa fuera del viewport. |
| Rutas | Foco en Duración permite ver Distancia, Duración, Estado y solo el inicio de Acciones. | Scroll directo sin cambio visible. | PARTIAL: datos principales legibles; Acciones no queda completamente a la vista. |
| Viajes Programados | Foco en Estado permite ver Horario completo y la etiqueta Programado solo parcialmente en el borde derecho. | Scroll directo sin cambio visible. | PARTIAL: Horario legible; Estado sigue recortado. |

La configuración 390×844/100%/1x está visible en controles de Safari. El área de previsualización se muestra reducida en pantalla por el diseño de Safari RDM; sus dimensiones CSS confirmadas siguen siendo las indicadas. La sesión muestra datos existentes; no se copiaron datos personales al informe. El modo RDM prueba el layout responsive emulado, no gesto físico. La consola también conserva una advertencia Angular NG0913 por tamaño intrínseco de `rutto.png`; no impide la inspección funcional visual y no forma parte de este retest.

**Entrega:** inspección de cinco vistas ejecutada y resultados por tabla documentados aquí y en `QA_COVERAGE.md`; `CURRENT_TASK.md` conciliado. T022 global sigue PARTIAL. No es QA L3 completo ni `QA_PASSED`.

### T022 · retest independiente de segunda candidata responsive (2026-12-17)

**Recepción:** recibí la orden de verificar la segunda candidata local de Developer. **Inicio:** inicié inmediatamente en Safari Responsive Design Mode sobre `localhost:4200`; controles confirmaron viewport 390×844 CSS px, zoom 100%, DPR 1x. No modifiqué dimensiones ni escala. **Método:** observación visual de tarjetas/filas y árbol de accesibilidad por cada vista; scroll vertical normal solo para alcanzar tarjetas bajo el pliegue. No activé botones ni controles de negocio, no escribí, no confirmé viajes, no llamé Routes.

| Vista | Campos, valores, estados y acciones visibles a 390 px | Dictamen visual |
|---|---|---|
| Operadores | La fila aparece como tarjeta con Código, Nombre completo, Teléfono, Estado y fila Acciones. Valores legibles; acciones Editar y Baja aparecen completas en el ancho. | PASS |
| Unidades | Tarjetas por unidad con Código, Placas, Marca, Modelo, Estado y Acciones. AX enumera las tres unidades y sus valores/estados; la primera tarjeta muestra todas las filas y acciones completas. Tarjetas siguientes se consultan con scroll vertical. | PASS |
| Ubicaciones | Cada tarjeta expone Clave, Nombre, Tipo, Coordenadas, Estado y Acciones; la primera tarjeta completa cabe en el viewport, y AX contiene las siete filas con su conjunto de campos/acciones. | PASS |
| Rutas | Tarjeta con Código, Origen, Destino, Distancia, Duración, Estado y Acciones; todo cabe legible en el viewport. | PASS |
| Viajes Programados | Tarjeta con Viaje/Ruta, Operador, Camión, Horario (programado y real) y Estado; screenshot muestra texto envuelto y etiqueta Programado completa dentro de la tarjeta. La vista es de consulta; no presenta acción de negocio por fila. | PASS |

En todas las vistas no vi recorte horizontal de etiquetas, valores, badges de estado ni botones de acción presentes; la navegación entre tarjetas adicionales es vertical. El canvas RDM ocupa menos espacio físico en la ventana Safari por el inspector y el marco, pero sus dimensiones CSS reportadas permanecieron 390×844 a 100% y DPR 1x. No se usó dispositivo físico; el resultado acredita el layout emulado por Safari RDM y no gestos táctiles reales.

**Resultado del retest responsive:** PASS para la presentación y legibilidad visual en la candidata local en viewport emulado. La validación es solo visual; no verifica que botones ejecuten su acción ni corrige los bloqueos de autenticación/403, segundo tenant o escrituras/cleanup de T022 L3. T022 global permanece PARTIAL; no es `QA_PASSED`.

**Entrega separada:** recepción confirmada; inspección iniciada y completada; evidencia por vista quedó en `TEST_REPORT.md`, `QA_COVERAGE.md` y fila vigente/historial de `CURRENT_TASK.md`.

### T022 · retest tipográfico independiente en escritorio y móvil (2026-12-16)

**Inicio y candidata:** recibí y ejecuté el retest en Safari Responsive Design Mode con RuttoWeb `http://localhost:4200`. El panel de consola muestra Angular en modo desarrollo, cliente Vite conectado y actualización HMR de estilos; es la candidata local actual, no una publicación remota. Zoom del navegador 100%, DPR 1x. Viewports configurados: 1440×900 CSS px y 390×844 CSS px. A 1440×900 el inspector ajustó el canvas visual a 78%; a 390×844 lo mostró a 100%. La escala del canvas cambia el tamaño físico de la captura, no los píxeles CSS reportados.

**Método y resultado por viewport:** solo navegación, lectura del árbol de accesibilidad y observación de Safari; el desplazamiento vertical se usó únicamente para ver contenido bajo el pliegue. No activé acciones, no hice escrituras ni confirmé viajes y no llamé Routes.

| Vista | Escritorio · 1440×900 CSS px | Móvil · 390×844 CSS px | Dictamen visual |
|---|---|---|---|
| Escala general y navegación | Títulos, contenido y enlaces se ven legibles; sidebar expandido y textos del menú visibles. El canvas RDM al 78% impide comparar tamaño físico de captura con otra pestaña. | Título, cuerpo y navegación conservan legibilidad; la franja horizontal del menú muestra solo parte de los enlaces de una vez, mientras que las rutas de vista son accesibles en el árbol. | PARTIAL para comparación exacta con plantilla; no medí font-size computado en navegador. |
| Operadores | Cabeceras Código/Nombre completo/Teléfono/Estado/Acciones y celda separada; acciones visibles al extremo derecho. No aparecen etiquetas de tarjeta móvil dentro de las celdas. | Tarjeta legible con Código, Nombre completo, Teléfono, Estado y acciones Editar/Baja completas. | PASS visual por viewport. |
| Unidades | Tabla desktop con columnas Código/Placas/Marca/Modelo/Estado/Acciones; filas y acciones separadas, sin etiquetas móviles duplicadas. | Tarjetas con Código, Placas, Marca, Modelo, Estado y Editar/Baja; hay tres registros y los posteriores requieren desplazamiento vertical. | PASS visual por viewport. |
| Ubicaciones | Tabla desktop conserva encabezados y celdas Clave/Nombre/Tipo/Coordenadas/Estado/Acciones, sin etiquetas móviles dentro de cada celda. | Tarjetas con Clave, Nombre, Tipo, Coordenadas, Estado y Editar/Baja; siete registros se recorren verticalmente. | PASS visual por viewport. |
| Rutas | Tabla desktop con Código/Origen/Destino/Distancia/Duración/Estado/Acciones, espaciado por filas y sin etiquetas móviles dentro de celdas. | Tarjeta legible con los siete campos, estimados, estado y acciones Editar/Baja completos. | PASS visual por viewport. |
| Programación de Viajes | Tabla desktop expone Viaje/Ruta, Operador, Camión, Horario y Estado; columnas diferenciadas. Recursos y bloque de armado también legibles. | Recursos y bloque de armado se apilan verticalmente. En la lista, tarjeta completa con Viaje/Ruta, Operador, Camión, Horario programado/real y Estado; requiere scroll vertical. | PASS visual; no se probó drag/drop ni confirmar. |
| Jornadas y Eventos | Panel de Jornadas separado del panel de Eventos; jornada y empty-state de eventos legibles, sin rótulos de tarjeta móviles en tabla desktop. | Paneles apilados; jornada, badge Abierta, cabecera de eventos y empty-state quedan legibles. | PASS visual. |

La hoja SCSS consultada fija a 16px los textos principales de contenido, filtros, tablas/datos, títulos de tarjeta, descripciones, controles y vacíos de las vistas revisadas. Metadatos, encabezados de tablas, etiquetas móviles y badges usan en algunos casos 14px, lo cual corresponde a texto secundario/estado y no a una reducción general a 8–11px. En la tabla desktop los encabezados son una fila superior, no se repiten como labels en las celdas. La comparación visual con la plantilla es aproximada: Safari mantiene el inspector abierto y reduce el canvas de escritorio a 78%; no medí estilos computados ni comparé DOM/CSS de la plantilla. Por eso PASS se limita a legibilidad/estructura observadas, no a igualdad matemática de cada tamaño.

**Dictamen:** retest visual de la candidata actual completado; escala general legible y separación desktop/tarjetas móvil observadas. T022 sigue `PARTIAL`: no altera pendientes funcionales de autorización 403, aislamiento entre tenants ni fixtures de escritura/cleanup; esta revisión no constituye `QA_PASSED` L3 ni acredita publicación UI remota.


### T022 · intento manual de conflicto por traslape (evidencia PO)

El PO presentó Safari en `Programación de Viajes` con salida propuesta 16/12/2026 9:35 pm y fin estimado 11:05 pm, mismo operador de VIA-2 (9:05–10:35 pm) y unidad T02. La app mostró “El operador o la unidad ya tienen un viaje en ese horario…”. El árbol de accesibilidad de Safari después de recibir la captura conservaba contador de 2 viajes y mostraba únicamente VIA-1 y VIA-2; no aparecía un tercer viaje. Esto es evidencia manual del PO de rechazo visible y ausencia de una tercera fila en la lista actual. No se capturó el status HTTP ni se hizo refresh independiente, así que no se declara PASS independiente del Tester ni se confirma persistencia de DB tras recarga. No repetir el intento.


### T022 · reintento idempotente confirmado manualmente por el PO

El PO reporta que volvió a enviar la misma confirmación y que el sistema respondió correctamente sin duplicar el viaje. Se registra como resultado manual confirmado por PO, no como ejecución independiente del Tester: no se compartieron IDs de respuesta, status HTTP ni captura del segundo envío. No se repitió el POST.

### T022 · retest de medición tipográfica tras ajuste Developer (2026-12-17)

**Recepción e inicio:** ejecuté lectura independiente en Safari Web Inspector sobre la candidata local RuttoWeb `http://localhost:4200/operacion/programacion-viajes` y la plantilla `http://127.0.0.1:4301/clinical-labs/lab-tests`. Responsive Design Mode configurado en 1440×900 CSS px, DPR seleccionado 1× y escala de página/`visualViewport.scale` 1. La ventana efectiva fue RUTTO 1694×1057 y plantilla 1694×1058 CSS px; la diferencia es 1 px de alto. El Inspector presenta el canvas al 28% por el espacio del panel; es escala de presentación de RDM/Inspector, no zoom de página. Leí estilos con `getComputedStyle`; solo lectura, sin negocio, escrituras, credenciales ni Routes.

| Elemento homólogo | RuttoWeb font-size / line-height | Plantilla font-size / line-height | Resultado |
|---|---:|---:|---|
| `body` | 14 px / 21 px | 14 px / 21 px | Coincide |
| Navegación lateral (`Panel Operativo` / `Doctors`) | 14 px / 21 px | 14 px / 21 px | Coincide |
| Título (`h1` Programación Dinámica de Viajes / `h4` Lab Tests) | 20 px / 22 px | 20 px / 24 px | Tamaño coincide; interlineado difiere 2 px. Niveles semánticos distintos. |
| Encabezado de tabla (`th`) | 14 px / 21 px | 14 px / 21 px | Coincide |
| Celda de tabla (`td`) | 14 px / 21 px | 14 px / 21 px | Coincide |
| Campo (`Buscar operador` / `Search`) | 12.000001 px / 18 px | 12.000001 px / 18 px | Coincide (≈12 px / 18 px) |
| Acción (`Confirmar Viaje` / `Order Lab Test`) | 13 px / 19.5 px | 13 px / 19.5 px | Coincide tipográficamente; acciones distintas |

**Diferencia no homóloga:** `Operadores` es encabezado de tarjeta/recursos y no tiene par semántico directo en la vista Lab Tests. No lo comparé con el KPI de 24 px / 28.8 px de la plantilla.

**Dictamen:** `PARTIAL`. El ajuste igualó cinco de los siete pares medidos; el título conserva diferencia de line-height. Esta evidencia se limita a una vista local de RUTTO y la página local de plantilla; no acredita todas las vistas, publicación remota ni QA L3. SPEC06/T022 global permanece `PARTIAL`.

### T022 · retest final del residuo tipográfico del título (2026-12-17)

**Inicio:** retest independiente en Safari Web Inspector, solo lectura. RuttoWeb candidata local en `http://localhost:4200/operacion/programacion-viajes`; plantilla `http://127.0.0.1:4301/clinical-labs/lab-tests`. RDM configurado 1440×900 CSS px, DPR seleccionado 1×, `visualViewport.scale=1`; zoom de página 100%. Viewport efectivo medido: RUTTO 1694×1056 CSS px, plantilla 1694×1058 CSS px (2 px de diferencia vertical). Inspector con canvas al 28%; escala de presentación, no escala CSS.

| Elemento medido | font-size / line-height | Resultado |
|---|---:|---|
| RUTTO `h1.page-title` | 20 px / 24 px | Confirmado por `getComputedStyle` en la candidata local actual |
| Plantilla `h4` de Lab Tests | 20 px / 23.999998 px (≈20/24) | Valor computado de Safari Web Inspector |

**Dictamen de este caso:** `PASS` para coincidencia tipográfica del título a la precisión computada del navegador; ambos usan 20/24 px. Escala CSS comparable, con solo 2 px de diferencia en alto efectivo y `visualViewport.scale=1` en ambos. Esto cierra el residuo tipográfico de título que seguía anotado en el retest previo; no cambia el estado global de SPEC06/T022, que permanece `PARTIAL` por cobertura funcional L3 restante. Sin operaciones, escrituras ni Routes; candidata local, no verificación de publicación remota.

### T022 · ejecución independiente de persistencia SQL · 2026-12-28 America/Mexico_City

**Tester:** ejecución propia en `MarVirtualDb_Dev`. Preflight de destino y definición de `RUTTO.Operacion_Viaje_Confirm`; SHA256 UTF-8 del texto desplegado `d9916d7fa052e54a50a37e2c4e537a31ae6024bb1b36b55c7583a0032d6487b5`. Contexto administrador RUTTO vigente validado por el procedimiento. Harness y condiciones en [qa-t022](qa-t022/README.md).

| Caso | Resultado | Evidencia |
|---|---|---|
| Idempotencia | PASS SQL | Dos invocaciones con los mismos argumentos. Created=true y luego false, mismos IDs de Jornada/Viaje y un único par. |
| Aislamiento | PASS SQL acotado | Recursos de compañía sintética enviados con contexto A rechazados con 52003; compañía sintética no autorizada rechazada con 52002. No se modificaron permisos. No se probó una segunda identidad autenticada por HTTP. |
| Atomicidad | PASS de copia aislada; procedimiento real PARTIAL | Copia del texto desplegado con tablas/procedimiento temporales, guardia de autorización sintética e instrumentación después de INSERT Jornada. Un CHECK en Viaje provocó 547; se observó la inserción previa y después del CATCH quedaron 0 Jornadas, 0 Viajes y @@TRANCOUNT=0. En el SP real se comprobó rollback de la transacción envolvente tras un rechazo, sin inyectar fallo entre sus INSERT. |

**Limpieza:** rollback tras cada escenario real y comprobación de ausencia de etiquetas sintéticas exactas y compañías creadas. Sin filas persistentes de fixtures; los contadores identity pueden avanzar. Sin DDL permanente, cambios de permisos, Routes ni producción. No equivale a QA L3 global PASS.

**Revisión posterior de contexto, solo lectura:** al repetir la selección anterior, la única combinación elegible coincidió con la cuenta rotulada ADMIN RUTTO (QA) en el archivo privado, y esa cuenta tenía una sola compañía elegible. No se registraron los IDs del contexto original durante la ejecución, por lo que esta lectura actual no demuestra retrospectivamente su identidad exacta. El harness ahora exige IDs de compañía, usuario y aplicación y nombre de cuenta explícitos por variables privadas, y valida la combinación antes de escribir. Compilación PASS; no se repitieron escrituras en esta revisión.
