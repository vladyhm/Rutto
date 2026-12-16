# Cobertura de QA · SPEC 02

**Productor** Tester de Tribu 01

**Corte** 2026-12-10 · America/Mexico_City

**Evidencia** [Informe independiente](TEST_REPORT.md) · [Matriz](../../specs/002-login-cover-rutto/quickstart.md)

## Primer corte · revisión de código y archivos

| Caso | Criterio y requisitos | Dictamen | Evidencia y condición de salida |
| --- | --- | --- | --- |
| QA-01 · Estructura, colores y marca | SC-001 · FR-001, FR-002, FR-004 | PARTIAL | Estructura revisada contra el cover original, valores SCSS compilados y archivos de marca coincidentes. Cotejo visual, cascada y fuente bloqueados sin build ejecutable. |
| QA-02 · Proveedor social | SC-002 · FR-003 | PARTIAL | AST con un único proveedor Google y SVG idéntico al original. Visibilidad y carga del icono en ejecución bloqueadas. |
| QA-03 · Viewports 390 y 1440 | SC-003 · FR-006 | BLOCKED | Las clases adaptativas y el breakpoint existen. Falta abrir la candidata, medir el ancho de desplazamiento y comprobar la usabilidad del formulario en ambos tamaños. |
| QA-04 · Envío y Google | SC-004 · FR-005 | PARTIAL | Solo se cancela el evento de envío, Google carece de handler y la única ruta carga el login. Falta comprobar ruta y solicitudes de autenticación al interactuar en navegador. |
| QA-05 · Scripts de verificación | Soporte de T006 | BLOCKED | `npm run build` y `npm test -- --watch=false` terminaron con código 127 porque falta `ng` en RuttoWeb. |

## Dictamen vigente · build y navegador

| Caso | Criterio y requisitos | Dictamen | Evidencia |
| --- | --- | --- | --- |
| QA-01 · Estructura, colores y marca | SC-001 · FR-001, FR-002, FR-004 | PASS | Cotejo de capturas con estructura de la plantilla y paleta del nodo Figma. Colores computados, fuente Inter cargada y logo verificado. |
| QA-02 · Proveedor social | SC-002 · FR-003 | PASS | Google visible y único en ambos tamaños. El SVG se cargó correctamente. |
| QA-03 · Viewports 390 y 1440 | SC-003 · FR-006 | PASS | El documento y el cuerpo midieron el mismo ancho que el viewport en 390 × 844 y 1440 × 900. Los controles quedaron dentro de la vista. |
| QA-04 · Envío y Google | SC-004 · FR-005 | PASS | Los intentos con botón, Enter y Google conservaron la URL. Cero solicitudes, navegaciones, ventanas o errores de página durante las interacciones. |
| QA-05 · Scripts de verificación | Soporte de T006 | PASS | Build Angular con código 0 y Karma con Chromium temporal, 3 de 3 pruebas y código 0. |

## Reapertura · retest T008

Candidata `ce80713b70f6dc9f30f40421cd048569af3c0d689a05f32a428bf1ee60424075`. Evidencia en [TEST_REPORT.md](TEST_REPORT.md).

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Panel corregido y paleta | SC-001 | PASS | Logo arriba, texto a la izquierda sin recuadro, tres beneficios al pie, Inter cargada, geometría de bloques medida y dos capas blur. El degradado conserva ángulo y paradas. |
| Proveedor y marca | SC-002 | PASS | Logo e icono Google cargaron en ambos tamaños. Solo Google visible. |
| Regresión de tamaños | SC-003 | PASS | Panel lateral oculto en 390 × 844 y de 720 px de ancho en 1440 × 900, sin desbordamiento horizontal. Formulario y controles visibles en ambas vistas. |
| Regresión de interacción | SC-004 | PASS | Envío con botón y Enter, además de clic en Google. Cero solicitudes, navegaciones, ventanas secundarias y errores durante las acciones. |

## Retest T010 · candidata final del ajuste

Candidata `3377521e2fbc8bab59c00908422470599c8a429b2b1d81446869738d5b42113c`. Evidencia y capturas en [TEST_REPORT.md](TEST_REPORT.md).

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Centrado, espaciado y tipografía | SC-001 | PASS | Logo centrado en escritorio y móvil. Panel cotejado a 420 × 717 con la referencia, con posiciones verticales y saltos de línea coincidentes, 83 px de aire final e Inter cargada con métricas esperadas. |
| Marca y proveedor | SC-002 | PASS | Cargaron la marca y el SVG de Google. Google fue el único proveedor en ambos tamaños. |
| Regresión de tamaños | SC-003 | PASS | Formulario y controles dentro de 390 × 844 y 1440 × 900. Lateral oculto en móvil. El documento y el cuerpo no excedieron el ancho disponible. |
| Regresión de interacción | SC-004 | PASS | Botón, Enter y Google mantuvieron la ruta y produjeron cero solicitudes, navegaciones, ventanas secundarias y errores de página durante las acciones. |

