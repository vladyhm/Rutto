# Feature Specification: Captura de coordenadas con Google Maps

**Feature Branch**: `005-google-maps-location-picker`  
**Created**: 2026-12-14  
**Status**: Closed by explicit PO order; residual QA coverage accepted (QA status remains PARTIAL)
**Input**: El administrador busca una dirección en el mapa de la pantalla Ubicaciones y Rutas, centra el mapa en el lugar, ancla un punto y al hacerlo se actualizan Latitud y Longitud. Conserva la captura manual como alternativa.

## User Scenarios & Testing

### User Story 1 - Encontrar y anclar una ubicación (Priority: P1)

Como ADMINISTRADOR, quiero buscar una dirección desde el formulario de ubicación, ver el mapa acercarse al resultado y anclar el punto exacto para que sus coordenadas se capturen en el formulario.

**Why this priority**: La búsqueda y selección de un punto es el objetivo principal del SPEC y elimina la necesidad de buscar y copiar coordenadas aparte.

**Independent Test**: En DEV, abrir alta o edición de ubicación, buscar una dirección sintética/pública de prueba, seleccionar el resultado, ajustar el pin y comprobar que Latitud y Longitud reflejan el punto seleccionado antes de guardar.

**Acceptance Scenarios**:

1. **Given** el formulario de ubicación abierto y el mapa disponible, **When** el ADMINISTRADOR escribe una dirección y selecciona una sugerencia, **Then** el mapa centra el resultado y sitúa el marcador en sus coordenadas.
2. **Given** un resultado seleccionado, **When** el ADMINISTRADOR hace clic en otro punto del mapa o arrastra el marcador y ancla el punto, **Then** Latitud y Longitud se actualizan con las coordenadas del marcador con hasta seis decimales.
3. **Given** un punto anclado dentro de los rangos permitidos, **When** el ADMINISTRADOR guarda la ubicación, **Then** se usa el contrato existente de Ubicaciones y la tabla muestra las coordenadas guardadas al terminar la operación.
4. **Given** una ubicación existente, **When** el ADMINISTRADOR abre edición, **Then** el mapa y el marcador comienzan en las coordenadas persistidas.

### User Story 2 - Continuar sin el servicio de mapa (Priority: P2)

Como ADMINISTRADOR, quiero poder capturar las coordenadas manualmente si falla Google Maps o no encuentro el lugar, para completar la ubicación sin quedar bloqueado.

**Why this priority**: La captura de coordenadas ya existe y debe seguir siendo una alternativa fiable ante problemas de red, configuración o disponibilidad del proveedor.

**Independent Test**: Simular que el mapa no carga y verificar que se muestra un error entendible, los campos manuales siguen disponibles, validan los rangos y permiten guardar por el contrato existente.

**Acceptance Scenarios**:

1. **Given** que Maps JavaScript API o Places no carga o rechaza la solicitud, **When** se abre el formulario, **Then** se informa que el mapa no está disponible, se detiene cualquier estado de carga y la captura manual permanece operativa.
2. **Given** que el buscador no devuelve resultados o el usuario cancela, **When** el formulario permanece abierto, **Then** no se alteran las coordenadas previamente capturadas y puede continuar con búsqueda nueva o captura manual.
3. **Given** coordenadas manuales fuera de rango o incompletas, **When** el ADMINISTRADOR intenta guardar, **Then** el formulario indica el campo inválido y no envía la operación.

## Clarifications

### Session 2026-12-14

- Q: ¿Cómo se selecciona el punto para obtener coordenadas? → A: Buscar una dirección, centrar el mapa y anclar el sitio; el anclaje permite ajustar el marcador con clic en el mapa o arrastrándolo.
- Q: ¿Se conserva la captura manual como alternativa? → A: Sí, continúa disponible cuando el usuario la prefiera o el mapa no esté disponible.
- Q: ¿Qué servicios y entorno están preparados? → A: Proyecto Google Cloud `RuttoWebMaps` en DEV, con Maps JavaScript API y Places API (New) habilitadas; la clave restringida existente se guarda en SECRET y autoriza `localhost:4200`.

## Requirements

### Functional Requirements

