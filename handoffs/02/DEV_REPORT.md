# Informe técnico · SPEC 02

**Responsable** Developer de Tribu 01

**Fecha** 2026-12-10, America/Mexico_City

**Resultado** T001–T005 completadas. Developer verificó la compilación de producción, las tres pruebas de Karma y la ejecución del login en Chromium a 390 × 844 y 1440 × 900.

## Candidata

RuttoWeb deriva de `login-cover` de la plantilla Angular aprobada. Se conservó la composición con la columna lateral de escritorio, el formulario centrado, la tarjeta y el logo encima de la tarjeta. El lateral tiene los mismos controles de visibilidad de Bootstrap que la plantilla. El formulario cancela el envío nativo y Google es un botón sin acción. La ruta raíz presenta la única pantalla dentro del alcance. La configuración de la aplicación ya no registra cliente HTTP ni módulos ajenos a esta pantalla.

Se conservan como archivos públicos el logo de `Imagenes/Rutto.png` y el icono Google original, ambos verificados byte por byte contra su origen. Los assets de otras pantallas se apartaron sin modificar la plantilla. La configuración de Karma usa las mismas hojas reales que la compilación. Se retiraron del CSS copiado las referencias a imágenes de pantallas que el login no usa.

Huella de candidata `4877ccd896e3b8b6a4d81af4d357918eb8ed6e2b11dd840197162226c68527e9`. SHA-256 del manifiesto ordenado de SHA-256 de los archivos en `src`, `public`, `angular.json`, `package.json`, `package-lock.json` y los tres `tsconfig`.

## Evidencia

| Criterio | Resultado técnico | Comprobación |
| --- | --- | --- |
| SC-001 | Verificado | Estructura cotejada con el cover Angular y paleta con el SPEC. En navegador se comprobaron el panel lateral, el formulario, el logo y los degradados computados. |
| SC-002 | Verificado | En ambos tamaños cargaron el logo y el icono original de Google, único proveedor visible. |
| SC-003 | Verificado | Los anchos de `innerWidth`, documento y cuerpo coincidieron en 390 y 1440 px. El formulario quedó completo dentro de ambos tamaños y el lateral se ocultó en móvil. |
| SC-004 | Verificado | Con datos sintéticos, el botón principal, Enter y Google conservaron la URL y registraron cero solicitudes y ventanas secundarias a ambos tamaños. Karma confirmó la cancelación del envío. |

## Compilación y pruebas

macOS arm64, Node v24.23.0, npm 11.21.3, Angular CLI 22.1.3. Coordinator instaló las dependencias del lockfile en una ruta temporal de macOS. `RuttoWeb/node_modules` apunta a esa instalación. Se verificó que el lockfile v3 coincida con el manifiesto en nombre, 46 dependencias y 23 dependencias de desarrollo. La instalación coincide con el lockfile en las rutas revisadas de `minimatch` y `brace-expansion`. El override general fija `brace-expansion ^5.1.4`. Las seis rutas de `minimatch 3.1.5` conservan `brace-expansion 1.1.22` con el override compatible. El subárbol empaquetado de la dependencia `npm` conserva su propia versión 5.0.7 según el lockfile.

| Comando | Resultado | Evidencia |
| --- | --- | --- |
| `CI=true npm run build -- --no-progress` | 0 | Compilación de producción exitosa, salida en `RuttoWeb/dist/angular`. Se generaron el bundle inicial de 1.06 MB y el chunk del login de 6.00 kB. |
| `CI=true npm test -- --watch=false --browsers=ChromeHeadless --no-progress` | 1 | Angular generó el bundle de pruebas, incluido el spec del login. Karma no pudo abrir el puerto 9876 en el sandbox (`listen EPERM`), por lo que no ejecutó las pruebas. Para ejecutarlas también se requiere ChromeHeadless disponible en el entorno. |
| `CI=true npm run build` | 0 | Repetición exitosa con el comando oficial. La salida conservó el bundle inicial de 1.06 MB y el chunk del login de 6.00 kB. |
| `CI=true CHROME_BIN=<Chromium temporal> npm test -- --watch=false --browsers=ChromeHeadless` | 0 | Karma 6.4.4 inició en localhost:9876 con acceso autorizado y Chromium 160.0.8195.19. Resultado `TOTAL: 3 SUCCESS`. |
| Verificación técnica del build con Playwright y servidor en loopback | 0 | Developer comprobó ambos tamaños, degradados visibles, carga de imágenes, desbordamiento e interacciones inertes. |

