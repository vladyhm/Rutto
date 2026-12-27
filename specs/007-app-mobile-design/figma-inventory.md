# Inventario visual Figma — SPEC 07

**Fuente**: design context/capturas de Figma leídos el 2026-12-22. Las URLs de assets devueltas son temporales y no deben usarse en runtime.  
**Viewport de referencia**: Login 390 × 884 px; RegistroJornada 390 × 894 px; Incidencias 390 × 884 px; verificar dimensiones por nodo antes de cada cotejo.
**Estado**: inventario de nodos y recursos; falta cotejar cada recurso con los nombres y slots locales (T002).

| Pantalla / nodo | Estructura visible en orden | Assets vectoriales que entrega Figma | Familias tipográficas observadas |
|---|---|---:|---|
| Login / 79:2 | Fondo vertical oscuro con 3 halos difuminados; grupo centrado de logo/título/subtítulo; tarjeta de vidrio con operador, PIN y CTA; distintivo inferior | 4 SVG + logo PNG | Mulish ExtraBold; Instrument Sans Medium/SemiBold; Source Code Pro SemiBold |
| RegistroJornada / 79:137 | Header con saludo/cierre; barra empresa; hero de jornada activa y 3 métricas; lista de tres acciones; micrófono flotante; navegación inferior | 11 SVG | Mulish Bold; Instrument Sans SemiBold; Source Code Pro SemiBold |
| Incidencias / 79:329 | Header con volver/título; lista de 5 categorías; sección de foto con botón y miniatura; micrófono flotante; footer anclado con Registrar/Cancelar | 14 SVG | Mulish Bold; Instrument Sans SemiBold |
| JornadasRegistradas / 79:429 | Header/resumen y badge sincronizado; selector de fechas; hero de jornada finalizada y 3 métricas; bitácora vertical de 4 eventos; navegación inferior | 14 SVG | Mulish Bold; Instrument Sans SemiBold; Source Code Pro SemiBold |

## Tokens y efectos confirmados en contexto

- Fondo y acentos: `#451868`, `#141219`, `#44299E`, `#8C54FB`, `#62CAE5`.
- Superficies/texto: `#FFFFFF`, `#1C1B22`, `#484553`, `#F7F1FC`, borde `#CAC4D5`.
- Estados/categorías: `#15803D`, `#FF5D5D`, `#FFDAD6`, `#FEF3C7`, `#E6DEFF`, `#F1ECF6`, `#DCFCE7`.
- Login especifica gradiente de fondo `#451868` → `#141219`, blur 64 px en halos, tarjeta con fondo blanco 10%, borde blanco 25% y backdrop blur 24 px; CTA con paradas `#451868`, `#44299E`, `#8C54FB`, `#62CAE5`.
- Registro e histórico usan tarjetas hero color ciruela/violeta con métricas translúcidas; los vectores de cada frame deben preservarse en su slot y proporción originales.
- Incidencias usa superficie lavanda, tintes distintos por categoría, borde púrpura para la opción inicial y footer inferior anclado.

## Interacciones Figma

El análisis de prototipo devuelve **0 interacciones en cada nodo** (79:2, 79:137, 79:329 y 79:429). La navegación del prototipo proviene exclusivamente de las decisiones funcionales del SPEC; no altera la referencia visual.

## Inventario local por contrastar

Los recursos MAUI están bajo `RuttoApp/Rutto/Resources/Images/`: 42 SVG locales no vacíos (cada archivo conserva `width` y `height` propios) más `rutto_logo_figma.png` (10 554 bytes). El app referencia estos nombres locales:

| Pantalla | Recurso local / slot | Evidencia y brecha actual |
|---|---|---|
| Login | `rutto_logo_figma.png` (120 × 110.77 en layout); `login_operator.svg` (24 × 24); `login_pin.svg` (24 × 24); `login_enter.svg` (16 × 16); `login_offline.svg` (capa offline del nodo) | Los cuatro iconos y logo tienen callsite; el distintivo offline ya usa el vector exacto de Figma. |
| RegistroJornada | `jornada_logout.svg` (22 × 22), `jornada_company.svg` (20 × 20), `jornada_active.svg` (16 × 16), `jornada_pause.svg` (24 × 24), `jornada_wait.svg` (24 × 24), `jornada_incident.svg` (24 × 24), `jornada_mic.svg` (28 × 28), `jornada_tab.svg` (20 × 20), `history_route_tab.svg` (20 × 20) | Tienen callsites. `jornada_next.svg`, `jornada_route.svg` y `jornada_history_tab.svg` no tienen callsite; cotejar iconos/slots restantes en T010. |
| Incidencias | `incident_back.svg` (22 × 22); categorías `incident_mechanical.svg`, `incident_accident.svg` (22 × 22), `incident_traffic.svg` (24 × 24), `incident_customer.svg`, `incident_other.svg` (22 × 22); `incident_photo.svg` (24 × 24); `incident_mic.svg` (28 × 28); `incident_heading.svg` (18 × 18), `incident_photo_check.svg` (28 × 28), `incident_radio_selected.svg` (24 × 24), `incident_register.svg` (14 × 14) | Recursos con callsites revisados. `incident_camera.svg` (22 × 22) contiene el icono de tres puntos y no corresponde a la ranura de cámara; `incident_cancel.svg` (24 × 24) contiene el check circular y se conserva como recurso no usado porque Cancelar no lleva icono en Figma. `incident_photo.svg` representa la cámara y se usa en «Tomar foto». |
| JornadasRegistradas | `history_synced.svg` (16 × 16), `history_prev.svg`/`history_next.svg` (22 × 22), `history_finished.svg` (18 × 18), `history_event_end.svg`, `history_event_pause.svg`, `history_event_start.svg`, `history_event_traffic.svg` (18 × 18) | Tienen callsites. Sin callsite actual: `history_calendar.svg` y `history_calendar_chevron.svg` (18 × 18), `history_tab.svg` (18 × 18), `history_truck.svg` (26 × 26). El selector de fecha, el icono de vehículo y el tab histórico requieren cotejo/asignación en T016. |

El proyecto ya tenía solo `OpenSans-Regular.ttf` y `OpenSans-Semibold.ttf`. T003 agregó a `Resources/Fonts/` `Mulish-Variable.ttf` (211 988 bytes), `InstrumentSans-Variable.ttf` (194 336 bytes) y `SourceCodePro-Variable.ttf` (212 340 bytes), junto a sus tres licencias SIL OFL. `MauiProgram.cs` los registra como `Mulish`, `InstrumentSans` y `SourceCodePro`; las pantallas aún deben migrar sus callsites desde Open Sans en T007–T018.

