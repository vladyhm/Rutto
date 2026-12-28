# Feature Specification: Registro de jornada móvil

**Feature Branch**: `009-registro-jornada`
**Created**: 2026-12-24
**Status**: Aprobada para desarrollo por PO — ejecución en DEV iniciada; preflight DB pendiente
**Level**: L3 — transiciones operativas persistentes, autorización por compañía y captura/sincronización offline
**Input**: Flujo de jornada indicado por el PO y diagrama adjunto en esta conversación.

## Objetivo y alcance

Actualizar la pantalla móvil Registro de jornada y sus acciones para reflejar la asignación operativa del usuario autenticado y ejecutar el flujo del diagrama. El alcance se limita a Registro de jornada, su consulta/estado y transiciones de jornada, pausa y espera. El acceso Reportar incidencia se mueve a la tarjeta superior Incidencias y navega a la pantalla Incidencias existente sin cambiarla. La pantalla expone únicamente las acciones válidas para el estado y conserva sus transiciones offline para sincronización.

La aplicación móvil obtiene y modifica información solo mediante API. Las reglas dependientes de datos, transiciones válidas, integridad, idempotencia, aislamiento por compañía y atomicidad de persistencia residen en procedimientos almacenados versionados cuando sea técnicamente posible. No se permiten conexiones de cliente directas a DB. El máximo de una jornada abierta por chofer es una regla compartida de DB y aplica a toda vía existente que programe viajes, incluida Web.

## Historias y pruebas

### US1 — Ver la asignación y estado de jornada (P1)
Como operador autenticado, quiero ver mi nombre, unidad, compañía y el estado de la asignación para saber qué acción corresponde.

**Prueba independiente**: Con datos sintéticos de usuario asignado y no asignado, comparar la información visible con las relaciones de DEV y confirmar que no aparece información de otra compañía.

**Aceptación**
1. El nombre visible se obtiene de `security.Users.Name` del usuario autenticado.
2. La compañía se obtiene de `security.GeneralCompanies.Name` asociada al usuario autenticado y al contexto RUTTO vigente.
3. La unidad visible proviene de la unidad asignada a la jornada/operación vigente. Si no hay unidad asignada, se muestra literalmente “Sin unidad asignada al momento”.
4. Una asignación pendiente es un viaje programado con una Jornada Abierta vinculada. Se activa únicamente al tocar “Iniciar jornada”. Un chofer solo puede tener una Jornada abierta a la vez.
5. Solo se muestran acciones válidas en el estado actual, además de navegación permitida y salida de sesión.

### US2 — Iniciar y finalizar jornada (P1)
Como operador, quiero iniciar una jornada asignada y finalizarla de forma segura para registrar sus límites reales.

**Prueba independiente**: Con una asignación sintética sin iniciar, ejecutar inicio y finalización, verificar eventos/horas persistidos y controlar el resumen final.

**Aceptación**
1. Si existe una asignación pendiente válida, la pantalla presenta “Iniciar jornada”. Al confirmar, registra fecha/hora de inicio, operador y unidad con autoridad de servidor/DB y cambia a jornada activa.
2. Si pausa o espera está abierta al finalizar, se solicita confirmación de cierre previo. Sin estados abiertos se registra el fin y se presenta el resumen.
3. La acción para finalizar jornada reemplaza el botón actual de Incidencias en Acciones de ruta.
4. Una repetición, concurrencia, solicitud inválida o cambio de compañía no crea eventos o jornadas duplicados ni estados inválidos.

### US3 — Pausar, esperar y navegar a incidencias (P1)
Como chofer con jornada activa, quiero administrar pausa/espera y llegar a la pantalla de incidencias desde su resumen sin que Registro de jornada cambie el comportamiento de las demás pantallas.

**Prueba independiente**: Probar inicio/fin de pausa y espera, cambios entre ambos estados con confirmación y el enlace a Incidencias. Verificar el estado al regresar. No se modifica ni se usa esta historia para declarar probado el guardado de incidencias.

