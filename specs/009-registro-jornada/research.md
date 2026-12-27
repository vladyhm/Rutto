# Research — SPEC 09 Registro de jornada

## Hechos comprobados en el repositorio local

1. RuttoApp/Rutto/Screens/DemoPages.cs implementa RegistroJornadaPage con datos estáticos; no consume API operativa. RuttoApp/Rutto/Models/DemoState.cs conserva operador, unidad, compañía e incidencias ficticios.
2. El cliente MAUI tiene AuthApiService y AuthSessionService. El csproj no declara dependencia SQLite/offline.
3. La migración db/migrations/001_rutto_schema.up.sql define Jornada (InicioEn requerido, FinEn nullable, Estado), Viaje (horas programadas/reales) y EventoJornada (OcurridoEn, RecibidoEn, tipo, observación y coordenadas opcionales). 
4. db/procedures/rutto/operacion/jornada/catalog.sql incluye Operacion_Jornada_List, con autorización Catalog_RequireAdministrator.
5. db/procedures/rutto/operacion/viaje/catalog.sql incluye Operacion_Viaje_Confirm y Operacion_Viaje_List. Confirm crea Journey Abierta y Viaje Programado atómicamente; conflicto actual valida traslape de horarios, no máximo una Jornada abierta por operador con independencia del intervalo.
6. db/procedures/rutto/operacion/evento-jornada/catalog.sql tiene lectura autorizada por administrador. No existe escritura/transición móvil en el inventario de SP local.
7. El PO señaló `D:\Proyectos\API_dev` como source API. En la inspección estática del árbol principal se encontró RuttoCatalogController/Repository administrativos, no endpoints de Jornada/operación de chofer. El worktree tenía cambios preexistentes y no se modificó.
8. PO identifica Users.Name y GeneralCompanies.Name para mostrar. No se consultó DB ni se verificaron filas DEV.

## Decisiones

- Asignación pendiente es un Viaje Programado con una Jornada Abierta vinculada al chofer autenticado. Cada chofer tiene como máximo una Jornada abierta.
- La programación del viaje es distinta del inicio operativo; un comando de inicio registra el hecho actual y no se ejecuta al entrar.
- Reusar Jornada/Viaje/Evento y SP de lectura/programación solo si la autorización/semántica coincide. Los SP actuales requieren Administrador, insuficiente para chofer móvil.
- Comandos móviles necesitan una política de chofer RUTTO. El SP verifica identidad, compañía, vínculo, unicidad, transición y dedupe.
- Incidencias queda sin cambios. En Registro solo se mueve el enlace y se abre el route existente.
- T004 selecciona como candidato `sqlite-net-pcl` 1.11.285 para almacenamiento local y cifrado AES-GCM de los payloads sensibles; el package reporta compatibilidad con Android/iOS y licencia MIT. El proyecto no lo tenía instalado y no se agregó durante el preflight.
- No usar SQLCipher en esta fase: SQLitePCLRaw 3.0 depreca sus paquetes de cifrado gratuitos. El cifrado de aplicación evita añadir esa distribución nativa.
- Guardar la llave de cifrado mediante almacenamiento seguro del SO. MAUI SecureStorage usa preferencias cifradas en Android y Keychain en iOS. Microsoft advierte que Keychain puede sincronizar valores mediante iCloud Keychain, por lo que si se requiere llave estrictamente no sincronizable, el provider iOS debe crear el item Keychain con sincronización desactivada. El payload local no se escribe en claro si la llave no está disponible.
- La DB local guarda solo índices/estado mínimo en claro. IDs operativos, estado del snapshot y contenido de cada acción se serializan y cifran con AES-GCM. No se almacena bearer/refresh token ni contraseña en SQLite. Excluir el archivo de backup móvil y limpiar/resolver cache por usuario/sesión.

## Alternativas consideradas

- Estado únicamente local para inicio: rechazado por reinicio, reintentos y concurrencia.
- Reutilizar lectura administrativa para chofer: rechazado por policy actual.
- Company/operator/unit arbitrarios desde request como autoridad: rechazado por aislamiento de compañía.

- Replay sin idempotency key: rechazado por posible duplicación de eventos al perder respuesta HTTP.

## Fuentes del preflight T004

- Microsoft Learn, [Secure storage en .NET MAUI](https://learn.microsoft.com/dotnet/maui/platform-integration/storage/secure-storage): Android cifra valores de SecureStorage con AES-256-GCM. En iOS, Keychain puede sincronizar valores mediante iCloud Keychain; el comportamiento no se controla desde MAUI. SecureStorage está diseñado para valores pequeños, así que solo se propone guardar la llave AES allí, no el contenido SQLite.
- NuGet, [sqlite-net-pcl 1.11.285](https://www.nuget.org/packages/sqlite-net-pcl): metadata declara compatibilidad desde .NET 8 y .NET Standard 2.0. Esto apoya la candidatura para el target MAUI actual, pero no sustituye el build de Android/iOS.
- SQLitePCLRaw, [opciones de cifrado](https://github.com/ericsink/SQLitePCL.raw/wiki/SQLite-encryption-options-for-use-with-SQLitePCLRaw): desde SQLitePCLRaw 3.0 los bundles de cifrado incluidos sin costo están deprecados. Por eso se eligió cifrado AES-GCM del payload a nivel de aplicación en vez de afirmar cifrado de página completa de SQLite.

El resultado de T004 es una decisión de diseño para implementar, no una prueba de seguridad ni de compatibilidad en Android/iOS. Deben verificarse en runtime la creación/lectura de la llave, el cifrado/descifrado, el backup/restore y la política iOS de sincronización antes de usar la cola para operaciones reales.

## Preflight de implementación pendiente

Validar schema, estados, constraints, filas abiertas, policies y procedures de DB DEV; comprobar la unicidad de Jornada que el PO indica vigente en Web; probar en Android/iOS el candidate SQLite y el provider de llave. T004 fue investigación documental/local. T002 sigue bloqueado porque el loopback configurado en SECRETS no responde. No se consultó DB ni se expusieron secretos.


## Verificación de la validación Web solicitada

En RuttoWeb/src/app/features/operations/trip-scheduling/trip-scheduling.component.ts el formulario solo valida selección de operador/ruta/unidad y que fin sea posterior a inicio; luego llama confirmTrip. RuttoOperationApiService confirma mediante POST sin consultar una Jornada abierta. En db/procedures/rutto/operacion/viaje/catalog.sql Operacion_Viaje_Confirm toma applock por compañía y rechaza traslapes de intervalos de Viaje para operador o unidad, pero no consulta Jornada.FinEn IS NULL por operador. El snapshot local no demuestra la regla. El PO confirma que Web ya la hace. El API/runtime no está localizado y puede contenerla. No se cambiará RuttoWeb. Preflight debe ubicar y confirmar backend antes de que Mobile dependa de ese control.



