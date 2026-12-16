# Informe de QA independiente · SPEC 02

**Productor** Tester de Tribu 01

**Corte** 2026-12-10 · America/Mexico_City

**Dictamen del primer corte** PARTIAL. Revisión de código y archivos completada. Compilación, pruebas de Angular y validación en navegador bloqueadas en ese corte.

## Acuse de candidata y entorno

Recibí T006 para RuttoWeb y comprobé desde macOS ARM64 con Node.js `v24.23.0` y npm `11.21.3`. La candidata es el árbol local de `RuttoWeb`, congelado por Developer para la revisión. Los casos de interacción usarán datos sintéticos, por ejemplo `operador.qa@example.invalid` y una contraseña de prueba. Este corte no requiere credenciales ni acceso a servicios de autenticación.

| Archivo | SHA-256 de la candidata |
| --- | --- |
| `login.component.html` | `0b5fdb9d21387b58d93679bbbba30ea2b2be950cd2964d673cfee0b5bfccd187` |
| `login.component.scss` | `a69922067bce558bc34db39be257537437c4529cf749db29227e396a871a6d9d` |
| `login.component.ts` | `b8b3cb738e03d87e3020fe7ee9b2fe25c413a220045c3e08e1c5555c84b34103` |
| `app.routes.ts` | `61aacd5fe5e7a10c18a42fd2368534e8ad6388202c639cca13bfec29ac241354` |
| `angular.json` | `193cb447cd499734c55d31547ce17a61b0bbb133ab6476c2fa73182fe745c2d9` |

## Resultado y evidencia

- **Estructura y paleta.** Contrasté el HTML con el `login-cover` de la plantilla aprobada. Se reutilizan la cuadrícula, las mitades `col-lg-6`, el panel `login-covers`, la tarjeta del formulario y la composición de controles. El logo ocupa el bloque de marca de la cabecera del formulario. Compilé el SCSS con Sass local de la plantilla. Contiene las tres paradas del panel, la última al 30 %, los tonos de encabezados, textos y etiquetas, y las tres paradas del botón. El CSS heredado declara Inter desde Google Fonts. Falta confirmar cascada, carga de la fuente y cotejo visual con Figma en navegador.
- **Archivos y proveedores.** Comparé los binarios mediante `cmp`. El logo publicado coincide con `Imagenes/Rutto.png` y el SVG de Google coincide con el de la plantilla aprobada. La configuración Angular copia `public` y los dos recursos resuelven a archivos presentes bajo ese directorio. El AST de la plantilla contiene un único botón social, Google, y ninguna referencia a Facebook o Apple.
- **Reglas adaptativas.** El panel lateral usa `d-none d-lg-flex`, igual que el original, y la tarjeta ocupa la columna restante. El SCSS contiene una regla hasta `991.98px`. Quedan pendientes la medición de desbordamiento horizontal y comprobar que el formulario se pueda usar a `390 × 844` y `1440 × 900`.
- **Controles y rutas.** Analicé la plantilla con `parseTemplate` del compilador Angular ya presente en la plantilla local. Hay un formulario, cero enlaces y el único evento enlazado es `submit` con `$event.preventDefault()`. El botón principal tiene `type="submit"`; Google tiene `type="button"` y carece de handler. La ruta es solo la raíz y carga `LoginComponent`. En el código revisado no hay acceso a sesión ni invocación de API de autenticación. Falta confirmar la navegación y el panel de red con la app ejecutándose. La importación de Inter durante la carga inicial es independiente de las acciones.
- **Corrección durante el preflight.** El HTML provisional `04ca4194…` tenía un cierre `</form>` fuera del formulario. Avisé a Coordinator. En la candidata congelada `0b5fdb9d…` el compilador de plantillas no devuelve errores y se constataron de nuevo los dos controles. También verifiqué que la configuración de Karma apunta a una hoja de estilos presente.

## Bloqueo y reanudación

Ejecuté `npm run build` y `npm test -- --watch=false` sobre la candidata congelada. Ambos terminaron con código `127` y `sh: ng: command not found`. El compilador que utilicé para analizar el HTML y Sass solo acreditan esos dos archivos. Coordinator informó `ENOTFOUND` al resolver el registry durante la preparación de dependencias. En este corte no hubo una instancia Angular de RuttoWeb accesible para observar la vista.

