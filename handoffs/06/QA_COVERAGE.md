# QA Coverage — SPEC 06 Operación en curso

### T022 · medición computada de tipografía vs plantilla (2026-12-16)

| Caso | Resultado | Evidencia y límite |
|---|---|---|
| Comparación de viewport CSS configurado y efectivo | PASS para comparabilidad del viewport | Safari RDM en ambas pestañas: 1440×900 configurado, DPR selector 1×; RUTTO inner 1694×1057, DPR 0.85, visualViewport.scale 1; plantilla inner 1694×1058, DPR 0.85, visualViewport.scale 1. RDM presenta el canvas a 83% sin Inspector y 28% con Inspector; no es zoom de página. |
| Texto base y navegación | PARTIAL | RuttoWeb body/nav 16/24 px; plantilla body/nav 14/21 px. La plantilla elegida usa enlace `Doctors`; RuttoWeb `Panel Operativo`. |
| Título de página y sección/KPI | PARTIAL | RuttoWeb h1 24/26.4 px y h2 `Operadores` 16/17.6 px; plantilla h4 `Lab Tests` 20/24 px y h2 KPI `28` 24/28.8 px. Estructura semántica/contenido difiere. |
| Tabla | PARTIAL | th coincide 14/21 px; td RuttoWeb 16/24 px vs plantilla 14/21 px. |
| Control de búsqueda y acción | PARTIAL | input RuttoWeb 16/24 px vs plantilla 12/18 px; botones observados 16/24 px vs acción `Order Lab Test` 13/19.5 px, no son acciones funcionalmente idénticas. |
| Subtítulo | BLOCKED para cotejo directo | RuttoWeb tiene texto 16/24 px (`Busca y arrastra…`); la vista `Lab Tests` no presenta un subtítulo correspondiente. |
| Escala CSS efectiva del documento | PASS para condiciones de medición | Valores casi idénticos: `innerWidth/innerHeight=1694×1057/1058`, DPR 0.85 y `visualViewport.scale=1`; Safari RDM configurado 1440×900, selector DPR 1×. |

**Dictamen:** `PARTIAL`; hay valores computados y diferencias concretas bajo condiciones CSS efectivas comparables, pero no igualdad tipográfica general demostrada. La plantilla es otra página y no ofrece subtítulo equivalente. Sin clicks de negocio, auth, writes ni Routes; T022 L3 global sigue `PARTIAL`.

### T022 · alertas y refrescos read-only posteriores a reportes PO (2026-12-16)

| Caso | Resultado | Evidencia/límite |
|---|---|---|
| Validación local al confirmar borrador vacío: cierre manual | PASS limitado | Mensaje local de campos faltantes y botón Cerrar alerta; el mensaje desapareció al cerrar. Sin POST. |
| Auto-cierre de validación local | PASS limitado | En un segundo ciclo desapareció después de 6.5 s; ambos viajes seguían presentes. No valida timer de error HTTP. |
| Error de consulta Viajes: Cerrar/Reintentar/estado al ocultar | BLOCKED | GET Viajes 200 y sin banner de error; no hay failpoint seguro y no se cambió configuración. |
| Error de consulta Jornadas/Eventos: Cerrar/Reintentar/estado al ocultar | BLOCKED | Refresh sano con 2 jornadas. Sin estímulo seguro no se ejercitaron controles del banner HTTP. |
| Lectura/refresh Viajes | PASS de lectura, no semántica | Dos viajes permanecieron (VIA-1 7:17–8:47 pm; VIA-2 9:05–10:35 pm); Network GET `viajes` 200. No prueba idempotencia/traslape ni valida resultado PO. |
| Lectura/refresh Jornadas/Eventos | PASS de lectura, no semántica | Dos jornadas abiertas permanecieron; JOR-1 seleccionada y empty state de eventos. No se hicieron mutaciones ni se valida el reporte PO. |

**Límite:** Reintentar antes del auto-cierre y estado de error después de ocultarlo están BLOCKED sin failpoint/estímulo seguro. Atomicidad sigue bloqueada por falta de failpoint documentado; T022 global PARTIAL.

### T022 · interacción local no persistente y consulta de Eventos (2026-12-17)

