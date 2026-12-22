# TEST REPORT — SPEC05 / Google Maps location picker

Rol: Tester independiente. Fecha: 2026-12-16, America/Mexico_City.

Candidata CSS retest: TS SHA-256 `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc`; SCSS SHA-256 `9851e4d63747b723f8d6a6e93196f5e2423ab16a80ed4ec4e722863c57836986`. Se amplió el modal a 720 px y el mapa a 260 px.

## Acuse de preparación

- Candidata recibida: `RuttoWeb` local, SHA-256 de `locations-routes.component.ts`: `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc`.
- Entorno inspeccionado: Safari en `http://localhost:4200/catalogos/ubicaciones-rutas`, viewport 1920×990. Safari remoto Apple Events disponible.
- Datos de prueba: fixture sintético Tester UBI-30004 creado por UI, editado/refrescado y dejado Inactivo. No se inspeccionaron otros registros ni secretos.
- Acceso: la interfaz permitió abrir Agregar y ejecutar validación/cancelación; no se intentó una sesión/API separada. Sin cambios Cloud/API/DB/SP.

## Resultado

QA independiente verificó layout del modal ampliado, validación/cancelación, fallback manual con persistencia y edición/refresco del fixture propio. El mapa apareció visualmente en Safari con teselas y atribución; el primer FAIL se debió a buscar un `<canvas>` nativo, que Maps no usa aquí. La inspección visual se completó en 390×844 y 1440×870 (macOS no permitió exacto 1440×900); teselas y controles visibles en ambos. Places búsqueda/selección, clic/arrastre y recuperación de SDK siguen pendientes.

| Caso QA | Estado | Evidencia/límite |
|---|---|---|
| Acuse de candidata y entorno | PASS | Hash y viewport anotados arriba. |
| Mapa visible / primera apertura | PASS | Inspección visual confirmó teselas/localidades/atribución a 390×844 y 1440×870; el selector `<canvas>` nativo era incorrecto. |
| Places buscar/elegir / sin resultados | BLOCKED | No se ejecutó búsqueda. |
| Punto por clic/arrastre | BLOCKED | El mapa se confirmó visualmente después; interacción no ejecutada por Tester. |
| Coordenadas manuales válidas y guardado | PASS | UBI-30004 creado por UI; fila y coords exactas confirmadas, baja lógica posterior. |
| Crear/editar/refresh/baja lógica | PASS | Fixture propio UBI-30004; coords restauradas, editadas, confirmadas tras refresh y estado Inactiva preservado. |
| Coordenadas fuera de rango / Cancelar | PASS | El modal permaneció abierto tras el valor fuera de rango, sin filas añadidas; Cancelar lo cerró sin guardar. |
| Responsive 390×844 y 1440×870 | PASS | Dialog 374 px móvil/720 px escritorio; mapa visible 330×190 / 676×260, sin overflow y controles visibles. macOS limitó el alto disponible; no se obtuvo 1440×900 exacto. |
| Fallo SDK y recuperación | BLOCKED | No se manipuló el SDK. |

## Dictamen Tester

QA L2 **parcial / no aprobada todavía**. CRUD manual, edición/refresh, validaciones y layout responsive pasan. Mapa visual PASS en Safari a 390×844 y 1440×870 (límite de ventana impidió 1440×900 exacto). Falta completar búsqueda/no resultado Places, refinamiento por clic/arrastre y fallo/recovery SDK. No declarar `QA_PASSED` hasta cubrir esos casos.

### Retest de discrepancia de render — 2026-12-16

Con el formulario Agregar ya abierto, el componente reportó `mapLoadState=ready`, `mapErrorMessage` vacío; `window.google` y `gmp-place-autocomplete` presentes. El modal no mostraba aviso “no está disponible”. Sin embargo, no había canvas conectado al DOM (ancho 0, alto 0), también después de esperar 9 segundos. Resultado del caso **mapa visible: FAIL de render en esta sesión** (estado interno ready sin mapa visible); no se hizo llamada adicional a Places ni CRUD. La pantalla quedó en formulario sin cambios guardados.

