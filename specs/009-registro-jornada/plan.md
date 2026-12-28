# Plan de implementación — SPEC 09 Registro de jornada

**Branch**: 009-registro-jornada | **Fecha**: 2026-12-24 | **Spec**: [spec.md](spec.md)

## Resumen

Ampliar RUTTO Mobile con una pantalla alimentada por el contexto autenticado y un flujo persistente de jornada. Un viaje programado con una Jornada Abierta vinculada se muestra como asignación pendiente; el chofer inicia esa jornada explícitamente. El flujo activo administra pausa, espera y finalización, y navega a Incidencias existente, con una sola Jornada abierta por chofer. Las operaciones sin red se encolan localmente y se sincronizan con idempotencia. Se reutilizan tablas y procedimientos existentes cuando su política de autorización y semántica sean compatibles. La funcionalidad operativa nueva se expone solo mediante API, con reglas de dominio en procedimientos SQL versionados.

## Contexto técnico

- Lenguaje: C# / .NET MAUI (.NET 11; targets Android/iOS del proyecto, más Mac Catalyst y Windows).
- Dependencias: MAUI, HttpClient, autenticación/sesión existente. T004 seleccionó un candidato de almacenamiento offline durable y cifrado tras revisar documentación y metadata local. El paquete/provider aún no se integra ni se prueba en los dispositivos.
- Persistencia: SQL Server con RUTTO.Jornada, Viaje, EventoJornada, Operador, Unidad y security.Users / GeneralCompanies.
- Existente en `D:\Proyectos\Rutto`: tablas Jornada/Viaje/Eventos y SP de consulta/programación. El PO eligió `D:\Proyectos\API_dev` como source del API. En revisión estática, el API expone catálogos RUTTO administrativos, pero no rutas de jornada/transiciones de operador. El worktree del API tiene cambios locales preexistentes y debe preservarse.
- Pruebas: unitarias de estados/cola, contrato API, builds MAUI Android/iOS, smoke en Samsung y iPhone cuando estén disponibles, QA independiente L3 para persistencia, aislamiento, concurrencia, offline y replay.
- Entorno: DEV únicamente. El API y los cambios de DB se desarrollarán/versionarán y se desplegarán al entorno DEV alojado en la Mac para las pruebas. Endpoint DEV de la app indicado previamente: `https://api-dev-rutto.mar-virtual.com:8443/api/`. La instancia/nombre de DB y el mecanismo de despliegue en Mac se verificarán en preflight antes de cualquier publicación o ejecución de DDL.
- Restricciones: cliente sin conexión DB y sin enviar como autoridad compañía/usuario/operador/unidad; API deriva claims; SP versionados son autoridad de reglas, aislamiento, concurrencia y atomicidad. Operaciones offline no se dan por sincronizadas sin recibo del servidor.


## Verificación constitucional

- Clasificación L3 por persistencia, privacidad, aislamiento de compañía, concurrencia, transiciones y cola offline.
- Antes de desarrollo se requieren casos ejecutables por criterio, preflight del API y DB DEV, ambiente y destino documentados, fixtures sintéticos, rollback y QA independiente.
- La API y DB determinan company/user/operator; la regla exige máximo una Jornada con FinEn nulo por chofer.
- Se reutiliza esquema/SP si la semántica es compatible. Cualquier migración se diseña con rollback y recibe autorización separada antes de aplicarse.
- Gate de inicio: el viaje programado con Jornada Abierta es asignación pendiente; el evento de inicio operativo es distinto. Confirmar en DEV la semántica de Estado y hora de inicio.

- Gate de API: source confirmado por el PO en `D:\Proyectos\API_dev`, con cambios locales preexistentes. Antes de editar, inventariar policies/DTOs y preservar el worktree. Toda API de esta SPEC quedará en el segmento RUTTO: namespaces/paths dedicados a RUTTO y rutas `/api/rutto/...`. No crear host API alterno. Los scripts SQL existentes de RUTTO viven en `D:\Proyectos\Rutto\db`.
- Despliegue: tras autorización de SPEC y preflight, compilar/publicar la API DEV a la Mac y aplicar solo scripts versionados de RUTTO a la DB DEV de la Mac. Verificar identidad del target, backup/rollback, health endpoint y smoke antes de conectar Samsung/iPhone. Ningún destino de producción.
- Desarrollo autorizado por PO en DEV, con pruebas de datos sintéticos y despliegue de API/DB al entorno DEV Mac. Preflight read-only en SSMS confirmó `MarVirtualDb_Dev` por túnel. La unicidad abierta detectó un grupo con 2 jornadas para el mismo operador; migration 004 debe esperar decisión de conciliación PO. Migration 003 de idempotencia está preparada pero no aplicada. El conteo de incidencias no tiene origen identificado.

## Arquitectura y decisiones