| Caso | Resultado | Evidencia y límite |
|---|---|---|
| Selección por clic de operador/ruta/camión | PASS | Los tres se agregaron al bloque temporal; no se confirmó el viaje. |
| Arrastrar y soltar camión | PARTIAL | Tres intentos en Safari CUA no activaron el drop; click sí funciona. No generalizable a otro navegador/gesto. |
| Fin estimado | PASS | Salida 8:58 pm + ruta 90 min = 10:28 pm, idéntico a texto de UI. |
| Limpiar | PASS | Los tres slots volvieron a vacío; el único viaje ya listado permaneció. |
| Confirmación incompleta y red | PASS | Con Network limpio, click en Confirmar sin recursos mostró `Selecciona un operador, una ruta y un camión.`; panel Red siguió en 0 recursos/0 B. No se envió request. |
| Eventos: GET y empty state | PASS para esta consulta | GET `jornadas` 200 y GET `eventos` 200; 1 jornada abierta, 0 eventos, empty state visible. No hay mutadores de eventos en esta pantalla; aparece Actualizar jornadas. |
| Orden de eventos | BLOCKED | Cero eventos retornados; requiere fixture de evento para observar orden. |
| 403 por rol | OMITIDA POR PO | Omitida expresamente; no se cuenta como PASS. |
| Atomicidad y retry/idempotencia | BLOCKED | No se probó persistencia con fixtures propios ni repetición exacta del mismo request. Requiere IDs sintéticos y cleanup selectivo verificable. |
| Conflicto/traslape | OBSERVADO MANUALMENTE POR PO · retest Tester pendiente | Safari mostró error de horario ocupado para la salida 9:35 pm que se traslapa con VIA-2 (9:05–10:35 pm), mismo operador; el conteo/lista actual siguió en 2 viajes. No hay status HTTP ni refresh independiente en evidencia, por tanto no es PASS QA. Ver TEST_REPORT. |
| Aislamiento de tenant | BLOCKED | Requiere segundo tenant sintético y claims/tokens separados; no se sustituye por alterar CompanyId. |

**Dictamen T022:** `PARTIAL`; interacción no persistente y consulta de Eventos probadas, casos L3 persistentes/aislamiento pendientes. No se completó viaje, no hubo escrituras de negocio y Routes no se llamó.

**Corte vigente:** 2026-12-16 · **Candidata:** API publicada en DEV `mantarraya-dev-2`/15010; Angular probado en `localhost:4200` (publicación UI remota no verificada) · **Resultado global:** PARCIAL, QA L3 pendiente. Google Routes queda diferido por decisión del PO.

| Área / escenario | Resultado | Evidencia y límite |
|---|---|---|
| Google Routes: request `ComputeRoutes`, campos distancia/duración y conversión | PASS local simulado | Pruebas SPEC06 con HTTP handler falso; ninguna llamada real |
| Google Routes: credencial ausente bloquea salida y error externo no se filtra | PASS local simulado | Pruebas locales; restricciones, cuota, alertas y secreto real no verificados |
| Contratos de operación en Swagger `RAG-RUTTO` | PASS local | Swagger temporal del test host; no candidato DEV |
| Lecturas protegidas / sin mutaciones para Jornadas y Eventos | PASS de contrato local | No lectura conectada a DB |
| Construcción Angular y navegación a ambas pantallas | PASS local | Build y Safari en `localhost:4200` |
| Selección de operador/ruta/unidad por clic y cálculo de fin con duración guardada | PASS visual local | No se confirmó viaje |
| Selección por arrastrar y soltar | NO VERIFICADO | El gesto en Safari no cambió el armado; requiere QA con navegador/candidata |
| Guardado de Ruta persiste estimado Google; fallo evita escritura | BLOQUEADO | DB DEV y Routes real sin verificar |
| Confirmación crea Jornada+Viaje atómicos; reintento idempotente; conflicto de horario | BLOQUEADO | Procedimientos escritos, no aplicados ni ejecutados |
| Aislamiento multicompañía de todas las lecturas/escrituras | BLOQUEADO | Requiere candidata y datos sintéticos por compañía |
| Vista de eventos cronológica, vacíos y datos opcionales | PARCIAL | UI/contrato local; sin datos conectados en DEV |
| Viewport móvil aprobado | BLOQUEADO | No se ejecutó matriz móvil |
| Fixture y limpieza | NO EJECUTADO | No se insertaron datos |
| QA por Tester independiente | PENDIENTE | El desarrollo y las verificaciones locales ocurrieron en el mismo entorno/agente |

**Criterio vigente:** smoke Developer autenticado PASS; no declarar `QA_PASSED` ni cerrar SPEC06 hasta completar los casos L3 bloqueados con Tester independiente y recibir orden expresa de cierre del PO. El cálculo de Routes no forma parte de la reanudación actual.