### Retest acotado de fallback manual (sin mapa) — 2026-12-16

Preflight: Safari mostraba 16 filas del catálogo, sin modal, y el botón “Agregar ubicación” estaba presente. Se hizo clic en ese botón una vez; la consulta inmediata confirmó que `#locations-routes-modal.show` seguía ausente. Según el alcance del retest, se detuvo sin ingresar valores, sin llamadas CRUD, sin crear fixture y sin reintentar. El caso fallback manual queda **BLOCKED** por imposibilidad de abrir el modal desde la UI en esta sesión; no se afirma fallo de autorización porque no hubo petición API ni respuesta HTTP.

**Transición tardía observada:** un segundo después del click único ya descrito, `#locations-routes-modal.show` apareció visible. Se cerró mediante Cancelar sin ingresar datos ni guardar. Por tanto, el modal abre con retraso en esta sesión; el caso de crear/persistir el fixture Tester no se ejecutó, y el fallback manual permanece BLOCKED para esta corrida.

### Fallback manual independiente — 2026-12-16

- Abierto Agregar y esperado 1 s: modal disponible.
- Ingresados por UI datos sintéticos propios: `TESTER-SPEC05-1797398936914`, Patio, `17.955678`, `-102.193456`.
- Guardar: PASS. La modal cerró y la fila apareció con ID UBI-30004, tipo, coordenadas exactas y estado Activa. La lista refleja la lectura posterior al guardado.
- Baja lógica por UI: PASS. Se confirmó el diálogo y la fila pasó a Inactiva manteniendo coordenadas; no se usó API directa ni DB.
- Alcance: valida fallback manual/persistencia del caso tester. No se probó Maps/Places. Fixture propio queda inactivo.

### Edición de fixture tester inactivo — 2026-12-16

Se abrió Editar en UBI-30004 desde su fila Inactiva. El formulario restauró `17.955678 / -102.193456`. Se actualizaron por UI a `17.956789 / -102.194567`; el modelo reflejó `activa=false`. Tras Guardar, la fila confirmó las coordenadas nuevas y estado Inactiva. Después de recargar la página, la fila volvió a aparecer con las mismas coordenadas y estado Inactiva. **PASS**. No se tocaron Maps/Places, clave, estado activo ni otros registros.

### Responsive independiente — 2026-12-16

Ventana Safari restaurada al terminar a bounds `{0,0,1920,1080}`. Viewports medidos con Agregar abierto (sin guardar datos):

| Viewport | Resultado de layout | Medidas visibles | Mapa |
|---|---|---|---|
| 390×844 | PASS de layout | `scrollWidth/clientWidth=390/390`; modal x=8, ancho 374, derecha 382; inferior 836 dentro del viewport; campos y botones Cancelar/Guardar visibles (acciones en y=824). | FAIL de render: sin canvas. |
| 1440×900 | PASS de layout | `scrollWidth/clientWidth=1440/1440`; modal x=470, ancho 500, derecha 970; inferior 872; campos y acciones visibles (y=797.5). | FAIL de render: sin canvas. |

Sin desbordamiento horizontal y los controles principales visibles/alcanzables en ambos tamaños. Se cerró con Cancelar, sin guardar; bounds restaurados exactamente a `{0,0,1920,1080}`. Al momento de cierre Safari confirmó el modal cerrado.

### Retest responsive candidata CSS — 2026-12-16 (mediciones DOM iniciales; selector de canvas corregido después)

Verificada candidata con TS SHA-256 `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc` y SCSS SHA-256 `9851e4d63747b723f8d6a6e93196f5e2423ab16a80ed4ec4e722863c57836986`.