- **FR-001**: El formulario de alta y edición de Ubicación MUST ofrecer búsqueda de direcciones y sugerencias seleccionables.
- **FR-002**: Al seleccionar una sugerencia, el mapa MUST centrar la vista y colocar el marcador en la ubicación devuelta.
- **FR-003**: El ADMINISTRADOR MUST poder anclar o refinar el punto haciendo clic en el mapa o arrastrando el marcador.
- **FR-004**: Al confirmar cada cambio de punto, el formulario MUST actualizar Latitud y Longitud con el mismo punto y una precisión de hasta seis decimales.
- **FR-005**: Los campos manuales de Latitud y Longitud MUST seguir editables y aplicar los rangos −90..90 y −180..180, respectivamente. La edición manual actualiza también la posición del marcador si el mapa está disponible.
- **FR-006**: El formulario MUST usar el contrato existente para crear o editar ubicaciones, persistiendo únicamente los atributos ya soportados; este SPEC no añade persistencia de la dirección buscada.
- **FR-007**: Al editar una ubicación, el mapa MUST iniciar centrado en las coordenadas existentes; si todavía no hay coordenadas válidas, no debe colocar un marcador ficticio como si fuera una selección del usuario.
- **FR-008**: Fallos de carga, permisos, restricciones de clave, conectividad, búsqueda sin resultados o selección cancelada MUST presentarse sin exponer la clave ni detalles técnicos al usuario; el formulario manual seguirá disponible y ningún estado de carga quedará indefinidamente activo.
- **FR-009**: Tras guardar desde mapa o captura manual, la operación MUST finalizar con confirmación o error y el listado MUST terminar su carga y reflejar el estado persistido mediante el flujo existente.
- **FR-010**: La integración MUST limitar el uso del navegador a la clave de DEV protegida por referente y por API; no se guardarán valores de clave en archivos versionados, logs, capturas ni reportes.
- **FR-011**: El formulario y el mapa MUST conservar los patrones de componentes, modales, colores y objetos de la plantilla Angular oficial. Figma, si se consulta, solo sirve para identificar el contenido mostrado.
- **FR-012**: No se crearán endpoints, tablas, columnas ni SP para este SPEC; Angular no tendrá acceso directo a la base. Se reutilizará la API y el almacenamiento existente de Ubicación.

### Key Entities

- **Ubicación**: Registro persistente existente con nombre, tipo, latitud, longitud y estado; no cambia su forma ni su ciclo de vida en este SPEC.
- **Punto anclado**: Coordenadas temporales en el formulario que representan la posición actual del marcador; solo persisten cuando se guarda la Ubicación por el flujo existente.
- **Resultado de búsqueda**: Dirección/lugar seleccionado para orientar el mapa; no se añade al modelo de Ubicación ni se almacena como nuevo dato.

## Success Criteria

### Measurable Outcomes

- **SC-001**: En todos los casos de aceptación ejecutados con una dirección válida, seleccionar/refinar el punto actualiza ambos campos de coordenadas dentro de 1 segundo después del evento del mapa.
- **SC-002**: En todos los casos probados, las coordenadas guardadas coinciden con el punto anclado redondeado a seis decimales y aparecen en el listado al finalizar el guardado, sin refresco manual.
- **SC-003**: En 390×844 y 1440×900, se puede buscar, anclar un punto y guardar sin desbordamiento horizontal ni controles que impidan completar el formulario.
- **SC-004**: Al bloquear Maps/Places o simular búsqueda sin resultados, 100% de los casos mantienen disponible la captura manual y concluyen con un estado visible, sin carga infinita.
- **SC-005**: La inspección de cambios confirma cero cambios de contrato API, esquema DB o procedimientos almacenados.

## Assumptions

- La pantalla de Ubicaciones y Rutas y el contrato CRUD existente de SPEC04 son la base de integración; su estado operativo y QA se verifica de nuevo antes de implementar.
- El proyecto `RuttoWebMaps` tiene facturación asociada y las APIs Maps JavaScript API y Places API (New) fueron habilitadas por el PO. Antes del desarrollo se revisarán nuevamente las restricciones y cuotas sin mostrar la clave.
- La clave de Maps para navegador no puede ocultarse al usuario final porque se entrega al navegador; su control se basa en la restricción del referente y en la restricción a las APIs necesarias. Solo se usa una clave distinta por entorno.
- El alcance es exclusivamente DEV, servido en `http://localhost:4200`. Producción, otros dominios, configuración de presupuesto en Google Cloud y administración de direcciones persistidas quedan fuera de este SPEC.
- El anclaje inicia en el resultado elegido; después se permite clic en el mapa o arrastre del marcador para precisión. La captura manual sigue disponible.
- Los resultados de Google Maps son dependencias externas y pueden no estar disponibles. La continuidad mediante captura manual es obligatoria.