## Retest visual posterior a escala global (2026-12-17)

| Área / escenario | Resultado | Evidencia y límite |
|---|---|---|
| RuttoWeb escritorio: menú expandido, escala de texto en Panel Operativo y Programación de Viajes | PARTIAL | Safari local 100%; menú expandido, catálogo de recursos legible y 1 viaje cargado. Inspector estaba abierto; no medición automática. Sin acción de Confirmar. |
| Comparación visual con plantilla Preclinic | PARTIAL | `127.0.0.1:4301/clinical-labs/lab-tests` abierta a zoom 100%. Apariencia desktop revisada por observación, escala más cercana; no se midieron computed styles/píxeles. |
| Catálogos (Operadores/Unidades, Ubicaciones/Rutas) y Jornadas/Eventos | BLOCKED | No observados en este pase. |
| Viewport móvil responsive | BLOCKED | No se configuró viewport móvil. |
| Prueba funcional de arrastrar/confirmar | BLOCKED | No realizada en este retest visual; no se crearon viajes ni hubo escrituras. |

## T022 · Ejecución Tester independiente en DEV (2026-12-17)

| Área / escenario | Resultado | Evidencia y límite |
|---|---|---|
| Operadores/Unidades, escritorio 100%, lectura | PARTIAL | Safari RuttoWeb: Operadores=1, Unidades=0; lista carga. Sin abrir datos personales ni mutaciones. |
| Ubicaciones/Rutas, escritorio 100%, lectura | PARTIAL | 7 ubicaciones y 1 ruta se renderizan; no se abrió mapa/editor ni se persistió. |
| Jornadas/Eventos, escritorio 100%, lectura | PARTIAL | 1 Jornada abierta; eventos vacíos se muestran informativamente. No se valida exactitud del dato ni transiciones. |
| Jornadas/Eventos, viewport 390×844, 100% | PARTIAL | Safari Responsive Design Mode real; tarjetas apiladas y estado vacío visible. |
| Operadores/Unidades, viewport 390×844, 100% | PARTIAL | Renderizado; tabla requiere scroll horizontal para ver columnas que exceden viewport. Nav horizontal muestra etiquetas parciales. |
| Rutas y Programación de Viajes, viewport móvil | BLOCKED | No ejecutado en esta tanda. |
| Permiso administrador vs. usuario no autorizado y aislamiento compañía | BLOCKED | Sin cuenta/dataset sintético Tester multi-compañía; no se probaron 401/403/tenant. |
| Errores recuperables/reintentos | BLOCKED | No se indujo fallo del servicio; ramas 401/403/404/503 no ejercitadas. |
| Confirmación atómica, idempotencia, traslape/conflicto y limpieza | BLOCKED | Sin fixture sintético separado confirmado; no POST ni escrituras. |
| Google Routes al guardar/editar Ruta | BLOCKED / DIFERIDO PO | No hubo llamadas Google ni cambios de Ruta. |

**Dictamen de Tester:** `PARTIAL`; no `QA_PASSED`. Se requiere datos sintéticos propios y una matriz de autorización/escritura controlada para terminar L3, además de revisión móvil de las pantallas restantes.

### Continuación T022 · revisión móvil (Safari Responsive Design Mode, 2026-12-17)

| Área / escenario | Resultado | Evidencia y límite |
|---|---|---|
| Ubicaciones, viewport 390×844 CSS px, 100% | PARTIAL | La tabla de Ubicaciones muestra primeras columnas; columnas restantes quedan fuera del ancho visible. No se comprobó desplazamiento horizontal. |
| Rutas, viewport 390×844 CSS px, 100% | PARTIAL | Pestaña Rutas renderiza 1 fila; columnas Código, Origen, Destino y parte de Distancia visibles; resto se recorta a la derecha. Sin prueba de scroll horizontal, editor ni mapa. |
| Programación de Viajes, viewport 390×844 CSS px, 100% | BLOCKED | No se alcanzó la ruta dentro del modo responsive; navegación superior visible solo parcialmente y no se verificó destino navegable. Requiere abrir la ruta directamente en Safari Responsive Design Mode para completar inspección visual read-only. |

### Retest directo T022 · Programación de Viajes móvil (2026-12-17)

