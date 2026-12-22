# Feature Specification: Operación en curso — Viajes, Jornadas y Eventos

**Feature Branch**: `006-operacion-en-curso`  
**Created**: 2026-12-16  
**Status**: IN_DEVELOPMENT  
**Input**: Añadir al menú Operación en Curso las pantallas Programación de Viajes y Jornadas y Eventos. Programación permite seleccionar y soltar recursos para armar y confirmar un viaje, tomando el patrón de interacción de la página appointment-kanban; al guardar una Ruta se calculan y conservan distancia/duración por carretera con Google Routes. Jornadas y Eventos es solo de consulta. La plantilla Angular existente define presentación y colores; Figma aporta textos y ejemplos de datos.

## User Scenarios & Testing

### User Story 1 — Armar y confirmar viaje (Priority: P1)

Como usuario autorizado de la operación, quiero seleccionar un operador, una ruta y una unidad disponible, soltarlos en el bloque de armado y revisar horario y duración antes de confirmar el viaje.

**Why this priority**: Es la tarea principal del menú y genera el viaje que luego se consulta en el seguimiento de Jornadas y Eventos.

**Independent Test**: Con registros sintéticos de la compañía, filtrar o seleccionar recursos, completar el bloque, verificar la validación de disponibilidad y confirmar un viaje; comprobar que la lista refleja la operación persistida.

**Acceptance Scenarios**:

1. **Given** catálogos con registros activos, **When** el usuario busca y arrastra un operador, ruta o unidad al bloque correspondiente, **Then** el bloque muestra la selección; la selección con clic también está disponible.
2. **Given** un bloque incompleto, **When** el usuario intenta confirmar, **Then** la operación no se persiste y se señalan los elementos faltantes.
3. **Given** un bloque completo y una hora de salida válida, **When** el usuario selecciona una ruta con duración estimada, **Then** el sistema calcula el fin programado sumando esa duración a la salida; si la duración no está disponible, permite capturar manualmente el fin. Al confirmar, crea una Jornada nueva abierta para el operador/unidad y un Viaje programado asociado a esa Jornada y ruta como una sola operación íntegra.
4. **Given** recursos que dejaron de estar disponibles o una confirmación duplicada, **When** se intenta confirmar, **Then** el sistema informa el conflicto y conserva el estado actual sin crear una asignación duplicada ni una Jornada huérfana.
5. **Given** un bloque de armado con selecciones, **When** el usuario elige Limpiar, **Then** se eliminan solo las selecciones temporales y no se modifica ninguna operación guardada.
6. **Given** el administrador crea una Ruta o cambia su origen/destino, **When** guarda, **Then** RUTTO calcula distancia y duración aproximadas por carretera con coordenadas de las ubicaciones, las guarda en los campos existentes y las muestra en la tabla; los campos no se capturan manualmente en el formulario y cambios de otros datos no llaman a Google.
7. **Given** Google Routes no responde o rechaza la solicitud, **When** se guarda una Ruta nueva o se cambian sus ubicaciones, **Then** no se persiste ningún cambio parcial y se presenta un error recuperable, sin exponer clave ni detalles sensibles.

### User Story 2 — Consultar jornadas y bitácora (Priority: P2)

Como usuario autorizado, quiero consultar las jornadas creadas y seleccionar una para revisar sus eventos existentes en orden cronológico, incluidos viaje, hora, ubicación y observación cuando existan.

**Why this priority**: Da visibilidad de seguimiento operativo sin permitir modificaciones en esta primera entrega.

**Independent Test**: Con datos sintéticos de jornadas, viajes y eventos existentes, abrir la pantalla, seleccionar jornadas y comparar los datos con la bitácora persistida; comprobar que no hay acciones de escritura ni filtros/cambios de estado.

**Acceptance Scenarios**:

