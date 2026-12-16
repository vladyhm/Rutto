# Feature Specification: Catálogos operativos RUTTO

**Feature Branch**: `004-catalogos-operativos`

**Created**: 2026-12-12

**Status**: Ready for Dev — SPEC04 aprobado formalmente por el PO el 2026-12-12

**Input**: User request to document SPEC 04: visual-only operational dashboard; CRUD catalogs for Operators/Units and Locations/Routes; use Angular template for all UI styling and Figma only as content guidance; use API `mantarraya-dev-2` and existing DEV database.

## Clarifications

### Session 2026-12-12

- Q: ¿Qué rol puede administrar los catálogos y qué significa “Agregar el RAG RUTTO”? → A: Solo Administrador accede a la plataforma web; Operador no entra. `RAG-RUTTO` es una definición seleccionable en Swagger. La baja es lógica en los cuatro catálogos.
- Q: ¿Dónde debe residir la lógica de negocio de los catálogos? → A: En la mayor medida posible en la DB mediante procedimientos almacenados; Angular solo consume la API y nunca accede directamente a la DB.

## User Scenarios & Testing

### User Story 1 - Consultar el panel operativo (Priority: P1)

Un usuario autenticado entra al Panel Operativo y consulta una vista ilustrativa con indicadores, viajes y eventos basados en datos ficticios. Ningún dato se obtiene ni persiste desde la API.

**Why this priority**: Es la pantalla de entrada solicitada y su alcance es visual e independiente de los catálogos persistidos.

**Independent Test**: Abrir Panel Operativo en la aplicación y comprobar el contenido de muestra, navegación y adaptación sin solicitudes a endpoints de negocio.

**Acceptance Scenarios**:

1. **Given** un usuario ADMINISTRADOR autenticado en DEV, **When** abre Panel Operativo, **Then** ve indicadores, viajes y eventos ficticios, sin funciones de operación.
2. **Given** el usuario interactúa con botones o tarjetas ilustrativas, **When** los activa, **Then** no se crea, edita ni cambia información de negocio.
3. **Given** una credencial válida que recibe únicamente el rol Operador, **When** finaliza el login, **Then** no queda sesión web activa ni acceso a Principal y se informa que el rol no tiene acceso.

### User Story 2 - Consultar y mantener operadores y unidades (Priority: P1)

Un ADMINISTRADOR consulta los catálogos de operadores y unidades de su compañía y puede crear, editar, dar de baja lógicamente y reactivar registros mediante los diálogos estándar de la plantilla Angular.

**Why this priority**: Estos datos maestros son necesarios para preparar operaciones y son parte explícita del alcance CRUD.

**Independent Test**: Con identidad de prueba autorizada, listar cada catálogo, crear un registro sintético, editarlo, y verificar que otra compañía no lo puede leer ni modificar.

**Acceptance Scenarios**:

1. **Given** registros de la compañía del usuario, **When** consulta operadores o unidades, **Then** ve columnas, estados y acciones de catálogo descritos en el contrato de datos.
2. **Given** permiso de escritura, **When** crea un operador o una unidad con datos válidos, **Then** el registro se persiste asociado a la compañía autenticada y aparece en el catálogo.
3. **Given** permiso de escritura, **When** edita un registro existente de su compañía, **Then** se actualizan los campos permitidos y se conservan sus claves.
4. **Given** un registro de otra compañía, una sesión OPERADOR o una sesión sin permiso, **When** intenta acceder o modificarlo, **Then** la API niega la operación sin revelar ni alterar el registro; un OPERADOR tampoco puede abrir rutas de la plataforma web.
5. **Given** una clave duplicada dentro de la misma compañía, **When** intenta crearla, **Then** recibe un conflicto comprensible y el catálogo no duplica el registro.

### User Story 3 - Consultar y mantener ubicaciones y rutas (Priority: P1)

Un ADMINISTRADOR consulta ubicaciones y rutas de su compañía y puede crear, editar, dar de baja lógicamente y reactivar registros mediante los diálogos estándar de la plantilla. La edición de ubicación muestra un mapa meramente informativo, sin integración con Google Maps.

**Why this priority**: Ubicaciones y rutas son el segundo catálogo explícitamente requerido para preparar operaciones.