| Área / escenario | Resultado | Evidencia y límite |
|---|---|---|
| Abrir ruta en Safari Responsive Design Mode, 390×844 CSS px, 100% | PARTIAL | Navegación directa a `http://localhost:4200/operacion/programacion-viajes` con sesión existente; URL confirmada por árbol de accesibilidad. La página abrió. |
| Recursos disponibles y bloque de armado móvil | PARTIAL | Operadores, Rutas y Camiones se presentan en tarjetas apiladas; Operadores y Rutas caben en ancho sin corte horizontal visible. Camiones continúa bajo el fold, por scroll vertical. AX tree muestra los tres espacios de armado sin selección. |
| Tabla inferior, scroll, arrastrar y estados de error | BLOCKED | No inspeccioné contenido bajo el fold ni usé gestos/acciones; reintento, Confirmar y drag/drop no fueron probados. Ningún viaje fue creado. |

**Actualización:** el bloqueo de acceso a la vista móvil quedó resuelto. El caso visual queda `PARTIAL`; T022 global continúa parcial y no equivale a QA L3 completo.

### Continuación T022 · scroll vertical bajo el pliegue (2026-12-17)

| Área / escenario | Resultado | Evidencia y límite |
|---|---|---|
| Desplazamiento vertical en Programación móvil hasta el final | PARTIAL | Safari Responsive Design Mode (390×844 CSS px, DPR 1x). Barra de desplazamiento cambió 0 → 0.44 → 0.88 → 1. El contenido inferior quedó visible; la previsualización de Safari indicó 40% de escala de canvas. |
| Recursos apilados | PARTIAL | Operadores (1), Rutas (1), Camiones (2) en tarjetas verticales. |
| Bloque de armado | PARTIAL | Hora de salida, botones, 3 espacios sin recurso y fin programado visibles. No se tocó ningún control. |
| Viajes Programados | PARTIAL | Buscador, actualizar y una fila existente visibles. En la captura estrecha se ven Viaje/Ruta, Operador y Camión; Horario y Estado quedan fuera del área visible. No se comprobó scroll horizontal. |
| Drag/drop, limpiar, confirmar, errores/reintentos | BLOCKED / NO EJECUTADO | Excluidos por alcance de lectura; no hubo escrituras ni llamadas Routes. |

**Resultado retestado:** el bloqueo anterior de inspección bajo el fold ya no aplica. Continúa PARTIAL por columnas fuera del viewport y acciones funcionales no ejecutadas.

### Continuación T022 · preflight DB, fixtures y lectura de Eventos (2026-12-17)

| Caso / escenario | Resultado | Evidencia y condición de salida |
|---|---|---|
| Candidata DEV y API | PASS | `mantarraya-dev-2`/15010 observado, Swagger RAG-RUTTO HTTP 200, DLL SHA-256 `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`. |
| DB DEV / esquema / SP | PASS · solo lectura | `DB_NAME()=MarVirtualDb_Dev`; siete tablas y cuatro SP de operación, FKs e índices únicos por compañía/código revisados con `sqlcmd -K ReadOnly`. No se consultaron filas de negocio ni se ejecutó DML. |
| Usuario ADMIN Tester RUTTO | BLOCKED | No hay identidad propia RUTTO verificada. Las cuentas listadas en el archivo privado local son QA de portal FARO y no son utilizables en RUTTO. Salida: habilitar/proveer una cuenta sintética RUTTO de Tester por vía segura, sin usar claims prestados. |
| Preparación/limpieza de fixtures sintéticos | BLOCKED · no se escribió | Plan solo propuesto: prefijo `Q06T22-20261217-<nonce>` para 2 Ubicaciones, Operador, Unidad y Ruta; IDs de Journey/Trip/Event capturados por respuesta; limpieza selectiva Evento→Viaje→Jornada→Ruta→Unidad→Operador→Ubicaciones, con cotejo de IDs y cero residuos. No se aplicó por falta de identidad Tester y segundo tenant seguros. |
| Atomicidad, retry/idempotencia, overlap/conflict | BLOCKED | Requieren POST y recursos sintéticos propios, que no se prepararon. Salida: identidad autorizada, fixtures con IDs de cleanup y ejecución por caso con verificación de conteos. |
| Aislamiento compañía A/B | BLOCKED | Falta segunda compañía sintética y tokens emitidos con claims separados por un flujo autorizado. |
| Eventos: listado y empty-state | PARTIAL | Safari RUTTO muestra una Jornada abierta y “Sin eventos registrados”; revisión estática confirma solo GET para Jornada/Eventos y ningún endpoint de escritura EventoJornada en el servicio Angular. No hubo evento sintético ni verificación independiente de HTTP status. |
| Cleanup de esta corrida | PASS · no aplica | Cero fixtures creados; ningún DELETE ejecutado. |
| Google Routes | DIFERIDO | Sin solicitudes externas, conforme a decisión PO. |

