# Tasks: Captura de coordenadas con Google Maps

**Input**: Design documents from `/specs/005-google-maps-location-picker/`

**Prerequisites**: aprobación formal del PO, `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/map-picker.md`, `quickstart.md`.

**Tests**: Se incluyen tareas de smoke y QA porque el SPEC define criterios de integración y RUTTO exige Developer smoke y QA independiente para L2.

## Phase 1: Setup y preflight

**Purpose**: Confirmar destino DEV, acceso seguro a la clave, APIs autorizadas y límites de gasto antes de iniciar consumo facturable.

- [X] T001 Confirmar aprobación formal del paquete SDD y ejecutar preflight DEV de API/DB existentes, Google Cloud `RuttoWebMaps`, Maps JavaScript API, Places API (New), billing, cuotas/alertas y referente `localhost:4200`; comprobar presencia de `#ID GOOGLEMAPS` sin imprimir su valor y registrar estado saneado en `handoffs/05/DEV_REPORT.md`. Confirmación explícita del PO sobre configuración y controles DEV registrada en `CURRENT_TASK.md`; no se alteró Cloud.

## Phase 2: Base compartida

**Purpose**: Preparar carga segura del mapa dentro del formulario existente sin alterar API/DB.

- [X] T002 Preparar configuración DEV con file replacement en `RuttoWeb/angular.json` hacia `RuttoWeb/src/environments/environment.development.ts`; crear `RuttoWeb/scripts/write-maps-local.mjs` y `prestart` en `RuttoWeb/package.json` para leer la clave desde `secrets/Credenciales.env` sin imprimirla, escribir `RuttoWeb/src/environments/maps-local.ts`, excluirla en `.gitignore` y confirmar que `environment.ts`/production no la importan; no versionar el valor.
- [X] T003 Implementar carga diferida única de Maps JavaScript API y librerías maps/places/marker, mapa con `DEMO_MAP_ID` solo DEV y estados de inicialización/limpieza de listeners en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`; cargar SDK solo desde formulario Ubicaciones y terminar loading en toda salida.

## Phase 3: User Story 1 - Buscar y anclar punto (Priority: P1) 🎯 MVP

**Goal**: Buscar una dirección, centrar el mapa, ajustar el pin y sincronizar coordenadas para guardar la Ubicación.

**Independent Test**: ADMINISTRADOR sintético abre alta/edición, selecciona sugerencia válida, ajusta pin por clic y arrastre, verifica ambos campos a seis decimales, guarda y ve los valores en el listado sin refresco manual.

- [X] T004 [US1] Integrar el buscador Places Autocomplete (New), seleccionar solo ubicación/geometría necesaria y recentrar mapa/marcador al elegir resultado en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts` y `.html`.
- [X] T005 [US1] Implementar clic en mapa, marcador arrastrable y sincronización atómica del punto con Latitud/Longitud redondeadas a seis decimales en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts` y `.html`.
- [X] T006 [US1] Mostrar el mapa, control de búsqueda, pin y estados accesibles conforme a la plantilla Angular oficial y adaptar el modal sin desbordamiento en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.html` y `.scss`.
- [X] T007 [US1] Inicializar mapa/pin con coordenadas persistidas en modo edición y verificar validación/guardado/refresh usando el contrato actual sin cambios en `RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts` ni endpoints; corregir únicamente la integración UI en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`. Smoke Developer Safari verificó coordenadas persistidas, PUT/list refresh y baja lógica; QA reporta discrepancia de render pendiente.
- [ ] T008 [US1] Ejecutar Developer smoke para búsqueda, selección, clic, arrastre, edición inicial y persistencia/list refresh; registrar build, destino, viewport y evidencia saneada en `handoffs/05/DEV_REPORT.md`.
- [ ] T009 [US1] Ejecutar QA independiente de búsqueda, selección, refino, seis decimales, edición y persistencia a 390×844 y 1440×900; registrar resultado por caso en `handoffs/05/TEST_REPORT.md` y `handoffs/05/QA_COVERAGE.md`.

## Phase 4: User Story 2 - Captura manual y continuidad ante falla (Priority: P2)

**Goal**: Completar o editar coordenadas aun si el mapa no está disponible y evitar estados sin salida.

**Independent Test**: Maps/Places bloqueado o sin resultados; ADMINISTRADOR ve error claro, puede capturar latitud y longitud válidas, guarda por el contrato actual y listado termina de cargar.

- [X] T010 [US2] Mantener campos manuales activos durante carga/falla, sincronizar pin si está disponible, validar límites/completitud y mostrar errores de búsqueda/carga sin clave ni error técnico crudo en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts` y `.html`.
- [X] T011 [US2] Aplicar estilos de carga, error, fallback y selección cancelada conforme a la plantilla y al diseño responsive en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.scss`.
- [ ] T012 [US2] Ejecutar Developer smoke de SDK bloqueado, no resultado, cancelación, valores incompletos/fuera de rango, captura manual válida y refresh tras guardar; registrar resultados saneados en `handoffs/05/DEV_REPORT.md`.
- [ ] T013 [US2] Ejecutar QA independiente de fallos y fallback, verificar que no hay carga infinita ni mutaciones para valores inválidos, en 390×844 y 1440×900; actualizar `handoffs/05/TEST_REPORT.md` y `handoffs/05/QA_COVERAGE.md`.

## Phase 5: Cierre de verificación y handoff

- [X] T014 Confirmar con diff/preflight que no hubo cambios de contrato API, esquema/SP o producción; documentar únicamente fixtures sintéticos DEV usados para pruebas y su baja lógica, compilar Angular y conciliar tareas/riesgos sin elevar QA Developer a QA Tester en `handoffs/05/CURRENT_TASK.md` y `handoffs/05/DEV_REPORT.md`. Conciliación terminada; ver tabla global y riesgo aceptado por PO.
- [X] T015 Registrar decisión del PO y cierre formal. El PO ordenó cerrar aceptando QA L2 parcial; los dictámenes Tester permanecen PARTIAL y no se marcan QA_PASSED. Ver `handoffs/05/CURRENT_TASK.md`.

## Dependencies & Execution Order

- T001 requiere aprobación del PO y es gate para cualquier carga facturable. Si la configuración no corresponde a DEV o necesita cambios de Cloud, detener consumo y solicitar decisión.
- T002 y T003 son base; T002 depende del preflight T001 y T003 usa la configuración local establecida por T002.
- T004–T007 modifican el mismo componente/formulario y deben ejecutarse en secuencia para evitar conflictos. Ninguna tarea cambia el contrato CRUD ni el esquema.
- T008 requiere T002–T007; T009 requiere smoke Developer y una candidata identificada.
- T010–T011 se serializan después de T006 porque usan los mismos archivos de formulario; T012 requiere T010–T011; T013 requiere resultados Developer.
- T014 concilia resultados y riesgos; T015 solo permite `CLOSED` con orden expresa del PO. Si el PO acepta cerrar con QA parcial, registrar la excepción y conservar los dictámenes reales sin marcarlos QA_PASSED.

## Parallel Opportunities

- No hay tareas de código paralelas seguras en la base: T002 y T003 tienen dependencia explícita y T004–T007 comparten el componente.
- Las tareas T004–T007 y T010–T011 son seriales porque comparten `locations-routes.component.ts`, `.html` y `.scss`.
- Smoke de Developer y QA de Tester son roles separados y secuenciales: QA Tester necesita candidata/evidencia Developer, sin heredar sus resultados.

## Implementation Strategy

### MVP

1. Completar T001–T003.
2. Completar US1 (T004–T009): búsqueda, anclaje y persistencia verificable.
3. Completar US2 (T010–T013) antes de declarar lista la integración, porque fallback y errores son requisito de continuidad.
4. Conciliar T014; preparar cierre solo después del gate Tester y decisión PO.

## Task Format Validation

Todas las tareas usan checkbox, ID secuencial, etiqueta de historia en tareas de historia y archivo/ruta destino explícitos. No se incluye `[P]` donde hay dependencia o archivos compartidos.