| Formulario/viewport | Medición | Resultado |
|---|---|---|
| Agregar 1440×900 | Dialog x=360, ancho=720, right=1080; documento 1440/1440; campos/acciones visibles | Layout PASS. Canvas ausente: mapa FAIL. |
| Editar UBI-30004 1440×900 | Dialog ancho=720; coords restauradas 17.956789/-102.194567 | Edit modal abrió; verificación desktop se cambió a móvil antes de medir todo. |
| Editar UBI-30004 390×844 | Dialog x=8, ancho=374, right=382, bottom=836; doc 390/390; campos/Cancelar/Guardar visibles | Layout PASS, sin overflow. No hay canvas en el DOM: mapa FAIL. Coordenadas intactas; no se guardó. |

Editar se cerró con Cancelar. Safari restaurado a bounds `{0,0,1920,1080}`.

### Conciliación visual del mapa en candidata CSS — 2026-12-16

Reabriendo Agregar en Safari (1920×990 viewport), la zona del mapa sí mostraba teselas Google visibles, nombres de localidades, atribución y control de pantalla completa; no era panel vacío ni error. El estado interno reportó `mapLoadState=ready`, `mapErrorMessage=""`. `.location-map-canvas` estaba conectado, `display:block`, 676×260 CSS px (scroll 1014×373); `.location-map-viewport` conectado, 678×260 (scroll 676×260). La inspección anterior buscó un elemento `<canvas>` nativo y por eso no detectó el mapa; esa observación no describe el render real de Maps. Caso mapa visible en esta apertura: **PASS**, inspección visual directa en Safari (sin screenshot conservado). No se interactuó con Places ni datos. Se cerró con Cancelar.

### Validación visual en tamaños solicitados — candidata CSS nueva — 2026-12-16

| Viewport medido | Dialog | `.location-map-canvas` / viewport | Observación visual |
|---|---|---|---|
| Desktop 1440×870 (se solicitó 1440×900; macOS limitó bounds y el innerHeight resultó 870) | 720×814 | 676×260 / 678×260 | Teselas Google, localidades y atribución visibles. Inspección visual directa en Safari; sin screenshot conservado. |
| Móvil 390×844 | 374×828 | 330×190 / 332×190 | Teselas Google, localidades y atribución visibles. Inspección visual directa en Safari; sin screenshot conservado. |

`mapLoadState=ready` en ambos. La inspección visual válida confirma el mapa visible; FAIL anteriores por ausencia de `<canvas>` nativo son falsos positivos de selector. En móvil el pie queda parcialmente bajo el borde del viewport en la captura inicial; este retest no desplazó scroll ni interactuó con controles. Formulario cerrado mediante Cancelar; Safari restaurado a bounds reportados por macOS `{0,30,1920,990}`.


### Corrección de dictamen visual — 2026-12-16

Una revisión posterior de Safari mostró teselas/localidades de Google, atribución y control fullscreen en el contenedor de 676×260 px. La implementación utiliza nodos `div`, no un elemento HTML `<canvas>`; por ello, la búsqueda anterior de `<canvas>` y el FAIL de canvas ausente eran falsos positivos. El resultado de mapa en 1920×990 cambia a PASS visual. Se mantiene pendiente una inspección visual explícita del mapa en 390×844 y 1440×900; las mediciones de ancho/layout sí pasan en ambos tamaños.

### Places selección física — intento acotado — 2026-12-16

Se abrió Agregar a viewport 1920×870, con mapa visible. El intento de enfocar el widget y enviar texto por teclado del sistema no colocó foco en el campo interno de Places (`document.activeElement` quedó como DIV); en la captura el campo seguía vacío y las coordenadas permanecieron vacías. No apareció sugerencia y no se seleccionó dirección. Por tanto, búsqueda/selección y no-result real **BLOCKED/no ejecutados**, no PASS. No se alteraron valores sintéticamente, no hubo CRUD; se cerró con Cancelar. La automatización disponible permite Apple Events JS, pero no interacción física de puntero/teclado con el control interno, y no se modificaron permisos.