1. Contexto actual: API toma identidad de claims y resuelve Users.Name, GeneralCompanies.Name, Operador, unidad y asignación. Consulta limitada a la compañía, aplicación y usuario autenticados. Sin asignación válida, pantalla vacía y texto exacto para unidad ausente.
2. Máquina de estados: asignación pendiente = Viaje Programado + Jornada Abierta ligada al chofer y FinEn nulo. Iniciar, pausa/espera y fin se confirman por API. Reportar incidencia solo navega a la ruta existente con jornada activa. Al regresar se consulta de nuevo el estado y el contador de incidencias. Los eventos append-only registran ocurrencia/recepción. Estado UI deriva de resultado API y eventos, no de bandera local.
3. Jornada única abierta: el PO indica que Web ya impide una segunda Jornada abierta. El SP local `Operacion_Viaje_Confirm` comprueba traslapes de horario, no una segunda Jornada abierta no traslapada por operador. El control puede residir en la API u otra regla DEV que falta verificar. No se tocará RuttoWeb. T001/T002 verifican el guard real DEV y Mobile lo reutiliza. Si falta garantía en DB, se propondrá un índice único filtrado sobre CompanyId/OperadorId con FinEn nulo como objeto de esquema, sujeto a revisión y autorización, no una tabla nueva.
4. API: contrato propuesto en contracts/mobile-jornada-api.md. Una consulta actual y una transición idempotente de jornada/pausa/espera. Son propuestas, no rutas existentes confirmadas. El source elegido es `D:\Proyectos\API_dev`; código nuevo exclusivamente bajo el segmento RUTTO, con rutas `/api/rutto/...`. Su controller actual de catálogos usa policy administrativa y no reemplaza la policy de chofer necesaria. La pantalla Incidencias no cambia y no se implementa su escritura/persistencia. Reusar autenticación y bearer vigentes y exigir que la ruta my-screens registro-jornada siga autorizada. JornadaApiService no debe recibir tokens en View; el servicio de sesión coordina bearer/refresh por una interfaz interna. API usa policy específica de chofer RUTTO.
5. SQL: no crear nuevas tablas de servidor. Reutilizar RUTTO.Jornada, Viaje y EventoJornada. Agregar SP móviles para consulta y transiciones atómicas/idempotentes. DB valida vínculo user-operador, compañía, asignación, tiempo y estado. Migration 003 para OperationId único por compañía está aplicada en DEV. Migration 004 para unicidad abierta sigue bloqueada por una duplicidad existente. API hace auth HTTP, adaptación y orquestación. El PO decidió que FinJornada persista `Jornada.Estado='Finalizada'`.
6. Incidencias: la tarjeta se ubica en Registro de jornada y solo permite navegar con jornada activa. Al volver, la pantalla consulta estado y contador desde la fuente API autorizada que el preflight identifique. La pantalla Incidencias y su registro quedan sin cambios.
7. Offline: SQLite móvil con tabla de outbox para transiciones pendientes y una fila de snapshot autorizado para estado más reciente; no tabla por tipo de evento. Candidate `sqlite-net-pcl` 1.11.285. Cifrar con AES-GCM los payloads de snapshot/acciones antes de persistir; guardar la llave con protección del SO. No almacenar contraseñas ni tokens. T004 registra que MAUI SecureStorage en iOS puede sincronizar Keychain vía iCloud; si se requiere aislamiento estricto, implementar provider iOS con Keychain no sincronizable. El snapshot solo guía UI offline y se reconcilia con el servidor. Persistir operationId en servidor mediante mecanismo idempotente vigente, o proponer migration versionada de columna/índice en EventoJornada solo si el preflight confirma que falta y PO aprueba DDL. Reintentar sin reordenar eventos dependientes. Conflicto se muestra y conserva para recuperación. Sesión expirada requiere reautenticación; solo acuse del server elimina de cola.
8. UI: reemplazar DemoState en RegistroJornada. Mostrar nombre, compañía, unidad; “Finalizar jornada” reemplaza botón actual de Incidencias en Acciones de ruta; “Reportar incidencia” pasa a tarjeta superior morada. Mostrar acciones válidas y confirmaciones del diagrama. Mantener estilos restantes.

## Estructura prevista

RuttoApp/Rutto/Models/ para contexto, estados y cola.
RuttoApp/Rutto/Services/ para API operativa y sincronizador.
RuttoApp/Rutto/Screens/DemoPages.cs para RegistroJornada y acciones.
RuttoApp.Tests/ para estados, idempotencia de UI/cola y contratos.
db/procedures/rutto/operacion/jornada/ para estado/transiciones.
db/procedures/rutto/operacion/evento-jornada/ para escrituras y dedupe.
specs/009-registro-jornada/contracts/mobile-jornada-api.md.
handoffs/09/ para estado y reportes L3.

La fuente API está fuera del árbol local y requiere localizarla en preflight. No crear host API alterno ni asumir ruta externa.

## Bloques y pruebas

- B1 contexto: usuario, company, operador/unidad, viaje/Jornada y casos sin asignación/error/aislamiento.
- B2 inicio/final: transiciones permitidas, solo una jornada abierta, concurrencia e idempotencia.
- B3 pausa/espera/enlace a Incidencias: cierre anterior, no superposición, navegación y regreso con estado reconsultado.
- B4 offline/replay: almacenamiento cifrado y durable, restart, orden causal, expiración, reintentos y acuses.
- Cada bloque conserva PASS/FAIL/PARTIAL/BLOCKED, build, entorno, productor y evidencia. Tester L3 debe ejecutar independiente. PO se encarga de pruebas físicas iPhone según instrucción vigente.

## Rollback

Antes de writes DEV confirmar API/DB exactas, policy, schema, estados, unicidad de jornadas abiertas, SPs y replay de transiciones. Preparar reversión de procedimientos/índice sin pérdida de eventos. Probar solo con fixtures sintéticos. No hay mutación, despliegue ni build en esta fase SDD.

## Complexity tracking

Sin excepciones constitucionales. API, transiciones y cola son L3. El repositorio API no está disponible localmente y es un gate de implementación.