**Resultado T022:** `PARTIAL`, sin `QA_PASSED`. Se completó el preflight/read-only y se registró la consulta de Eventos; la QA L3 de escritura/tenancy necesita una cuenta sintética propia y un segundo tenant seguros.

### Continuación T022 · scroll horizontal móvil (2026-12-17)

| Vista / tabla, Safari RDM 390×844 CSS px, 100%, DPR 1x | Columnas visibles | Scroll a la derecha probado | Resultado |
|---|---|---|---|
| Operadores | Código, Nombre completo y parte de Teléfono; Estado/Acciones fuera del marco | No desplazó la tabla visualmente | PARTIAL: columnas restantes no accesibles por el gesto probado |
| Unidades | Código, Placas, Marca y parte de Modelo; Estado/Acciones fuera del marco | Sin cambio visible | PARTIAL |
| Ubicaciones | Clave y Nombre; Tipo/Coordenadas/Estado/Acciones fuera del marco | Sin cambio visible | PARTIAL |
| Rutas | Código, Origen, Destino y parte de Distancia; Duración/Estado/Acciones fuera del marco | Sin cambio visible | PARTIAL |
| Viajes Programados | Viaje/Ruta, Operador y parte de Camión; Horario/Estado fuera del marco | Scroll vertical hasta la tabla y gesto a la derecha; sin cambio visible | PARTIAL |

**Evidencia/límites:** Safari muestra el viewport configurado 390×844, zoom 100%, DPR 1x. El gesto se hizo directamente sobre tabla/fila. No se probó teclado, barra de scroll nativa separada ni rediseño responsive; por tanto, el hallazgo es que el gesto probado no hace accesibles las columnas recortadas, no que ningún mecanismo alterno pueda existir. No se accionaron botones, se crearon registros ni se llamó Google Routes. QA L3 sigue PARTIAL.

### Continuación T022 · autenticación/autorización en DEV (2026-12-17)

| Caso | Resultado | Evidencia y límites |
|---|---|---|
| Login ADMIN QA RUTTO | PASS | `POST /api/Auth/login` en API DEV `127.0.0.1:15010`: HTTP 200, token presente en memoria y no expuesto. Se usó el bloque de credenciales local rotulado ADMIN RUTTO QA. Se hicieron dos login para los dos grupos de GET; sesiones refresh quedan registradas por comportamiento normal de API y no se ejecutó logout (POST adicional excluido). |
| Lecturas de catálogos como ADMIN | PASS | GET `/api/rutto/catalogos/operadores` 200 (1), `/unidades` 200 (3), `/ubicaciones` 200 (7), `/rutas` 200 (1). Sin imprimir filas/datos personales ni invocar Routes. |
| Lecturas operativas como ADMIN | PASS | GET `/api/rutto/operacion/viajes` 200 (1), `/jornadas` 200 (1), `/jornadas/{jornadaId}/eventos` 200 (0). JornadaId omitido del reporte. Solo GET. |
| Login identidad SIN ACCESO QA RUTTO | PARTIAL | `POST /api/Auth/login`: HTTP 401, no se emitió token. Respuesta saneada no distingue usuario/contraseña inválidos de rechazo por falta de rol; se acredita el rechazo, no la causa interna. |
| Endpoints anónimos | PASS | GET operadores, viajes y jornadas sin bearer: HTTP 401 en los tres casos. |
| 403 con sesión autenticada SIN ACCESO | OMITIDA POR PO | Por instrucción del PO (2026-12-16 America/Mexico_City), se omite este caso; no se acredita ni PASS ni una denegación 403. |
| Aislamiento de compañía | BLOCKED | No hay segundo tenant/token separado; no se intentó manipular CompanyId ni cruzar datos. |
| Mutaciones, viajes, registro, Routes | NO EJECUTADO | Sin POST/PUT/DELETE de negocio, sin `/api/Auth/register`, sin confirmar viajes ni llamadas Google Routes. Login es el único POST funcional solicitado para verificar sesión y crea refresh session del lado API; no se hizo logout. |