La condición de reanudación es disponer de las dependencias locales de la candidata o de un build verificable correspondiente a estos hashes para el navegador. Con eso queda pendiente ejecutar la matriz en ambos tamaños, comparar la referencia visual y capturar las observaciones de ruta y red al enviar y activar Google. Las pruebas del proyecto requieren el CLI y su entorno de pruebas.

## Retest en navegador · candidata con dependencias resueltas

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Comprobé la candidata actualizada desde el mismo macOS ARM64. Los hashes del HTML, SCSS, componente, rutas y configuración Angular siguen coincidiendo con el primer corte. Las dependencias de navegador se instalaron en un directorio temporal fuera de RuttoWeb y se ejecutaron con Chromium `160.0.8195.19`.

| Entrada actualizada | SHA-256 |
| --- | --- |
| `package.json` | `df256505851f333359f142d7bdd7f7cd351dd2312e0ff100149205040e5394bd` |
| `package-lock.json` | `bc5ef1188f2fd1e81cd56bdd32aa19881d41bf2e021cf9a769070e4b651b0d24` |

`CI=true npm run build` terminó con código 0 y produjo `dist/angular/browser`. Serví ese build solo en loopback para ejecutar la matriz. La verificación de navegador terminó con código 0.

- **QA-01.** A 1440 × 900, los paneles del cover conservan la composición de la plantilla y el logo se muestra sobre el formulario. A 390 × 844, el panel lateral se oculta y el formulario queda completo. Leí los colores computados y visité el nodo Figma aprobado. El panel usa `#E0F2FE`, `#E6F7F5` y `#0284C7` al 30 %. El botón usa `#019DD5`, `#00B5E2` y `#BAEAFF`. Los cinco selectores de texto devuelven los tonos esperados y se cargó Inter. La disposición del logo sobre el formulario y la cuadrícula de dos mitades siguen el cover Angular. La referencia Figma coloca el logo a la izquierda y presenta elementos de texto y recuperación que no forman parte de los criterios de composición del SPEC. [Referencia Figma aprobada](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Sin-t%C3%ADtulo?node-id=22-2)
- **QA-02.** En ambos tamaños el logo de marca y el icono de Google cargaron. Google fue el único proveedor visible.
- **QA-03.** `innerWidth`, `documentElement.scrollWidth` y `body.scrollWidth` coincidieron en 390 y 1440 respectivamente. Verifiqué los rectángulos de los controles y el formulario completo dentro de ambos viewports.
- **QA-04.** En ambos tamaños ingresé credenciales sintéticas, pulsé el botón principal, repetí con Enter y pulsé Google. La URL se mantuvo. El observador registró cero solicitudes, navegaciones principales, ventanas secundarias y errores de página durante las interacciones.

Capturas de la vista inicial en [390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-login-390.png) y [1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-login-1440.png).

`CI=true CHROME_BIN=<Chromium temporal> npm test -- --watch=false --browsers=ChromeHeadless` compiló, inició Karma 6.4.4 en loopback y terminó con código 0 y `TOTAL: 3 SUCCESS`. El resultado resuelve el bloqueo anterior del ejecutable Chrome en la ruta del sistema.

**Dictamen vigente** PASS para SC-001 a SC-004 y para los scripts de verificación de T006 sobre la candidata registrada arriba.

## Reapertura · retest T008 del panel izquierdo

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Recalculé en macOS ARM64 el SHA-256 del manifiesto ordenado de archivos de la candidata `ce80713b70f6dc9f30f40421cd048569af3c0d689a05f32a428bf1ee60424075`. Coincide con Developer. El HTML del login tiene hash `4069aa394625c5e25507249353e0cb80fc84d454057746b764f332eef9870161`; el SCSS, `2c3a793c3c39f3e9f1eb46e14dbbb20e69a171676ed12568030d4cb90d1656b9`. Serví el build de producción de T007 únicamente en loopback y probé con Chromium temporal `160.0.8195.19`.