1. **Given** jornadas existentes, **When** el usuario abre la pantalla, **Then** cada fila/tarjeta presenta identificador, operador, unidad, inicio, fin cuando exista y el estado persistido sin filtros ni cambios de estado en esta entrega.
2. **Given** una jornada seleccionada, **When** el usuario la consulta, **Then** sus eventos se muestran por hora de ocurrencia con tipo, viaje si existe, coordenadas y observación disponibles.
3. **Given** una jornada sin eventos o sin coordenadas, **When** el usuario la consulta, **Then** la pantalla comunica la ausencia y no inventa valores.
4. **Given** un fallo de lectura, **When** el usuario abre o refresca la pantalla, **Then** se presenta un error recuperable y no se habilita una acción de edición.

### User Story 3 — Navegar desde Operación en Curso (Priority: P3)

Como usuario autenticado autorizado, quiero acceder a ambas pantallas desde una sección Operación en Curso del menú lateral para cambiar entre programación y seguimiento.

**Why this priority**: Hace localizables las dos funciones dentro de la navegación existente.

**Independent Test**: Desde el menú lateral, abrir cada opción, verificar ruta activa y regresar a la otra pantalla sin perder una sesión válida.

**Acceptance Scenarios**:

1. **Given** una sesión autorizada, **When** el usuario abre Programación de Viajes o Jornadas y Eventos desde el menú, **Then** se muestra la pantalla correspondiente dentro del shell actual.
2. **Given** una sesión no autorizada o expirada, **When** el usuario intenta abrir cualquiera de las rutas, **Then** se aplica el control de acceso vigente.

### Edge Cases

- La búsqueda no encuentra recursos, o todos los registros elegibles están inactivos.
- Un recurso se asigna en otra sesión antes de confirmar el armado actual.
- La ruta no tiene duración estimada; permitir capturar manualmente el fin programado y no inferir una velocidad desde la distancia.
- Se pierde la conexión durante la confirmación; al reintentar no debe generarse un segundo viaje.
- La jornada no tiene viaje activo o algunos eventos no incluyen `ViajeId`, latitud o longitud.
- Un evento tiene hora recibida distinta de la hora en que ocurrió; la bitácora usa hora de ocurrencia y conserva la recepción solo si se requiere para ordenar/diagnosticar.
- Listas vacías, carga lenta, error de lectura, y ancho de pantalla reducido.

## Requirements

### Functional Requirements