**Resultado de auth/read-only:** ADMIN autenticó y leyó todos los recursos requeridos; usuario SIN ACCESO recibió 401 y endpoints anónimos devolvieron 401. No se pudo atribuir el 401 de SIN ACCESO a una falta de rol; por instrucción posterior del PO, el caso 403 se omite y no se cuenta como PASS. QA L3 global sigue PARTIAL; el segundo tenant/claims para aislamiento y la limpieza selectiva para escrituras siguen pendientes.

**Actualización del dictamen:** T022 sigue `PARTIAL`; esta continuación no cubre Programación móvil, no prueba estados funcionales de error y no habilita QA L3 completo ni `QA_PASSED`.

### Retest independiente T022 · columnas en Safari Responsive Design Mode (2026-12-17)

| Vista / viewport 390×844 CSS px · 100% · DPR 1x | Método / evidencia observada | Resultado |
|---|---|---|
| Operadores | Foco pasivo en Estado reveló Teléfono, Estado y Acciones; botones de fila visibles sin activarlos. Scroll/arrastre directo sobre tabla no la movió; flecha derecha en pase previo tampoco. | PARTIAL · acceso por AX, gesto físico no verificado |
| Unidades | Foco pasivo en Estado reveló Modelo, Estado y Acciones en sus filas; no se activó acción. | PARTIAL · acceso por AX, gesto físico no verificado |
| Ubicaciones | Foco pasivo en Coordenadas reveló Coordenadas y Estado; Tipo queda parcialmente fuera y Acciones no entra. | PARTIAL · columnas no caben simultáneamente |
| Rutas | Foco pasivo en Duración dejó visibles Distancia, Duración y Estado; Acciones aparece solo parcialmente. | PARTIAL |
| Viajes | Foco pasivo en Estado dejó Horario legible, pero la etiqueta Programado quedó cortada en borde derecho. | PARTIAL · Estado truncado |
| Navegación horizontal real en dispositivo | Safari RDM emula viewport; no hay dispositivo táctil conectado. | BLOCKED / NO OBSERVADO · requiere dispositivo real para validar gesto físico |

**Resultado:** los métodos de foco de Safari revelan parte de las columnas recortadas, especialmente Estado/Acciones de Operadores y Unidades; no demuestran que el usuario móvil pueda desplazarlas con un swipe. Ubicaciones, Rutas y Viajes aún presentan contenido recortado después del foco probado. No hubo writes, acciones de negocio, confirmación, Routes ni cambio de viewport. T022 permanece PARTIAL; esto no es dictamen global QA_PASSED.

### Retest independiente T022 · segunda candidata responsive (2026-12-17)

| Vista · Safari RDM 390×844 CSS px, 100%, DPR 1x | Cobertura visual | Resultado |
|---|---|---|
| Operadores | Código, Nombre completo, Teléfono, Estado, Editar/Baja completos en tarjeta. | PASS |
| Unidades | Código, Placas, Marca, Modelo, Estado y Editar/Baja; AX enumera las tres filas. Tarjetas posteriores están bajo el pliegue y se alcanzan verticalmente. | PASS |
| Ubicaciones | Clave, Nombre, Tipo, Coordenadas, Estado y Editar/Baja visibles en la tarjeta; AX enumera las siete filas. | PASS |
| Rutas | Código, Origen, Destino, Distancia, Duración, Estado y Editar/Baja visibles completos. | PASS |
| Viajes | Viaje/Ruta, Operador, Camión, Horario programado/real y estado Programado completos, con texto envuelto en tarjeta. Vista de consulta, sin acción por fila. | PASS |

**Límites:** evaluación visual mediante Safari Responsive Design Mode, no dispositivo móvil físico; viewport configurado 390×844 CSS px, 100%, DPR 1x. Los elementos bajo el pliegue requieren scroll vertical. No se activaron controles, no hubo escrituras/confirmación ni solicitudes Routes. PASS aplica únicamente a presentación responsive/legibilidad visual de esta candidata, no al funcionamiento de las acciones ni al QA L3 global. T022 global permanece `PARTIAL` por 403/autorización role-denied, aislamiento con segundo tenant y casos de escritura/cleanup aún pendientes.

### Retest independiente T022 · ajuste tipográfico actual (2026-12-16)