| Caso | Evidencia de la candidata corregida | Resultado |
| --- | --- | --- |
| Panel a 1440 × 900 | Cotejé la captura con el nodo Figma. El logo está arriba, título y descripción alineados a la izquierda y sin borde de recuadro. Los tres beneficios están al pie. El cover conserva la división en mitades, por lo que el título ocupa una línea a este ancho. Las marcas de confirmación usan iconos de 20 px de la implementación, sin el aro del nodo Figma. | PASS dentro de los criterios del SPEC |
| Tipografía y espaciado | `document.fonts` confirmó Inter variable con estado `loaded` en ambos tamaños. Título 700 a 24/30 px, descripción 400 a 14/21 px y beneficios 400 a 13/19.5 px. Padding 48 × 32 px, 15 px reales tras el logo, 16 px reales entre los bloques de título y descripción y 8 px entre las tres filas de beneficios. Separador superior de 1 px con 17 px de padding. | PASS |
| Degradado y capas | Ángulo exacto `120.32585050038857deg` en el SCSS. Chromium lo serializa como `120.326deg` y devolvió las tres paradas esperadas, la última al 30 %. Las dos capas computadas miden 256 × 256 px, tienen radio de 50 %, blur de 64 px y los colores con transparencia del SPEC. Sus posiciones son arriba a la derecha y abajo a la izquierda. | PASS |
| Vista a 390 × 844 | Panel lateral oculto según el cover, logo sobre el formulario, Google visible y controles dentro de la vista. El viewport, documento y cuerpo midieron 390 px. En escritorio midieron 1440 px. | PASS |
| Regresión de interacción | En ambos tamaños completé los campos con datos sintéticos, envié con botón y Enter y activé Google. La URL permaneció igual y hubo cero solicitudes durante las acciones, navegaciones, ventanas secundarias, errores de página y cargas fallidas. Google siguió siendo el único proveedor visible. | PASS |

**Dictamen T008** PASS para la corrección visual y su regresión de navegador. Se conserva la evidencia del corte anterior de Karma. La matriz T008 se ejecutó con el build de la candidata corregida.

[Referencia Figma aprobada](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Sin-t%C3%ADtulo?node-id=22-2) · [Captura a 390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-panel-retest-390.png) · [Captura a 1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-panel-retest-1440.png)

## Retest T010 · centrado, aire vertical y tipografía

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Recalculé en macOS ARM64 el SHA-256 del manifiesto ordenado de la candidata `3377521e2fbc8bab59c00908422470599c8a429b2b1d81446869738d5b42113c`. Coincide con la entrega T009. Serví en loopback el build de producción de esa candidata y ejecuté la verificación independiente en Chromium temporal `160.0.8195.19`.

- **Escritorio 1440 × 900.** El panel empieza en x=10 y mide 710 px de ancho. Su eje y el centro del logo coinciden en x=365. La caja del logo mide 258 × 127 px y empieza en y=48. Las cajas de título, descripción y beneficios comienzan en y=190, y=267 e y=454 respectivamente. El separador final mide 17 px y termina en y=634, a 266 px del borde inferior del viewport. El título, la descripción y la lista quedan alineados a la izquierda y fuera de un recuadro.
- **Panel a escala de Figma.** En una comprobación adicional fijé temporalmente el panel del build a 420 × 717 px en el navegador. Cotejé la captura con el nodo 22:6. Respecto al panel, el logo empieza en x=81, centrado, y y=48. Se conservan los comienzos en y=190, y=267 e y=454, el separador de 17 px y 83 px libres después de este. El texto saltó de línea después de «en» en el título y después de «con» en la descripción, tal como en la referencia. Las marcas de confirmación siguen siendo iconos sin aro y el ancho real del cover de escritorio permite que el título quepa en una línea.
- **Tipografía.** En ambos tamaños, `document.fonts` reportó Inter variable cargada. Chromium computó 700 y 24/30 px para el título, 400 y 14/21 px para la descripción, y 400 y 13/19.5 px para los beneficios. La comparación a tamaño de referencia confirmó el tamaño visual del texto mediante el cotejo de capturas.
- **Móvil 390 × 844.** El lateral quedó oculto y el logo visible sobre el formulario y centrado en x=195. Los campos y botones permanecieron dentro de ambos viewports. Documento y cuerpo midieron 390 px en móvil y 1440 px en escritorio, sin desbordamiento horizontal.
- **Regresión.** En cada tamaño comprobé que Google era el único proveedor, que la marca y el icono cargaron, y que la ruta se conservó tras pulsar el botón principal, presionar Enter y pulsar Google con campos sintéticos. El registro de las interacciones mostró cero solicitudes, navegaciones, ventanas secundarias o errores de página.

**Dictamen T010** PASS. [Nodo Figma a 420 × 717](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Sin-t%C3%ADtulo?node-id=22-6) · [Captura del panel a esa escala](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t010-figma-scale.png) · [Captura móvil](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t010-390.png) · [Captura escritorio](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t010-1440.png)