- **FR-001**: La navegación autenticada MUST incluir la sección Operación en Curso con Programación de Viajes y Jornadas y Eventos.
- **FR-002**: Programación MUST mostrar listas filtrables de operadores, rutas y unidades elegibles usando la información vigente de la compañía autenticada.
- **FR-003**: El usuario MUST poder seleccionar cada elemento mediante arrastrar/soltar o clic; los dos mecanismos MUST producir el mismo resultado en el bloque temporal.
- **FR-004**: El bloque MUST mostrar hora de salida, hora de fin programada, recursos seleccionados y distancia/duración estimadas disponibles de la ruta, además de Limpiar y Confirmar Viaje. La hora de fin se calcula con `Ruta.DuracionEstimadaMinutos` cuando existe; si falta, el usuario la captura manualmente. No se inferirá duración a partir de distancia con una velocidad supuesta.
- **FR-005**: Confirmar MUST requerir operador, ruta, unidad y un intervalo válido; MUST crear una Jornada nueva con estado inicial `Abierta` y un Viaje con estado inicial `Programado`, asociado a esa Jornada y ruta, como una operación atómica; MUST evitar duplicarlos ante reintentos. No se capturan transiciones posteriores de estado ni eventos en esta entrega.
- **FR-006**: La disponibilidad y conflictos entre recursos y jornadas se validarán contra el estado actual al confirmar; la interfaz no es autoridad de persistencia.
- **FR-007**: La lista de viajes MUST mostrar los viajes y sus identificadores, ruta, operador, unidad, horario programado, distancia/duración estimadas disponibles, datos reales existentes y estado persistido. El contrato no filtrará por estados de operación; los campos reales ausentes se presentarán como pendientes/no disponibles.
- **FR-008**: Jornadas y Eventos MUST ser de solo lectura: no habrá crear, editar, eliminar ni cambiar estado desde esta pantalla.
- **FR-009**: La vista MUST consultar jornadas sin filtro de estado y mostrar para cada una identificador, operador, unidad, inicio, fin cuando exista y estado persistido, sin editarlo ni registrar transiciones.
- **FR-010**: Al seleccionar una jornada, la bitácora MUST presentar sus eventos en orden de ocurrencia y mostrar tipo, viaje asociado si existe, coordenadas y observación disponibles.
- **FR-011**: Las pantallas MUST conservar el acceso web existente exclusivo para ADMINISTRADOR; cada lectura/escritura MUST respetar la compañía derivada de la sesión y el cliente no podrá seleccionar ni enviar un `CompanyId` de autoridad.
- **FR-012**: Antes de proponer o crear contratos de API, procedimientos o cambios de esquema, se MUST inventariar las implementaciones existentes y reutilizar/homologar las que ya cubran el caso. Si falta capacidad, se MUST documentar el gap y proponer el cambio mínimo compatible.
- **FR-013**: Se MUST reutilizar el modelo RUTTO existente de `Operador`, `Unidad`, `Ruta`, `Jornada`, `Viaje` y `EventoJornada` cuando cubra la necesidad. Este borrador no propone crear tablas. Cualquier insuficiencia del modelo se documentará como decisión pendiente para revisión del PO antes de planificar cambios persistentes.
- **FR-014**: Las reglas dependientes de datos, la integridad entre entidades, disponibilidad, aislamiento por compañía, unicidad/idempotencia y atomicidad de confirmación MUST residir en procedimientos almacenados versionados en la medida técnicamente posible. API hace autenticación/autorización HTTP, validación estructural y orquestación permitida; Angular no accede directamente a la DB.
- **FR-015**: Ambas pantallas MUST seguir componentes, estructura, colores y comportamiento visual de la plantilla Angular instalada. La referencia `appointment-kanban` orienta la interacción de arrastrar/soltar; Figma solo aporta textos y datos de muestra, no sustituye el diseño de la plantilla.
- **FR-016**: Los ejemplos de datos visibles en Figma (compañía, personas, viajes, coordenadas y estados) MUST tratarse como ilustrativos y no cargarse como datos persistentes ni como datos reales de DEV.
- **FR-017**: La pantalla MUST presentar estados cargando, vacío, error y datos disponibles sin spinners indefinidos ni fallos silenciosos.
- **FR-018**: La Jornada nueva MUST registrar en `InicioEn` la hora de salida programada del Viaje asociado. Si la duración estimada de Ruta está disponible, el fin programado se calcula como salida más duración; si no, se captura manualmente.
- **FR-019**: La pantalla Jornadas y Eventos MUST limitarse a consultar eventos existentes; la interfaz de captura para el operador MUST quedar fuera del alcance de este SPEC.
- **FR-020**: Al crear una Ruta o modificar su origen/destino desde el flujo existente de catálogo, RUTTO MUST obtener las coordenadas autoritativas de ambas ubicaciones en el servidor, consultar Google Routes API (`DRIVE`, duración base sin tráfico; campos `distanceMeters` y `duration`) y persistir los resultados en los campos existentes `Ruta.DistanciaEstimadaKm` y `Ruta.DuracionEstimadaMinutos`. La distancia en km se redondea a 3 decimales y la duración en minutos al entero superior; cambios a otros campos no disparan la llamada.
- **FR-021**: La integración Routes MUST reutilizar los endpoints existentes de crear/editar Ruta; MUST mantener la clave Routes solo en configuración secreta del servidor, sin enviarla a Angular, logs ni respuestas. El formulario no solicitará distancia/duración manual: los valores se calcularán al guardar y se mostrarán en la tabla. El API no confiará en estimados enviados por el cliente; las propiedades heredadas podrán seguir aceptándose por compatibilidad pero serán reemplazadas por el cálculo servidor. Si la llamada falla, la creación/cambio de ubicaciones MUST fallar sin escritura parcial y mostrar un error recuperable.