| Vista / criterio | Desktop 1440×900 CSS px, zoom 100%, DPR 1x | Móvil 390×844 CSS px, zoom 100%, DPR 1x | Resultado |
|---|---|---|---|
| Candidata/viewport | `localhost:4200`; Angular dev mode y Vite connected con HMR de estilos. Canvas de Safari RDM autoajustado a 78% para desktop. | Misma candidata local; canvas RDM 100%. | PASS · build remoto/publicación no evaluados |
| Escala tipográfica | Lectura visual legible. Estilos propios fijan 16px a textos principales, contenido, filtros, datos de tablas y controles; elementos secundarios como metadata, encabezados/badges y labels usan 14px. | Cuerpo/títulos legibles y tarjetas muestran labels/valores sin apretarlos. | PARTIAL · no medí font-size computado ni hice comparación automatizada con CSS de plantilla; el 78% de canvas afecta el tamaño físico de captura desktop. |
| Operadores | Cabeceras y datos en tabla separada; acciones visibles; sin labels móviles dentro de celdas. | Tarjeta muestra código, nombre, teléfono, estado y acciones. | PASS |
| Unidades | Columnas Código/Placas/Marca/Modelo/Estado/Acciones, filas separadas y sin labels móviles en desktop. | Tarjetas con campos, estados y acciones; registros extra accesibles con scroll vertical. | PASS |
| Ubicaciones | Columnas Clave/Nombre/Tipo/Coordenadas/Estado/Acciones separadas; sin labels móviles en celdas desktop. | Tarjetas contienen campos, coordenadas, estado y acciones completas. | PASS |
| Rutas | Columnas Código/Origen/Destino/Distancia/Duración/Estado/Acciones separadas; sin labels móviles en celdas desktop. | Código, extremos, distancia/duración, estado y acciones completos en tarjeta. | PASS |
| Programación de Viajes | Recursos/bloque de armado y tabla con Viaje/Ruta, Operador, Camión, Horario, Estado; sin labels móviles duplicados en tabla desktop. | Recursos apilados; bloque de armado y tarjeta completa de viaje legibles tras scroll vertical. | PASS visual; sin drag/drop ni confirmar |
| Jornadas y Eventos | Paneles de jornadas/eventos separados; jornada y estado vacío legibles. | Paneles apilados; jornada abierta y empty-state visibles/legibles. | PASS |
| Acciones de negocio / integraciones | Sin interacción. | Sin interacción ni escritura. | NO EJECUTADO · fuera del retest visual |

**Evidencia/límites:** observación visual y árbol AX de Safari RDM; navegación entre rutas y pestañas informativas, además de scroll vertical para contenido bajo el fold. No se accionó ningún botón de negocio, no se escribió, no se confirmó viaje ni se llamó Google Routes. El desktop viewport conserva 1440×900 CSS px pero su canvas fue escalado a 78% por el inspector; zoom Safari permaneció al 100%. La pestaña de plantilla no compartía el mismo canvas RDM, de modo que la igualdad exacta de escala tipográfica no se puede dictaminar con una comparación visual de capturas. No se inspeccionaron estilos computados en DOM. Mobile es emulación, no dispositivo físico.

**Dictamen del retest:** PASS visual para estructura de tablas desktop, tarjetas/responsive y legibilidad de las seis vistas inspeccionadas; PARTIAL para confirmar igualdad exacta con baseline plantilla. T022 L3 global permanece `PARTIAL` por aislamiento entre compañías y fixtures de escritura/cleanup. El caso 403 se omitió por decisión PO; este retest no produce `QA_PASSED`.


### Decisión PO · omitir caso 403 por rol

El PO indicó saltar la prueba que requiere un usuario autenticado SIN ACCESO y terminar las restantes. Se registra `OMITIDA POR PO`, nunca PASS. Esto no cubre aislamiento entre compañías ni pruebas persistentes de atomicidad/idempotencia/traslape, que conservan sus propios prerequisitos. Se autorizó al Tester a ejecutar las comprobaciones UI no persistentes (clic, drag/drop, limpiar borrador, confirmación incompleta sin request de escritura y lecturas de Eventos) en DEV; Routes y el botón Confirmar con un viaje completo siguen fuera.


### Confirmación manual PO · drag/drop en Safari

Tras la orden de probar el arrastre físico, el PO respondió “listo”. En Safari quedó visible el bloque con operador, ruta y camión en sus slots; no se pulsó Confirmar Viaje y la lista mantiene un único viaje. Esto se registra como verificación manual/observación posterior del PO, no como QA independiente del Tester ni como prueba de persistencia. El Tester no pudo observar eventos CDK con CUA; el Developer no encontró causa y no cambió código. T022 continúa PARTIAL por los casos persistentes/tenancy.