## Retest T012 · escritorio amplio y regresión móvil

Candidata `cc99ef410313f2c9bc499c09327172900dc53f20bef4a28b1acb325a0963dd7f`. Evidencia y capturas en [TEST_REPORT.md](TEST_REPORT.md).

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Escala, orden y alineación | SC-001 | PASS | Cotejo de antes y después. Inter cargada, tamaños computados coherentes con `clamp()`, proporción 5/12 y 7/12, bloque común de marca de 408–490 px, logo y formulario centrados en sus respectivos paneles. |
| Marca y proveedor | SC-002 | PASS | Logo y Google cargaron. Google fue el único proveedor visible en los cuatro tamaños. |
| Regresión de tamaños | SC-003 | PASS | Sin desbordamiento y formulario completo a 390 × 844, 1440 × 900, 1875 × 998 y 1920 × 1080. |
| Regresión de interacción | SC-004 | PASS | La ruta se conservó y no hubo solicitudes, navegación, ventanas secundarias ni errores de página con botón, Enter y Google en los cuatro tamaños. |

## Retest T014 · comportamiento de login-cover

Candidata `9656e3e24c8089852127b9cd55ee747f4f70cd383c58360241702c1036357ddb`. Evidencia y capturas en [TEST_REPORT.md](TEST_REPORT.md).

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Composición y adaptación en navegador | SC-001 | PASS | Ruta original HTTP 200. Ambas vistas muestran columnas 50/50 en los cuatro tamaños de escritorio. RUTTO centra ambos bloques. A 991 y 390 px el lateral se oculta y el logo se muestra sobre el formulario. |
| Marca y proveedor | SC-002 | PASS | Logo y Google cargados. Google fue el único proveedor visible en los seis tamaños. |
| Regresión de tamaños | SC-003 | PASS | Formulario completo y sin desbordamiento a 390 × 844, 991 × 844, 1024 × 768, 1440 × 900, 1875 × 998 y 1920 × 1080. |
| Regresión de interacción | SC-004 | PASS | Botón, Enter y Google conservaron la ruta en los seis tamaños. Cero solicitudes, navegaciones, ventanas secundarias y errores durante las acciones. |

## Retest T016 · tamaño del logo

Candidata `1c8b370c09dda5151720c4d4e033ea7ba587c74f0d115c9436a8d6306e4a7f9c`. Evidencia y capturas en [TEST_REPORT.md](TEST_REPORT.md).

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Logo mayor y centrado | SC-001 | PASS | Respecto a T014, creció de 258 a 310 px en móvil, de 288 a 336 px a 1440 y de 344 a 420 px a 1920. Se mantuvo centrado y separado del siguiente elemento en las tres vistas. |
| Marca y proveedor | SC-002 | PASS | Cargaron el logo y el icono de Google. Google fue el único proveedor visible. |
| Regresión de tamaños | SC-003 | PASS | Sin desbordamiento ni superposición y formulario completo a 390 × 844, 1440 × 900 y 1920 × 1080. |
| Regresión de interacción | SC-004 | PASS | Botón, Enter y Google conservaron la URL. Cero solicitudes, navegaciones, ventanas secundarias, errores de página y cargas fallidas. |

## Retest T018 · intensidad del degradado

Candidata `ca390bafedc39c3d9d2e46679da7418504a21fbf7315b213f0d060e5917c8718`. Mediciones y capturas en [TEST_REPORT.md](TEST_REPORT.md).

| Caso | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Gradiente y legibilidad | SC-001 | PASS | Ángulo exacto en fuente y tres paradas confirmadas en Chromium. Transición continua a 1440 y 1920. Contraste de texto mínimo de 5.35:1 y 5.45:1 respectivamente en el muestreo. |
| Proveedor y adaptación | SC-002, SC-003 | PASS | Google único, lateral oculto a 390 × 844 y controles dentro de la vista, sin desbordamiento en los tres tamaños. |
| Regresión de interacción | SC-004 | PASS | Botón, Enter y Google conservaron la URL, con cero solicitudes, navegaciones, ventanas, errores o cargas fallidas en los tres tamaños. |