### Key Entities

- **Operador**: Persona operativa existente, con código, nombre, estado y vínculo opcional a usuario.
- **Unidad**: Vehículo existente, con código, placas, marca/modelo y estado.
- **Ruta**: Recorrido existente entre ubicaciones, con código, origen/destino y duración/distancia estimada opcionales.
- **Jornada**: Periodo existente asociado a operador y unidad; se crea abierta al confirmar cada viaje para recibir los eventos reales posteriores del operador.
- **Viaje**: Servicio existente asociado a la nueva Jornada de su confirmación y a una ruta, con estado, horas programadas y horas reales opcionales.
- **EventoJornada**: Registro existente asociado a una jornada y, opcionalmente, a un viaje; registra tipo, hora ocurrida/recibida, observación y coordenadas opcionales.
- **Armado temporal de viaje**: Selecciones de UI previas a confirmar; no constituye una entidad persistente independiente.

## Success Criteria

### Measurable Outcomes

- **SC-001**: En el 100% de los escenarios de aceptación ejecutados, arrastrar/soltar y hacer clic dejan exactamente los mismos recursos en el bloque de armado.
- **SC-002**: El 100% de los intentos incompletos o con conflicto ejecutados durante QA se rechazan sin escritura parcial ni asignación duplicada.
- **SC-003**: En el 100% de las confirmaciones aceptadas, la lista refleja operador, ruta, unidad, horario y estado guardados en un máximo de 2 segundos, sin recargar manualmente la página.
- **SC-004**: En el 100% de los escenarios de consulta ejecutados, Jornadas y Eventos permite seleccionar una jornada, ver sus eventos y no emitir solicitudes de escritura.
- **SC-005**: A 390×844 y 1440×900, las dos pantallas permiten terminar su tarea principal sin desbordamiento horizontal que oculte controles esenciales.
- **SC-006**: La revisión de alcance confirma que no se creó una tabla nueva sin una decisión previa documentada del PO; si el modelo existente requiere cambio, el SPEC permanece bloqueado para aprobación antes de planificarlo.
- **SC-007**: En el 100% de altas de Ruta y cambios de origen/destino exitosos, distancia y duración calculadas aparecen en la tabla y quedan persistidas en los campos existentes; ante error de Google no queda una escritura parcial.

## Assumptions