**Independent Test**: Con identidad de prueba autorizada, listar catálogos, crear y editar ubicación y ruta sintéticas, validar coordenadas y asociación de origen/destino dentro de la misma compañía; confirmar que no se carga Google Maps.

**Acceptance Scenarios**:

1. **Given** datos de la compañía del usuario, **When** consulta ubicaciones o rutas, **Then** ve claves, nombres/tipos, coordenadas o origen/destino, distancia/duración y estado aplicable.
2. **Given** permiso de escritura y coordenadas válidas, **When** crea o edita una ubicación, **Then** los datos quedan persistidos para la compañía autenticada.
3. **Given** permiso de escritura y dos ubicaciones propias, **When** crea o edita una ruta, **Then** origen y destino quedan asociados a registros de la misma compañía.
4. **Given** coordenadas fuera de rango, origen o destino inexistentes o de otra compañía, o un origen igual al destino, **When** intenta guardar, **Then** el servidor rechaza la solicitud sin cambios parciales.
5. **Given** el formulario de ubicación, **When** se muestra el apartado de mapa, **Then** es una ilustración informativa no interactiva y no requiere Google Maps, API keys ni llamadas externas.

### Edge Cases

- Catálogo vacío, filtro sin coincidencias, carga en progreso o API/DB no disponibles.
- Códigos duplicados dentro de una compañía y el mismo código en compañías distintas.
- Intentos de modificar registros de otra compañía, llamadas sin autenticación o con rol/aplicación no habilitados.
- Identificador inexistente, datos omitidos, texto excedido, número fuera de límites y coordenadas inválidas.
- Baja lógica de una entidad referenciada: se conserva el registro y las claves foráneas; el estado inactivo impide su selección para nuevas operaciones sin borrar el historial.
- Registros inactivos: se muestran identificados en el catálogo y se pueden reactivar mediante edición autorizada.
- Pantallas de escritorio y móvil: la vista operativa debe mantener contenido legible y los formularios utilizables sin desbordamiento horizontal.

### Contenido estático del Panel Operativo

Los siguientes datos ilustrativos se muestran como contenido ficticio del panel. No representan datos de API ni deben crearse en la DB:

| Zona | Contenido de muestra |
|---|---|
| Compañía/usuario | Transportes del Norte · CMP-001 · Carlos Mendoza · Admin Flota · 09 Dic 2026 |
| Indicadores | Operadores Activos 42 (+8%); Unidades Disponibles 34 (89% flota); Viajes Programados Hoy 28 (94% a tiempo); Jornadas en Curso 19 (2 en espera). |
| Cumplimiento | Comparativa semanal de viajes programados contra duración real; Últimos 7 días; Total Viajes 186, En Tiempo 158, Con Retraso 21, Cancelados 7; días Lun a Dom. |
| Viajes ilustrativos | VIA-2026-104, Conducción, Monterrey → Saltillo (RUT-01), OP-042 Roberto H. · UNI-108; VIA-2026-105, Carga/Descarga, Nuevo Laredo → Apodaca (RUT-04), OP-019 Miguel A. · UNI-215; VIA-2026-106, En Espera, Ramos Arizpe → Reynosa (RUT-07), OP-031 Sofía R. · UNI-112. |
| Eventos ilustrativos | JOR-891 · VIA-104, Roberto Hernández · UNI-108, Salida caseta Autopista Saltillo, 09 Dic 14:22; JOR-892 · VIA-105, Miguel Ángel Torres · UNI-215, Carga o descarga, Andén 4 Cedis Apodaca, 09 Dic 14:05; JOR-890 · Sin Viaje, Luis Fernando Díaz · UNI-094, Descanso, Pausa reglamentaria 45 min, 09 Dic 13:40. |

Los enlaces a los dos catálogos incluidos en este SPEC sí permiten navegación. Los accesos al resto de módulos y acciones ilustrativas del panel no ejecutan operaciones.

## Requirements

### Functional Requirements