**Aceptación**
1. Jornada activa ofrece Iniciar pausa, Iniciar espera, Reportar incidencia y Finalizar jornada. Reportar incidencia está dentro de la caja morada superior y abre la ruta Incidencias actual. Sin jornada activa, la acción no está disponible.
2. Iniciar pausa estando en espera, o iniciar espera estando en pausa, pregunta si se cierra el estado previo. Al confirmar, registra FinEspera/FinPausa y después InicioPausa/InicioEspera en una operación ordenada y atómica. Al cancelar, no cambia estado.
3. Terminar pausa/espera registra su evento fin y devuelve a jornada activa.
4. La navegación de regreso desde Incidencias vuelve a Registro de jornada y recarga estado y contador de incidencias desde el origen autoritativo. Si se registró una incidencia, el contador visible refleja el nuevo total. Esta SPEC no cambia Incidencias ni su comportamiento de registro.
5. La cola offline incluye exclusivamente las transiciones de jornada, pausa y espera de esta SPEC. La pantalla Incidencias conserva su comportamiento actual.

## Requisitos funcionales

- **FR-001**: Obtener identidad y contexto operativo de la sesión autenticada. Mostrar `USER.NAME` y el nombre de `GeneralCompany` correspondiente.
- **FR-002**: Mostrar la unidad asignada. Si falta asignación, mostrar “Sin unidad asignada al momento”.
- **FR-003**: Distinguir asignación pendiente de inicio, jornada activa, pausa, espera, finalizada, sin asignación, carga, error y operación offline.
- **FR-004**: En asignación pendiente elegible, ofrecer Iniciar jornada. No iniciar automáticamente al entrar.
- **FR-005**: Al iniciar, persistir el evento de inicio con hora real y actualizar Viaje.InicioRealEn. Jornada.InicioEn conserva la hora programada definida en SPEC06; operador/unidad/compañía provienen de relaciones autorizadas en servidor/DB.
- **FR-006**: En una jornada activa ofrecer solo acciones disponibles: iniciar pausa, iniciar espera, enlace Reportar incidencia dentro de la caja Incidencias, y Finalizar jornada en Acciones de ruta. La acción anterior de Reportar incidencia se retira de Acciones de ruta.
- **FR-007**: Con jornada activa, ubicar el enlace a la pantalla Incidencias existente dentro de la tarjeta morada superior de Incidencias. Al regresar, recargar estado y contador de incidencias. No cambiar esa pantalla.
- **FR-008**: Prevenir pausas y esperas simultáneas. Antes de abrir una cuando la otra esté activa, solicitar confirmación y cerrar primero el estado anterior.
- **FR-009**: Al cerrar jornada con pausa/espera abierta, solicitar confirmación de cierre. Después de finalizar, registrar fin y mostrar resumen.
- **FR-010**: Mostrar la tarjeta Incidencias y navegar a la pantalla Incidencias existente solo con jornada activa. Registro de incidencia, evidencia y su persistencia quedan fuera de SPEC09; Registro de jornada solo vuelve a consultar y reflejar el contador autorizado.
- **FR-011**: Registrar hora de ocurrencia y recepción para InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada. Guardar esas transiciones offline de modo durable local y sincronizarlas con idempotencia y orden causal.
- **FR-012**: Persistir transiciones y eventos de dominio a través de API y procedimientos versionados, con scope de usuario/compañía en servidor. No aceptar como autoridad `CompanyId`, usuario, operador ni unidad arbitrarios del cliente.
- **FR-013**: Toda lectura/escritura de datos operativos debe contar con estados finitos de carga, vacío, conflicto, error y reintento seguro.
- **FR-014**: Conservar el diseño visual, navegación y controles MAUI existentes salvo los cambios de jerarquía y acciones descritos aquí.
- **FR-015**: No modificar grants, datos de cuentas reales ni ambientes de producción. DEV usa datos sintéticos y preflight autorizado antes de persistencia.

## Casos límite

- El usuario no tiene operador vinculado, asignación pendiente, unidad, compañía RUTTO autorizada o jornada activa.
- La asignación se cancela o se consume desde otro dispositivo antes de iniciar.
- Dos dispositivos solicitan a la vez iniciar, pausar, esperar o finalizar.
- Se pierde conectividad entre la confirmación local y el acuse del servidor, y el reintento debe ser idempotente.
- La app se cierra o reinicia con eventos en cola local.
- La cola contiene transición dependiente de una acción rechazada o la sesión expiró antes de sincronizar.
- Se inicia pausa con espera abierta, o espera con pausa abierta, y se cancela la confirmación.
- Finalización con estado secundario abierto o transición de pausa/espera sin conexión. La pantalla Incidencias permanece como está.
- API/DB responde conflicto de estado, permiso denegado, timeout, respuesta malformada o error recuperable.