- El alcance inicial es DEV y usa exclusivamente datos sintéticos; no autoriza producción ni carga de ejemplos Figma.
- Se conserva el sistema de autenticación, el shell y las reglas de acceso vigentes.
- Las tablas de operación ya existen en `db/migrations/001_rutto_schema.up.sql`; el modelo incluye que `Viaje` pertenece a `Jornada` y `Ruta`, y `Jornada` a `Operador` y `Unidad`.
- El repositorio contiene SP versionados para catálogos, pero no se encontraron SP de lectura/escritura de `Jornada`, `Viaje` o `EventoJornada`. La inspección autorizada del API compartido en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api` encontró el controlador RUTTO con las 16 operaciones de cuatro catálogos, sin endpoints para Jornadas, Viajes o Eventos.
- El historial indica que SPEC03 desplegó en `mantarraya-dev` (`127.0.0.1:15008`) y SPEC04 pasó a `mantarraya-dev-2` (`127.0.0.1:15010`), conservando 15008 intacto. RuttoWeb actualmente configura su proxy en `127.0.0.1:15010`.
- La comprobación GET confirmó Swagger en 15010 (`/swagger/index.html` y `/swagger/RAG-RUTTO/swagger.json` responden 200); el documento RAG-RUTTO lista solo las 16 operaciones de los cuatro catálogos. La respuesta 404 previa fue de HEAD, no demuestra indisponibilidad.
- Las distancias y duraciones estimadas existentes en `Ruta` (alimentadas por el flujo vigente de catálogos/Google cuando estén disponibles) se reutilizan. La hora de fin programada se calcula con `DuracionEstimadaMinutos`; distancia sola no se convierte a duración ni se inventa una velocidad promedio. Si falta duración, el usuario captura el fin.
- La creación de Ruta o el cambio de origen/destino utiliza Google Routes API desde el servidor con `DRIVE` y duración base sin tráfico; actualiza los dos estimados existentes. La pantalla omite los campos de captura manual y muestra los cálculos en la tabla. Si el cálculo falla, no persiste esa alta/cambio. No se consulta Google al armar cada Viaje ni al editar campos no relacionados.
- Para DEV, Routes API, clave de servidor restringida, límites y alertas requieren preflight del proyecto Google Cloud y configuración vía SECRET; no se usa ni se expone la clave de Maps/Places del navegador.
- Cada confirmación válida crea una Jornada nueva abierta y un Viaje ligado a esa Jornada y Ruta. En esta SPEC solo se asignan los estados iniciales `Abierta` y `Programado`; no se capturan transiciones posteriores ni eventos reales. La pantalla de seguimiento consulta lo que ya exista y no escribe eventos ni cierra jornadas.
- `Jornada.InicioEn` recibe la hora de salida programada del Viaje. Los tiempos reales de ocurrencia se registran en `EventoJornada.OcurridoEn`.
- Los horarios de programación se interpretan como hora local de operación de la compañía. Para la validación DEV de esta SPEC se usa `America/Mexico_City` y se conserva la hora de pared de los campos `datetime2`, sin conversión a UTC; operar una compañía en varias zonas horarias queda fuera de alcance.
- La interfaz para capturar eventos reales por parte del operador es otro flujo/SPEC; SPEC06 crea la Jornada abierta y consulta los eventos que ya existan, sin implementar la captura operativa. Esta separación se deriva de la petición explícita de que Jornadas y Eventos sea solo de consulta.
- La pantalla de Jornadas y Eventos consulta datos existentes y no habilita comandos de escritura en este SPEC.

## Clarifications

### Session 2026-12-16

- Q: Al confirmar un viaje, ¿cómo se relaciona con una jornada? → A: Cada confirmación crea una Jornada nueva y abierta para el operador y unidad seleccionados; el Viaje se asocia a esa Jornada y a la ruta, para que el operador registre después sus eventos reales.
- Q: ¿Qué fecha y hora se guarda en `Jornada.InicioEn` al crear la Jornada al confirmar el viaje? → A: La hora de salida programada del viaje.
- Q: ¿La captura de eventos reales por el operador debe incluirse en este SPEC, además de la página de consulta? → A: No; esta SPEC deja la Jornada abierta y consulta aquí; la interfaz de captura queda fuera de alcance.
- Q: ¿Se capturarán estados operativos y eventos en este SPEC? → A: No; solo se asignan estados iniciales de Jornada/Viaje, y la captura de transiciones/eventos se reserva para después.
- Q: ¿Cómo se estimará el fin del recorrido y qué filtros de periodo tendrá la lista? → A: Reutilizar duración/distancia estimadas ya guardadas en Ruta; calcular fin con la duración disponible, permitir fin manual en rutas antiguas sin duración, no inferir duración solo de distancia y quitar filtros desde/hasta para listar cronológicamente los registros.
- Q: ¿Cuándo calcular la distancia y duración por carretera con Google y cómo se muestran? → A: Al guardar una Ruta nueva o cambiar origen/destino; quitar esos campos del formulario y mostrar los valores calculados en la tabla.