- **FR-001**: El Panel Operativo MUST presentar una vista de solo lectura visual con datos ficticios y no llamar a endpoints de negocio ni persistir cambios.
- **FR-015**: El Panel Operativo MUST mostrar los textos e indicadores ficticios descritos en la sección “Contenido estático del Panel Operativo”; no debe presentar datos de catálogo simulados como si vinieran de la API.
- **FR-002**: Las tres pantallas y sus diálogos MUST seguir los componentes, colores, tipografía, navegación y patrones de la plantilla Angular oficial. Figma MUST utilizarse exclusivamente para definir contenido y datos de ejemplo, nunca como fuente de estilos o disposición.
- **FR-003**: La aplicación MUST mostrar catálogos de Operadores y Unidades con búsqueda y campos de contenido documentados en `data-model.md`/contratos, permitiendo al ADMINISTRADOR alta, edición y baja lógica.
- **FR-004**: La aplicación MUST mostrar catálogos de Ubicaciones y Rutas con búsqueda y campos de contenido documentados en `data-model.md`/contratos, permitiendo al ADMINISTRADOR alta, edición y baja lógica.
- **FR-005**: Las operaciones CRUD MUST invocar la API DEV `mantarraya-dev-2` y persistir en las tablas RUTTO existentes de la base DEV; no se crearán tablas nuevas. El único cambio de columna previsto es agregar `Ubicacion.Activa` para baja lógica; los índices únicos necesarios se agregan aditivamente después de preflight.
- **FR-016**: Angular MUST comunicarse exclusivamente con la API. La API MUST ejecutar lecturas y escrituras de catálogos exclusivamente mediante procedimientos almacenados versionados en `db/procedures/rutto/catalogos`; MUST NOT emitir SQL CRUD inline ni acceder desde Angular a la DB. Los procedimientos almacenados MUST concentrar, en la medida técnicamente posible, las validaciones de dominio, aislamiento por compañía, unicidad, relaciones, transiciones de estado y atomicidad de las escrituras. La API conserva autenticación/autorización HTTP, validación estructural de entrada y traducción de resultados/errores.
- **FR-006**: Solo usuarios con rol RUTTO `Administrador` pueden establecer sesión web y operar las pantallas/catálogos de este SPEC. Si la autenticación devuelve únicamente el rol `Operador`, la web MUST rechazar el acceso, revocar el refresh token recién emitido mediante el endpoint existente, no retener token/sesión y presentar un mensaje de acceso denegado. El servidor MUST derivar identidad, aplicación, permisos y compañía autorizada de la sesión/token y controles vigentes. MUST validar que cada registro y todas sus relaciones pertenecen a la misma compañía. El cliente no podrá fijar ni cambiar `CompanyId` para elevar acceso.
- **FR-007**: Los procedimientos almacenados MUST validar requisitos de dominio, longitudes, rangos, referencias, códigos duplicados por compañía y conflictos de edición antes de confirmar una escritura. La API MUST validar forma/tipo de la solicitud, traducir resultados a errores seguros de validación, no encontrado, no autorizado, conflicto o servicio no disponible, y no filtrar detalles internos.
- **FR-008**: Los formularios de alta/edición MUST abrirse en el modal oficial de la plantilla, diferenciar crear y editar, conservar los IDs y la compañía durante edición, permitir editar códigos de negocio si no duplican otro código de la misma compañía y ofrecer cancelar y guardar.
- **FR-009**: El apartado de mapa MUST ser exclusivamente informativo, sin interacción, carga de SDK, geocodificación, marcadores dinámicos ni llamadas a Google Maps.
- **FR-010**: La baja de Operador, Unidad, Ubicación y Ruta MUST ser lógica y reversible mediante reactivación autorizada, sin borrar físicamente registros. La baja MUST conservar las relaciones y permitir consultar historial; los registros inactivos no podrán seleccionarse en nuevas operaciones. La baja de Ubicación MUST responder `409 IN_USE` si alguna Ruta activa la usa como origen o destino.
- **FR-011**: Las pruebas MUST usar datos sintéticos autorizados en DEV, verificar aislamiento por compañía, autorización de aplicación/rol, alta/edición y fallos negativos; no usar secretos ni datos personales reales en evidencias.
- **FR-012**: El acceso API en DEV MUST conservar las rutas `/api` y el destino `mantarraya-dev-2` en puerto host `15010`; no modificar ni dirigir tráfico a `mantarraya-dev` (puerto `15008`).
- **FR-013**: Los endpoints nuevos MUST registrarse en Swagger bajo una definición/grupo visible como `RAG-RUTTO`, siguiendo la configuración existente de Select a definition; esto es organización/documentación OpenAPI y no un asistente de recuperación documental.
- **FR-014**: Para permitir baja lógica de Ubicación, MUST agregarse una bandera `Activa` a la tabla existente, mediante migración aditiva con valor inicial activo para los registros actuales. No se crearán tablas nuevas.

