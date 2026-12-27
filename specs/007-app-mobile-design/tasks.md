# Tasks — SPEC 07 Diseño y navegación de RUTTO Mobile

**Nivel**: L1 · UI exacta a Figma, navegación local y datos ficticios.

## Phase 1 — Preparación

- [x] T001 [P] Confirmar el inventario de capas, fuentes, tokens, assets y dimensiones de los nodos 79:2, 79:137, 79:329 y 79:429 en `specs/007-app-mobile-design/figma-inventory.md`.
- [x] T002 [P] Comparar los assets recibidos con cada slot visible y registrar nombres/dimensiones locales en `RuttoApp/Rutto/Resources/Images/`.
- [x] T003 [P] Añadir las familias tipográficas de Figma (Mulish, Instrument Sans y Source Code Pro) como recursos locales y mapearlas a MAUI en `RuttoApp/Rutto/Resources/Fonts/` y `RuttoApp/Rutto/MauiProgram.cs`.

## Phase 2 — Base visual y navegación

- [x] T004 Definir los tokens exactos de Figma, sin aproximar colores ni efectos, en `RuttoApp/Rutto/Resources/Styles/Colors.xaml`.
- [x] T005 Preparar Shell y rutas para las cuatro pantallas sin agregar chrome nativo en `RuttoApp/Rutto/AppShell.cs`.
- [x] T006 Preparar modelos y estado ficticio efímero compartido por las pantallas en `RuttoApp/Rutto/Models/DemoState.cs`.

## Phase 3 — User Story 1: Entrar al prototipo

**Criterio independiente**: AC-001, AC-002, AC-003 y AC-005 pasan para Login; captura a 390 × 884 px cotejada contra nodo 79:2.

- [x] T007 [US1] Reproducir Login con logo, fuentes, gradiente, halos, tarjeta translúcida, campos, iconos y distribución exacta en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T008 [US1] Implementar campos precargados y transición demo a RegistroJornada sin autenticación real en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T009 [US1] Cotejar captura de Login contra nodo 79:2 a 390 × 884 px y corregir diferencias de layout, estilo y assets en `handoffs/07/visual/login.png`.

## Phase 4 — User Story 2: Consultar la jornada actual

**Criterio independiente**: AC-001–AC-005 pasan para RegistroJornada; captura a 390 × 884 px cotejada contra nodo 79:137.

- [x] T010 [US2] Reproducir encabezado, barra de empresa, hero, métricas, acciones, botón decorativo y selector inferior del frame en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T011 [US2] Conectar Reportar incidencia, Jornada/Recorridos y Cerrar sesión con Shell sin alterar geometría visual en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T012 [US2] Cotejar captura de RegistroJornada contra nodo 79:137 a 390 × 894 px y corregir diferencias en `handoffs/07/visual/registro-jornada-final-390x894.png`.

## Phase 5 — User Story 3: Registrar una incidencia demo

**Criterio independiente**: AC-001–AC-005 pasan para Incidencias; captura a 390 × 884 px cotejada contra nodo 79:329.

- [x] T013 [US3] Reproducir header, categorías, selección, evidencia, micrófono decorativo y acciones de pie según Figma en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T014 [US3] Implementar selección, evidencia ficticia, registrar/cancelar y back de dispositivo sin cámara ni persistencia en `RuttoApp/Rutto/Screens/DemoPages.cs`. (PASS: selección/foto/Registrar/Cancelar y Back Android verificados en Samsung; evidencia final en DEV_REPORT.md.)
- [x] T015 [US3] Cotejar captura de Incidencias contra nodo 79:329 a 390 × 884 px y corregir diferencias en `handoffs/07/visual/incidencias.png`. (PASS: corregida y cotejada en Samsung; evidencia final en DEV_REPORT.md.)

## Phase 6 — User Story 4: Consultar jornadas registradas

**Criterio independiente**: AC-001–AC-005 pasan para JornadasRegistradas; captura a 390 × 884 px cotejada contra nodo 79:429.

- [x] T016 [US4] Reproducir encabezado, fecha, resumen, métricas, bitácora y selector inferior con iconos/estilos Figma en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T017 [US4] Conectar navegación de fechas demo y retorno entre Jornada/Recorridos sin persistencia en `RuttoApp/Rutto/Screens/DemoPages.cs`.
- [x] T018 [US4] Cotejar captura de JornadasRegistradas contra nodo 79:429 a 390 × 894 px y corregir diferencias en `handoffs/07/visual/jornadas-registradas-corrected-390x894.png`. (PASS: corregida y recapturada en Samsung; evidencia final en DEV_REPORT.md.)

## Phase 7 — Integración y entrega L1

- [x] T019 Construir el recorrido Login → Jornada → Incidencias → Jornada → Recorridos → Jornada → Login en `RuttoApp/Rutto/AppShell.cs`.
- [x] T020 Compilar `RuttoApp/Rutto/Rutto.csproj` para Android y registrar el resultado verificable en `handoffs/07/DEV_REPORT.md`.
- [x] T021 Verificar que la app no envía solicitudes ni pide permisos ni persiste datos, y registrar método/resultado en `handoffs/07/DEV_REPORT.md`.
- [x] T022 Registrar cotejo visual de cuatro frames, viewport, diferencias corregidas y estado por criterio en `handoffs/07/DEV_REPORT.md`.

## Dependencias

```text
T001–T003 → T004–T006
T004–T006 → T007–T018
US1 → US2 → US3 y US4
T007–T018 → T019–T022
```

Las tareas de inventario T001–T003 son paralelizables entre sí. Las comparaciones de cada pantalla solo pueden pasar tras implementar su respectiva pantalla.

## Estrategia de entrega

Completar primero preparación y base compartida, después cada historia en orden de navegación. Mantener las cuatro historias dentro de SPEC 07: ninguna se considera terminada hasta compilar, cotejar visualmente y registrar el resultado. El MVP incluye las cuatro pantallas; una sola no representa el alcance solicitado.