## Entidades de dominio

- **Usuario autenticado**: `security.Users`, identidad/`Name` originados del token y sesión validada.
- **Compañía**: `security.GeneralCompanies`, `Name` bajo contexto RUTTO autorizado.
- **Operador/unidad asignados**: relaciones de operación existentes y delimitadas por compañía.
- **Jornada**: ciclo operativo de un operador/unidad con inicio, fin y estado persistido.
- **Evento de jornada**: transiciones de jornada, pausa y espera con hora ocurrida/recibida y contexto de jornada, viaje, operador y unidad. Los tipos son InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada. La incidencia sigue en la pantalla existente y queda fuera de este alcance.
- **Cola offline**: acciones locales con orden, estado de sincronización, clave idempotente y causa de bloqueo. Solo se almacena lo mínimo necesario y se limpia al confirmar o cerrar sesión según política aprobada.

## Criterios de éxito

- **SC-001**: En todos los casos de prueba, nombre, compañía y unidad coinciden con datos autorizados; ausencia de unidad presenta exactamente el texto requerido.
- **SC-002**: Cada estado de flujo muestra solo las acciones permitidas y ninguna transición inválida se confirma.
- **SC-003**: En pruebas de concurrencia, reintento y pérdida de respuesta se persiste como máximo una transición/evento por clave idempotente.
- **SC-004**: En la suite de replay, el 100% de operaciones elegibles conserva su orden causal, recibe un único acuse para cada operationId y no pierde items ante reinicio o timeout; los conflictos quedan visibles sin descarte silencioso.
- **SC-005**: Toda transición de jornada/pausa/espera confirma tiempo, operador, unidad y compañía desde server/DB y conserva separación de compañías.
- **SC-006**: En Registro de jornada, las acciones primarias no se enciman ni se muestran controles fuera del estado actual; se verifica en Samsung físico y el simulador iPhone con tamaños registrados.

## Clarificaciones

- **Q1**: ¿Qué registro debe considerarse una jornada asignada para habilitar “Iniciar jornada”? → PO: un viaje programado con una Jornada Abierta vinculada, que se activa al tocar “Iniciar jornada”. El chofer solo puede tener una Jornada abierta a la vez.
- **Q2**: ¿Qué eventos y secuencia usar para el flujo? → PO: usar el diagrama adjunto y estos nombres estables: InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada. InicioJornada solo inicia la asignación; pausa/espera requiere cerrar el estado opuesto si está abierto; FinJornada, tras confirmación, cierra primero cualquier pausa/espera y luego registra el fin. Cancelar una confirmación no modifica el estado.
- **Q3**: ¿Cómo se comporta Reportar incidencia desde Registro de jornada y qué hacer con el aviso Web de jornada abierta? → PO: aprueba que Reportar incidencia solo esté disponible con jornada activa, abra la pantalla Incidencias existente, conserve al regresar el estado de jornada/pausa/espera y actualice el contador al reflejar el registro completado. No se modifica el formulario ni el guardado de Incidencias. El PO confirma que Web ya muestra el aviso de jornada abierta, por lo que Web y su texto vigente quedan intactos. El snapshot local no permitió corroborar el guard en UI; el preflight verificará la garantía del backend que Mobile reutilizará.

## Supuestos a validar en PLAN/preflight

- La app es .NET MAUI y conserva el sistema de autenticación y la política `my-screens` de SPEC08.
- SPEC06 dejó eventos y transiciones de captura fuera de alcance. No hay contratos móviles de operación implementados documentados. Plan debe inventariar APIs/SP existentes y decidir el gap mínimo; no se asume disponibilidad por existir tablas.
- El esquema migrado contiene Jornada/Viaje/EventoJornada, pero `Jornada.InicioEn` se usó previamente como fecha programada de salida. El plan debe resolver esa diferencia antes de proponer persistencia.
- La pantalla Incidencias permanece fuera de alcance y no se modifica. Desde Registro solo se actualiza la ubicación del enlace a la ruta existente.
- El material adjunto define flujo funcional, no una nueva referencia de diseño; conservar UI vigente en lo no afectado.