## Retest T012 · legibilidad en escritorio amplio

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Recalculé en macOS ARM64 el manifiesto SHA-256 `cc99ef410313f2c9bc499c09327172900dc53f20bef4a28b1acb325a0963dd7f` y confirmé que corresponde a la entrega T011. Serví el build de producción en loopback y ejecuté el retest en Chromium `160.0.8195.19`. Revisé las capturas de antes y después del [informe Developer](DEV_REPORT.md).

| Viewport | Paneles marca / acceso | Bloque de marca / logo | Título / descripción / beneficios | Encabezado / campos / botón |
| --- | --- | --- | --- | --- |
| 390 × 844 | Lateral oculto | Logo móvil centrado | Lateral no visible | 20 / 14 / 12 px |
| 1440 × 900 | 591.66 / 828.33 px | 408 / 288 px | 31.68 / 17 / 15 px | 28 / 15 / 15 px |
| 1875 × 998 | 772.91 / 1082.08 px | 490 / 344 px | 38 / 20 / 17.25 px | 33.75 / 16.875 / 16.875 px |
| 1920 × 1080 | 791.66 / 1108.33 px | 490 / 344 px | 38 / 20 / 17.664 px | 34 / 17 / 17 px |

- En los tres tamaños de escritorio, los paneles miden 5/12 y 7/12 del ancho útil. El logo y el bloque de marca comparten el eje del panel izquierdo. Título, descripción y lista comparten el eje izquierdo del bloque, y la tarjeta está centrada en el panel derecho.
- El `clamp()` de cada grupo coincidió con los tamaños computados. Inter variable estaba cargada en las cuatro vistas. La separación medida entre descripción y beneficios fue de 18, 23 y 24 px en escritorio según creció el viewport. Al cotejar las capturas, los textos del panel y del formulario aumentaron de tamaño y los beneficios quedaron más cerca de la descripción.
- Los cuatro documentos y cuerpos midieron el ancho de su viewport y los controles quedaron dentro de la vista. En móvil se conservó el formulario con logo centrado. Google fue el único proveedor visible y cargó junto con la marca.
- En cada viewport completé los campos con datos sintéticos, pulsé el botón principal, repetí con Enter y pulsé Google. La URL se conservó. No se registraron solicitudes, navegación, ventanas secundarias, errores de página ni cargas fallidas.

**Dictamen T012** PASS. [390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t012-390.png) · [1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t012-1440.png) · [1875 × 998](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t012-1875.png) · [1920 × 1080](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t012-1920.png)