### T022 · intento manual de conflicto por traslape del PO

| Caso | Resultado | Evidencia y límite |
|---|---|---|
| Rechazo de asignación traslapada | OBSERVADO MANUALMENTE POR PO; QA independiente pendiente | Salida propuesta 9:35–11:05 pm, mismo operador que VIA-2 (9:05–10:35 pm), unidad T02. UI mostró error de operador/unidad ocupado; estado accesible de Safari mostró 2 viajes (VIA-1 y VIA-2), sin tercera fila. No se capturó status HTTP ni refresh posterior; no se declara PASS independiente. |


### T022 · reintento idempotente (resultado manual PO)

| Caso | Resultado | Evidencia y límite |
|---|---|---|
| Repetir exactamente la misma confirmación | PASS manual reportado por PO | PO informa que el reintento funcionó y no duplicó el viaje. Sin response IDs/status HTTP/captura del segundo envío; no es ejecución independiente del Tester. No se repitió el POST. |

### T022 · retest tipográfico computado tras ajuste Developer (2026-12-17)

| Elemento | RuttoWeb local, RDM 1440×900 | Plantilla local, RDM 1440×900 | Resultado |
|---|---:|---:|---|
| Body | 14/21 px | 14/21 px | PASS del par |
| Enlace nav lateral | 14/21 px | 14/21 px | PASS del par |
| Título de página | 20/22 px (`h1`) | 20/24 px (`h4`) | PARTIAL: font-size igual, line-height difiere 2 px; niveles semánticos distintos |
| `table th` / `table td` | ambos 14/21 px | ambos 14/21 px | PASS de ambos pares |
| Campo de búsqueda | 12.000001/18 px | 12.000001/18 px | PASS del par (≈12/18 px) |
| Botón/acción | 13/19.5 px | 13/19.5 px | PASS tipográfico; función/copy distintos |

**Evidencia y límites:** Safari Web Inspector `getComputedStyle` en RUTTO `localhost:4200/operacion/programacion-viajes` y plantilla `127.0.0.1:4301/clinical-labs/lab-tests`; RDM configurado 1440×900 CSS px, DPR seleccionado 1×, escala visual 1; viewport efectivo 1694×1057 vs 1694×1058. El canvas de Inspector se muestra al 28%; la diferencia de altura efectiva es 1 px. Sin operaciones de negocio, escrituras, credenciales o Routes. `Operadores` no es homólogo al KPI de plantilla 24/28.8 px. Dictamen de esta medición: `PARTIAL` por el interlineado del título y cobertura de una sola vista. No es PASS general, publicación remota ni QA L3; SPEC06/T022 global permanece PARTIAL.

### T022 · retest final del interlineado del título (2026-12-17)

| Elemento | RuttoWeb local | Plantilla local | Resultado |
|---|---:|---:|---|
| Título de página | `h1.page-title` 20/24 px | `h4` Lab Tests 20/23.999998 px (≈20/24) | PASS del par tipográfico |

**Condiciones/evidencia:** Safari Web Inspector `getComputedStyle`, RDM 1440×900 CSS px, DPR seleccionado 1×, zoom 100%, `visualViewport.scale=1`; viewport efectivo RUTTO 1694×1056 vs plantilla 1694×1058. La diferencia de altura es 2 px; canvas de Inspector al 28% sin afectar escala CSS. Solo candidata local y esta vista; sin negocio, writes ni Routes. El residuo de line-height queda resuelto para el par comparado. T022 global sigue PARTIAL por L3 y este resultado no acredita publicación remota ni `QA_PASSED`.

### T022 · persistencia SQL independiente · 2026-12-28

| Caso | Resultado | Evidencia y límite |
|---|---|---|
| Idempotencia | PASS | SP real, mismos IDs y un par; Created true/false. Solo SQL. |
| Aislamiento | PASS | SP real rechaza recursos de compañía sintética 52003 y compañía no autorizada 52002. Sin segunda identidad autenticada HTTP. |
| Atomicidad | PARTIAL | Copia temporal PASS: INSERT Jornada observado, error 547 en Viaje, rollback con 0/0 filas y transacción 0. SP real: rollback de transacción envolvente comprobado; falta fallo intermedio en SP real. |

Ver TEST_REPORT y [harness](qa-t022/README.md). Limpieza por rollback y verificación de etiquetas/compañías sintéticas ausentes. QA L3 global permanece PARTIAL.