`CI=true` desactiva la caché persistente local de Angular y evita el SIGABRT de LMDB observado al compilar en el sandbox de macOS. Se aplicó la variable al comando, sin cambiar la configuración de Angular. [Incidente Codex #27218](https://github.com/openai/codex/issues/27218).

Los primeros comandos, antes de disponer de las dependencias de macOS, devolvieron código 127 con `ng: command not found`. El reintento resolvió los bloqueos de build y navegador. El dictamen independiente está en el [informe de Tester](TEST_REPORT.md).

## Corrección visual del panel izquierdo

El PO pidió ajustar el acomodo y la tipografía al nodo de Figma. Se retiró el overlay con borde de la plantilla. El panel de escritorio lleva el logo arriba, texto alineado a la izquierda y los tres beneficios al pie. En móvil, el logo sigue sobre el formulario. El formulario conserva sus acciones visuales.

Se aplicó Inter a la pantalla. En el panel se ajustaron el padding a 48 × 32 px, la separación exterior a 15 px y la separación de título y descripción a 16 px. Los beneficios usan Inter Regular de 13 px con interlineado de 19.5 px, filas separadas por 8 px, iconos de 20 px y separador con 17 px de padding superior. Los dos overlays del diseño tienen 256 × 256 px, blur de 64 px y los colores y posiciones de los nodos 22:7 y 22:8. Se mantuvo el degradado de 120.32585050038857 grados. [Referencia visual en Figma](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Sin-t%C3%ADtulo?node-id=22-2).

`CI=true npm run build -- --no-progress` terminó con código 0. Huella de la candidata corregida con el mismo método de manifiesto `ce80713b70f6dc9f30f40421cd048569af3c0d689a05f32a428bf1ee60424075`. El Chromium temporal ya no estaba presente durante este ajuste. La carga efectiva de Inter y la apariencia de esta candidata se verificarán en el retest de navegador.

| Archivo | SHA-256 |
| --- | --- |
| `login.component.html` | `4069aa394625c5e25507249353e0cb80fc84d454057746b764f332eef9870161` |
| `login.component.scss` | `2c3a793c3c39f3e9f1eb46e14dbbb20e69a171676ed12568030d4cb90d1656b9` |

## Ajuste de posición, espaciado y escala · T009

Se centró el logo y se ubicaron el texto, los beneficios y el separador inferior en el flujo del panel. Los beneficios conservan su separación interna y dejan aire inferior sin anclarse al borde. Se eliminó el margen horizontal negativo de la fila exterior para que el contenedor no recorte el fondo del panel.

Cotejé la captura de Chromium con el nodo Figma a 420 × 717 px, ancho y alto de la referencia. Medí un logo de 258 × 127 px centrado en x=81 y con y=48. El título, la descripción y el comienzo de los beneficios quedaron en y=190, y=267 e y=454, respectivamente. El separador final mide 17 px y quedan 83 px hasta el borde inferior. El título se parte después de «en» y la descripción después de «con», igual que en Figma. La tipografía computada de Chromium fue Inter, con título 24/30 px a peso 700, descripción 14/21 px a 400 y beneficios 13/19.5 px a 400. Esos tamaños se conservaron tras el cotejo a escala igual. [Nodo del panel izquierdo](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Sin-t%C3%ADtulo?node-id=22-6).

`CI=true npm run build -- --no-progress` y el chequeo de Chromium terminaron con código 0. A 390 × 844 se confirmó el logo sobre el formulario, el lateral oculto y un ancho de documento de 390 px. El retest independiente de esta candidata queda pendiente.

| Evidencia | SHA-256 |
| --- | --- |
| Manifiesto de candidata | `3377521e2fbc8bab59c00908422470599c8a429b2b1d81446869738d5b42113c` |
| `login.component.html` | `87c052971ed6ab3ccd975812e51600360dbd269053a53e61877247e2f74ede25` |
| `login.component.scss` | `c08cdca52d22071746f6f3febb2c18716f3ac2245141df43a7050312279dd38d` |

## Legibilidad en escritorio amplio · T011

Desde 1440 px, el login usa la proporción de Figma de 5/12 para la marca y 7/12 para el formulario. Se centró el conjunto de marca en el panel, con un ancho máximo de 408 a 490 px que comparten título, descripción y beneficios. El logo queda centrado sobre ese conjunto y los textos parten del mismo eje izquierdo. Los tamaños y separaciones aumentan con `clamp()`, sin alturas mínimas que separen artificialmente el contenido del panel. El formulario conserva sus componentes y recibe encabezado, texto, campos y botón de mayor tamaño.

| Viewport | Ancho del bloque de marca | Título / descripción / beneficios | Encabezado / controles del formulario |
| --- | ---: | --- | --- |
| 1440 × 900 | 408 px | 31.68 / 17 / 15 px | 28 / 15 px |
| 1875 × 998 | 490 px | 38 / 20 / 17.25 px | 33.75 / 16.875 px |
| 1920 × 1080 | 490 px | 38 / 20 / 17.66 px | 34 / 17 px |

Comparé las capturas antes y después en Chromium. El bloque pasó de 646 a 408 px a 1440 y de 886 a 490 px a 1920, con una jerarquía distinta entre título y cuerpo y sin el espacio vacío que separaba la descripción de los beneficios. [1440 antes](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-antes-1440.png) · [1440 después](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-despues-1440.png) · [1875 después](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-despues-1875.png) · [1920 antes](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-antes-1920.png) · [1920 después](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-despues-1920.png).

`CI=true npm run build -- --no-progress` y la verificación Chromium terminaron con código 0. En los tres tamaños de escritorio y a 390 × 844 se midió un ancho de documento igual al viewport. Se conservaron las medidas y la composición móvil. Tras introducir datos sintéticos, el botón principal, Enter y Google conservaron la URL y no hubo solicitudes ni ventanas nuevas durante la interacción. QA independiente pendiente.

| Evidencia | SHA-256 |
| --- | --- |
| Manifiesto de candidata | `cc99ef410313f2c9bc499c09327172900dc53f20bef4a28b1acb325a0963dd7f` |
| `login.component.html` | `3bc35559430195640af73ba357ea7d7f78b33152225440e726fedaa7a35e80dd` |
| `login.component.scss` | `f2f0c0da68bacd918ae45c20ebf993bf75cbe80a2362b7ead42c3f75595ccfe8` |

## Comportamiento de la plantilla login-cover

La referencia local devolvió HTTP 200 en la comprobación con acceso de loopback. Inspeccioné su HTML y medí la vista en Chromium. A partir de `lg` presenta dos mitades iguales y el bloque de marca centrado verticalmente. Debajo de `lg` oculta el lateral y el logo del formulario sigue visible. RUTTO recupera la cuadrícula 50/50 y centra ambas composiciones. Conserva el bloque de marca acotado a 490 px, la tipografía fluida de escritorio amplio y la identidad acordada. En escritorio, el logo RUTTO se muestra en el panel de marca y en móvil se muestra sobre el formulario. [login-cover local](http://localhost:4301/login-cover).

| Viewport | Mitades de escritorio en RUTTO | Panel y formulario |
| --- | --- | --- |
| 1024 × 768 | 502 + 502 px | Marca y formulario centrados verticalmente |
| 1440 × 900 | 710 + 710 px | Marca acotada a 408 px y formulario centrado |
| 1875 × 998 | 927.5 + 927.5 px | Marca acotada a 490 px y formulario centrado |
| 1920 × 1080 | 950 + 950 px | Marca acotada a 490 px y formulario centrado |
| 991 × 844 y 390 × 844 | Una columna visible | Panel oculto y logo visible sobre el formulario |

`CI=true npm run build -- --no-progress` y la verificación Chromium finalizaron con código 0. Verifiqué la ausencia de desbordamiento horizontal, navegación, solicitudes y ventanas nuevas durante las acciones de login en los seis tamaños. [1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-plantilla-1440.png) · [1875 × 998](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-plantilla-1875.png) · [1920 × 1080](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-plantilla-1920.png).

| Evidencia | SHA-256 |
| --- | --- |
| Manifiesto de candidata | `9656e3e24c8089852127b9cd55ee747f4f70cd383c58360241702c1036357ddb` |
| `login.component.html` | `b0201acb17faa651ad25dab6824e40336ed0fb9e52aacd8acdbdd52b6062a6d8` |
| `login.component.scss` | `d9c3c304df3b9638fdc60cbdf268cc29a74d3bb66372ba16c54e25223f1288ce` |

## Aumento de tamaño del logo · T015

El logo conserva su proporción y centrado. El ancho base es de hasta 310 px y, a partir de 1440 px, escala con `clamp(336px, 23vw, 420px)`. En móvil el logo puede usar parte del margen lateral del formulario para llegar a 310 px sin modificar el ancho de los campos.

| Viewport | Ancho anterior | Ancho final |
| --- | ---: | ---: |
| 390 × 844 | 258 px | 310 px |
| 1440 × 900 | 288 px | 336 px |
| 1920 × 1080 | 344 px | 420 px |

`CI=true npm run build -- --no-progress` y el chequeo de Chromium terminaron con código 0. El logo queda centrado en el panel de escritorio y sobre el formulario móvil, sin superposición ni desbordamiento horizontal. El formulario de escritorio conservó su geometría. El botón, Enter y Google no cambiaron la URL ni emitieron solicitudes o ventanas. [Móvil](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-logo-390.png) · [Escritorio 1440](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-logo-1440.png) · [Escritorio 1920](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-logo-1920.png).

| Evidencia | SHA-256 |
| --- | --- |
| Manifiesto de candidata | `1c8b370c09dda5151720c4d4e033ea7ba587c74f0d115c9436a8d6306e4a7f9c` |
| `login.component.html` | `c634c733215ca802bcb17167c3913fd765e6c76a29063acf33a0f3afba62e7ab` |
| `login.component.scss` | `f343ff4a1b3f998ed38bc324cf7a4cb3155b90c8632ccfd61fd77b898dcbb691` |

## Ajuste de intensidad del degradado

A solicitud del PO se ajustaron únicamente las tres paradas del fondo del panel izquierdo. La nueva secuencia es `#d7edfc` en 0 %, `#def3ef` en 50 % y `rgba(2, 132, 199, 0.38)` en 100 %. Se conservó el ángulo de 120.32585050038857 grados.

`CI=true npm run build -- --no-progress` y la comprobación Chromium terminaron con código 0. Chromium confirmó las tres paradas computadas en 1440 × 900 y 1920 × 1080. A 390 × 844 se confirmó que el lateral permanece oculto y que el logo sigue centrado sobre el formulario. Los tres tamaños conservaron el ancho de documento y la interacción inerte. [Móvil](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-gradiente-390.png) · [Escritorio 1440](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-gradiente-1440.png) · [Escritorio 1920](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec02-wide-gradiente-1920.png).

| Evidencia | SHA-256 |
| --- | --- |
| Manifiesto de candidata | `ca390bafedc39c3d9d2e46679da7418504a21fbf7315b213f0d060e5917c8718` |
| `login.component.scss` | `d9393f5e3e2b08a94160583c4190749435aef3a8463d44f9a966bf7fe755cb57` |