## Retest T014 · comportamiento de login-cover

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Recalculé en macOS ARM64 el manifiesto SHA-256 `9656e3e24c8089852127b9cd55ee747f4f70cd383c58360241702c1036357ddb`. Coincide con la candidata T013. Serví su build en loopback y, con Chromium temporal `160.0.8195.19`, abrí la candidata y la [ruta original de login-cover](http://localhost:4301/login-cover) para cada tamaño. La ruta original devolvió HTTP 200 en cada comprobación.

| Viewport | Mitades de la plantilla original | Mitades o comportamiento de RUTTO |
| --- | --- | --- |
| 1024 × 768 | 524 + 524 px | 502 + 502 px |
| 1440 × 900 | 732 + 732 px | 710 + 710 px |
| 1875 × 998 | 949.5 + 949.5 px | 927.5 + 927.5 px |
| 1920 × 1080 | 972 + 972 px | 950 + 950 px |
| 991 × 844 | Lateral oculto y logo sobre el formulario | Lateral oculto y logo sobre el formulario |
| 390 × 844 | Lateral oculto y logo sobre el formulario | Lateral oculto y logo sobre el formulario |

Las magnitudes de la cuadrícula difieren por los márgenes externos de cada implementación. La relación entre las columnas de escritorio es 50/50 en ambas. En las cuatro vistas de escritorio, medí el centro vertical del bloque de marca de la plantilla y los centros de marca y formulario de RUTTO. Coinciden con la mitad de la altura del viewport. En escritorio, RUTTO muestra su logo en el panel de marca. Debajo de `lg`, RUTTO y la referencia muestran el logo sobre el formulario y ocultan el lateral.

En RUTTO, el formulario y sus controles quedaron dentro de la vista y el documento y el cuerpo midieron el ancho del viewport en las seis pruebas. Cargaron el logo y el icono de Google, único proveedor visible. Repetí el envío con el botón principal y Enter, y pulsé Google con datos sintéticos. En los seis tamaños la URL permaneció igual y registré cero solicitudes, navegaciones, ventanas secundarias, errores de página o cargas fallidas.

**Dictamen T014** PASS. [390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t014-390.png) · [991 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t014-991.png) · [1024 × 768](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t014-1024.png) · [1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t014-1440.png) · [1875 × 998](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t014-1875.png) · [1920 × 1080](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t014-1920.png)

## Retest T016 · tamaño del logo

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Verifiqué en macOS ARM64 el manifiesto SHA-256 `1c8b370c09dda5151720c4d4e033ea7ba587c74f0d115c9436a8d6306e4a7f9c` y probé el build de T015 en Chromium temporal `160.0.8195.19`, servido por loopback. Comparé las cajas renderizadas del logo con las mediciones independientes de T014.

| Viewport | Logo T014 | Logo T015 | Cambio | Centro horizontal | Espacio al elemento siguiente |
| --- | ---: | ---: | ---: | ---: | ---: |
| 390 × 844 | 258 px | 310 px | +20.2 % | x=195 px | 30 px hasta la tarjeta |
| 1440 × 900 | 288 px | 336 px | +16.7 % | x=365 px | 28.8 px hasta el título |
| 1920 × 1080 | 344 px | 420 px | +22.1 % | x=485 px | 38 px hasta el título |

El logo cargó correctamente y quedó centrado sobre la tarjeta móvil y dentro del panel lateral de escritorio. No se superpuso con el texto ni con el formulario. La tarjeta de escritorio conservó dimensiones y posición. En móvil, la tarjeta conservó dimensiones y descendió 12.69 px con el logo mayor. Su borde inferior quedó en y=794.38 dentro de los 844 px del viewport.

El documento conservó el ancho disponible y todos los controles quedaron dentro de la vista en los tres tamaños. Google fue el único proveedor visible y su icono cargó. Tras introducir datos sintéticos y accionar botón, Enter y Google, la URL se conservó y el navegador registró cero solicitudes, navegaciones, ventanas secundarias, errores de página y cargas fallidas.

**Dictamen T016** PASS. [390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t016-390.png) · [1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t016-1440.png) · [1920 × 1080](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t016-1920.png)

## Retest T018 · intensidad del degradado

**Corte** 2026-12-10 · America/Mexico_City

**Acuse** Recalculé en macOS ARM64 el manifiesto SHA-256 `ca390bafedc39c3d9d2e46679da7418504a21fbf7315b213f0d060e5917c8718`. Serví el build de T017 en loopback y probé con Chromium temporal `160.0.8195.19`.

- **Ángulo y paradas.** Confirmé en el SCSS el ángulo de `120.32585050038857deg` y las paradas `#D7EDFC` (0 %), `#DEF3EF` (50 %) y `rgba(2, 132, 199, 0.38)` (100 %). Chromium serializa el ángulo como 120.326° y devuelve los tres colores. Frente a T016, las primeras dos paradas son más intensas y la última pasó de 30 % a 38 % de opacidad.
- **Continuidad.** Revisé ambas capturas de escritorio. El fondo cubre el panel de forma continua. En tres recorridos horizontales de píxeles del fondo a cada tamaño, el salto máximo entre vecinos fue de 2 niveles por canal RGB. Los recorridos se midieron ocultando temporalmente el contenido desde el navegador para conservar el fondo y las capas.
- **Legibilidad.** Comparé el color computado de cada texto con el fondo renderizado, muestreado cada 2 px en sus cajas. Los mínimos para título, descripción y beneficios fueron 5.80:1, 7.66:1 y 5.35:1 a 1440 × 900, y 5.80:1, 7.76:1 y 5.45:1 a 1920 × 1080. Las tres zonas superaron 4.5:1 en las muestras de ambos tamaños.
- **Regresión.** A 390 × 844 el lateral quedó oculto y el formulario conservó su geometría. En los tres tamaños los controles quedaron completos y sin desbordamiento. Google quedó como único proveedor. Enviar con botón, presionar Enter y pulsar Google no cambió la URL ni produjo solicitudes, ventanas, errores o cargas fallidas.

**Dictamen T018** PASS. [390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t018-390.png) · [1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t018-1440.png) · [1920 × 1080](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-t018-1920.png)
