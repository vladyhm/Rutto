# Tareas · SPEC 02 · Diseño del login

## Preparación

- [x] T001 [US1] Inicializa `RuttoWeb` desde la plantilla aprobada de `/Volumes/Proyectos/Plantilla/angular`, copiando los archivos base requeridos y excluyendo artefactos generados como `node_modules`, `dist` y cachés.
- [x] T002 [US1] Integra `Imagenes/Rutto.png` como logo del login y conserva el icono Google existente en `RuttoWeb/public/assets`.

## US1 · Diseñar la pantalla de login

Prueba independiente: ejecutar RuttoWeb y cotejar el login con la plantilla y el nodo aprobado de Figma en 390 px y 1440 px.

- [x] T003 [US1] Adapta el componente y los estilos existentes de `login-cover` a FR-001, FR-002, FR-004 y FR-006, conservando su estructura y assets autorizados en `RuttoWeb/src/app/features/auth/cover/login/`.
- [x] T004 [US1] Retira Facebook, Apple y enlaces a otros flujos según FR-003 y deja los controles sin navegación ni solicitudes según FR-005 en el componente existente de `RuttoWeb/src/app/features/auth/cover/login/`.
- [x] T005 [US1] Verifica SC-001–SC-004 en 390 px y 1440 px, ejecuta pruebas y build con scripts de plantilla en `RuttoWeb/` y registra resultados en `handoffs/02/DEV_REPORT.md`.
- [x] T006 [US1] Realiza QA independiente para SC-001–SC-004 a 390 px y 1440 px, coteja plantilla, paleta, logo y proveedores sociales, comprueba que los controles no navegan, y registra resultados en `handoffs/02/TEST_REPORT.md` y `handoffs/02/QA_COVERAGE.md`.

## Dependencias

T001 y T002 son prerrequisitos. T003 y T004 modifican el mismo componente y se ejecutan en orden. T005 sigue a T003–T004 y T006 sigue a la candidata de Developer. Coordinator concilia el resultado y mantiene el cierre formal del SPEC.

## Corrección posterior al cierre

- [x] T007 [US1] Ajusta la composición del panel izquierdo al nodo Figma aprobado: logo, texto sin recuadro, tipografía Inter, espaciado, beneficios y degradado con ángulo/paradas exactos; registra build y huella de candidata en handoffs/02/DEV_REPORT.md.
- [x] T008 [US1] Repite QA visual independiente de T007 en 390 × 844 y 1440 × 900, coteja tipo de letra, acomodo, logo, panel y degradado con Figma; actualiza handoffs/02/TEST_REPORT.md y handoffs/02/QA_COVERAGE.md.
- [x] T009 [US1] Ajusta la posición horizontal del logo, la distribución vertical y los tamaños tipográficos del panel según el frame Figma 22:6; elimina el anclaje artificial de beneficios al borde inferior y registra build/hash en handoffs/02/DEV_REPORT.md.
- [x] T010 [US1] Retesta de forma independiente la posición del logo, el aire vertical y los tamaños tipográficos, además de repetir regresión visual e interacciones en 390 × 844 y 1440 × 900; actualiza handoffs/02/TEST_REPORT.md y handoffs/02/QA_COVERAGE.md.
- [x] T011 [US1] Ajusta escala y alineación del login para escritorio amplio (1440 × 900 y 1920 × 1080), manteniendo el layout de plantilla, Figma y comportamiento sin navegación; registra build, capturas y hash en handoffs/02/DEV_REPORT.md.
- [x] T012 [US1] Retesta visualmente escritorio amplio y móvil, verifica legibilidad, alineación, desbordamiento y controles inertes; actualiza handoffs/02/TEST_REPORT.md y handoffs/02/QA_COVERAGE.md.
- [x] T013 [US1] Alinea el comportamiento responsive del login con la plantilla aprobada: panel centrado en desktop, oculto bajo lg y logo sobre el formulario móvil; registra build, hash y capturas en handoffs/02/DEV_REPORT.md.
- [x] T014 [US1] Retesta comportamiento responsive contra la plantilla en escritorio y móvil; verifica visibilidad/centrado, formulario, overflow e interacciones inertes y actualiza los reportes independientes.
- [x] T015 [US1] Aumenta moderadamente el logo en desktop y móvil sin perder centrado ni responsive; registra build/hash en handoffs/02/DEV_REPORT.md.
- [x] T016 [US1] Verifica independientemente tamaño, centrado y ausencia de overflow del logo a 390 × 844 y escritorio; actualiza los reportes QA.
- [x] T017 [US1] Aumenta ligeramente la intensidad de las tres paradas del degradado izquierdo sin alterar el ángulo ni otros colores; registra build y hash en handoffs/02/DEV_REPORT.md.
- [x] T018 [US1] Verifica independientemente el degradado actualizado en desktop y móvil, cuidando continuidad y legibilidad; actualiza TEST_REPORT y QA_COVERAGE.