### Key Entities

- **Operador**: Clave de compañía, identificador, código, nombre completo, teléfono, estado activo y vínculo opcional a cuenta de seguridad, según el esquema existente.
- **Unidad**: Clave de compañía, identificador, código económico, placas, marca, modelo y estado activo.
- **Ubicación**: Clave de compañía, identificador, nombre, tipo y coordenadas geográficas.
- **Ruta**: Clave de compañía, identificador, código, ubicación de origen, ubicación de destino, distancia/duración estimadas y estado activo.
- **Usuario autorizado**: Identidad autenticada con aplicación, rol y compañía habilitados para acceder a RUTTO.
- **Panel operativo ilustrativo**: Datos ficticios de indicadores, viajes y eventos; no se persiste ni consume de la API.

## Success Criteria

### Measurable Outcomes

- **SC-001**: El panel se renderiza con el conjunto completo de contenido ilustrativo, y una inspección de red confirma cero solicitudes a endpoints de negocio.
- **SC-002**: Para cada catálogo, ADMINISTRADOR puede consultar, crear, editar, dar de baja y reactivar un registro sintético dentro de su compañía en una ejecución L2/L3 reproducible.
- **SC-003**: El 100% de los intentos de lectura/escritura cruzada entre compañías y de escritura sin permiso resultan denegados y no producen cambios persistidos.
- **SC-004**: Los casos de duplicado, validación inválida, referencia inexistente y API/DB no disponible terminan con respuesta documentada sin cambios parciales.
- **SC-005**: Los formularios y catálogos son utilizables en 390×844 y 1440×900 sin desbordamiento horizontal y con controles de plantilla visibles.
- **SC-006**: La ubicación presenta un mapa informativo sin solicitudes externas de Google Maps ni necesidad de credenciales de mapas.
- **SC-007**: La definición `RAG-RUTTO` aparece seleccionable en Swagger y contiene los endpoints de los cuatro catálogos documentados.
- **SC-008**: Un usuario OPERADOR no puede acceder a ninguna ruta de la plataforma web ni ejecutar los endpoints del SPEC04; ADMINISTRADOR autorizado sí puede acceder en su compañía.
- **SC-009**: La revisión técnica confirma que Angular solo llama la API y todas las lecturas/escrituras de catálogos desde API se ejecutan mediante stored procedures; no hay SQL CRUD inline en controller/repository y los SP aplican reglas de dominio y compañía.

## Assumptions

- El esquema creado por SPEC 001 ya existe en la base DEV y tiene los campos que muestra `db/migrations/001_rutto_schema.up.sql`.
- La identidad de usuario, aplicación RUTTO y compañía predeterminada ya se resuelven en el login de SPEC 003; este SPEC consume el contexto de autorización ya existente y no altera la autenticación.
- El API DEV de RUTTO es el servicio `mantarraya-dev-2` en `http://127.0.0.1:15010`; la base de datos y accesos se toman de la configuración autorizada de SECRET sin exponerlos.
- La API es la única intermediaria entre Angular y DB. El acceso de datos de catálogos en API se hará con procedimientos almacenados versionados; la lógica de negocio que dependa de datos persistidos residirá prioritariamente en esos SP. La API mantiene authN/authZ, parseo de HTTP/DTOs y mapeo de errores.
- Los ejemplos de Figma son ficticios; las pruebas automatizadas usan fixtures sintéticos.
- La plantilla oficial accesible como `/Volumes/Proyectos/Plantilla/angular` es la referencia visual y de componentes.
- Roles definidos por PO: ADMINISTRADOR entra a la plataforma web y mantiene catálogos; OPERADOR no tiene acceso a la plataforma web.
- “RAG RUTTO” definido por PO como nueva definición seleccionable en Swagger para estos endpoints.
- Bajas lógicas en los cuatro catálogos; Ubicación requerirá bandera de actividad aditiva. Preservar claves foráneas; no permitir inactivar una Ubicación que use una Ruta activa.
