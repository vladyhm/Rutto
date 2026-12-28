# SPEC 07 — Diseño y navegación de RUTTO Mobile

**Estado**: `CLOSED` — cierre autorizado expresamente por el PO el 2026-12-23. Alcance visual ratificado el 2026-12-22.  
**Nivel**: L1 — presentación y navegación local con datos ficticios.  
**Proyecto**: `RuttoApp/Rutto/` (.NET MAUI).  
**Autoridad visual**: los cuatro frames Figma enlazados abajo. No modificar colores, transparencias, degradados, tipografía, orden, alineación, espaciado, proporciones, tamaños ni acomodo. La reproducción debe seguir los frames, sin reinterpretación estética.

## Referencias de diseño

- [Login — nodo 79:2](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Rutto?node-id=79-2)
- [RegistroJornada — nodo 79:137](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Rutto?node-id=79-137)
- [Incidencias — nodo 79:329](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Rutto?node-id=79-329)
- [JornadasRegistradas — nodo 79:429](https://www.figma.com/design/8cOMtqawScSgSoDdAu2Vze/Rutto?node-id=79-429)

## Objetivo

Implementar un prototipo MAUI navegable que reproduzca fielmente las cuatro pantallas de Figma. Solo se sustituyen valores de contenido por datos ficticios permitidos; no se rediseñan controles ni se omiten decoraciones visuales.

## Alcance

- Las cuatro pantallas indicadas y su composición visual exacta, incluidos fondos, desenfoques/halos, overlays, opacidades, bordes, sombras, iconos, gradientes, textos, tamaños y posiciones relativos.
- Conservar la jerarquía y el orden visual de cada frame en un viewport de 390 × 884 px; al cambiar tamaño, conservar orden, alineación y relación entre elementos, sin reordenar ni rediseñar.
- Usar los recursos estáticos y fuentes que aparecen en Figma, guardados localmente en el proyecto. No usar URLs temporales como recursos de ejecución ni sustituir iconografía por emoji o símbolos de texto.
- Datos ficticios: Juan Pérez, operador 025, unidad TR-025 y Empresa Demo. Campos de Login precargados con 025 y 1234.
- Navegación local mínima descrita abajo. Figma no tiene interacciones de prototipo (0/0 en cada nodo); estas transiciones son funcionales y no autorizan cambios visuales.
- Cotejar cada pantalla con su captura de Figma en el viewport señalado y corregir toda diferencia visible antes de declarar verificación visual.

## Fuera de alcance

- API, red, autenticación real, backend, sincronización efectiva, persistencia o información real.
- Abrir cámara, micrófono, ubicación o archivos del dispositivo; solicitar permisos del sistema.
- Alterar el diseño, introducir componentes visuales ajenos a los frames o cambiar tokens para aproximarlos a preferencias de implementación.

## Navegación y comportamiento demo

1. Login → RegistroJornada al tocar Entrar con los datos demo.
2. RegistroJornada → Incidencias al tocar Reportar incidencia.
3. Incidencias → RegistroJornada por volver/Atrás o Cancelar. Registrar incrementa el contador ficticio de incidencia y vuelve.
4. Jornada/Recorridos cambia entre RegistroJornada y JornadasRegistradas.
5. Cerrar sesión vuelve a Login.
6. Seleccionar una categoría o cambiar la indicación de evidencia solo altera el estado demo que el frame ya muestra; no dispara servicios del dispositivo.

## Historias de usuario

- **US1 — Entrar al prototipo**: como operador de demostración, quiero ver Login idéntico al diseño y entrar con los valores ficticios precargados para abrir la jornada sin autenticación real. Aceptación: AC-001–AC-003 y AC-005.
- **US2 — Consultar la jornada actual**: como operador demo, quiero ver mi jornada y navegar a sus acciones o recorridos manteniendo el diseño de Figma. Aceptación: AC-001–AC-005.
- **US3 — Registrar una incidencia demo**: como operador demo, quiero seleccionar y registrar/cancelar una incidencia de muestra sin activar sensores ni guardar datos. Aceptación: AC-001–AC-005.
- **US4 — Consultar jornadas registradas**: como operador demo, quiero consultar el resumen y bitácora ficticios y volver a la jornada actual. Aceptación: AC-001–AC-005.

## Requisitos funcionales y visuales

- **FR-001 Login**: identidad y logo RUTTO, título, dos campos con iconos y valores demo, botón con su gradiente, tarjeta translúcida y distintivo inferior. Preservar el fondo oscuro con gradiente vertical, halos difuminados y sus colores/posiciones del frame.
- **FR-002 RegistroJornada**: encabezado, unidad/estado, empresa, tarjeta hero, jornada/tiempo, métricas, acciones de ruta, botón de micrófono decorativo y selector inferior. Preservar superficies, gradiente de tarjeta, colores por estado, bordes, sombras, dimensiones y acomodo del frame.
- **FR-003 Incidencias**: encabezado, cinco categorías, estado seleccionado inicial, evidencia opcional y acciones inferiores Registrar/Cancelar. Preservar fondo lavanda, jerarquía, colores de categoría, borde de selección, iconos, espaciado y ubicación del micrófono decorativo.
- **FR-004 JornadasRegistradas**: encabezado, sincronización demo, navegación de fecha, tarjeta resumen con métricas, bitácora de cuatro eventos y selector inferior. Preservar gradientes, línea/indicadores de la bitácora, colores, tamaños y acomodo del frame.
- **FR-005** Navegar mediante los controles descritos sin que el enrutamiento cambie estilo o ubicación de los elementos.
- **FR-006** Los datos de muestra y contadores se mantienen solo en memoria; registrar incidencia incrementa el contador en la jornada actual.
- **FR-007** No enviar solicitudes de red ni escribir datos en almacenamiento persistente.
- **FR-008** Los cuatro frames y sus assets disponibles en la respuesta de Figma son la referencia para verificar; medidas, colores y efectos provienen de Figma y no de aproximaciones visuales locales.

## Criterios de aceptación

- **AC-001** En 390 × 884 px, cada pantalla coincide con su frame en los elementos visibles: contenido, orden, alineación, escala, tipografía, color, transparencia, gradiente, blur, sombra, radios, espaciado e iconos. No se acepta “parecido” como sustituto de cotejo.
- **AC-002** Logo, imágenes, iconos y tipografías de Figma se resuelven desde recursos locales y aparecen en el mismo slot, orientación y proporción del diseño.
- **AC-003** Cada ruta de navegación indicada funciona, incluido el botón Atrás del dispositivo desde Incidencias.
- **AC-004** Selección de categoría y registrar/cancelar muestran el flujo demo definido; el registro incrementa el contador sin persistencia.
- **AC-005** El prototipo puede recorrerse sin API, cuenta real, red ni permisos del dispositivo.
- **AC-006** La verificación visual de las cuatro pantallas queda registrada, identificando referencia, viewport y cualquier diferencia encontrada; solo pasa cuando no hay diferencias visuales pendientes.

## Datos demo

Juan Pérez · operador 025 · unidad TR-025 · Empresa Demo · inicio 08:00 a. m. · tiempo de jornada de muestra 04:12:35 · métricas iniciales cero. Registro histórico ficticio: jornada finalizada 08 h 16 min, pausas 45 min, espera 1 h 10 min e incidencias 1, con eventos 08:00, 12:00, 02:05 p. m. y 04:16 p. m. El contenido concreto se conserva conforme al frame; estos valores no describen personas ni eventos reales.


## Cierre

Cerrada por autorización expresa del PO el 2026-12-23. T001–T022 PASS según handoffs/07/CURRENT_TASK.md y handoffs/07/DEV_REPORT.md; verificación final de iconografía en handoffs/07/visual/menu-icons-register.png y handoffs/07/visual/menu-icons-history.png.
