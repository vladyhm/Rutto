# Modelo de datos — SPEC 09 Registro de jornada

## Entidades persistentes existentes

| Entidad | Campos relevantes | Uso |
|---|---|---|
| security.Users | Id, Name | Identidad del token y nombre mostrado. No aceptar UserId de body como autoridad. |
| security.GeneralCompanies | Id, Name | Company resuelta por la sesión RUTTO y autorizada en API. |
| RUTTO.Operador | OperadorId, CompanyId, NombreCompleto, UserId, Activo | Vínculo del usuario autenticado a chofer. El nombre visible solicitado viene de Users.Name. |
| RUTTO.Unidad | UnidadId, CompanyId, CodigoUnidad, Placas, Activa | Unidad de jornada asignada. Sin unidad, nota UI exacta requerida. |
| RUTTO.Jornada | JornadaId, CompanyId, OperadorId, UnidadId, InicioEn, FinEn, Estado | Una abierta por operador (FinEn nulo) como máximo. Una Jornada Abierta ligada al viaje pendiente habilita “Iniciar jornada”. Evento de inicio real es posterior y distinto. |
| RUTTO.Viaje | ViajeId, CompanyId, JornadaId, RutaId, Estado, horario programado y real | Viaje Programado enlazado a Jornada Abierta representa asignación pendiente. |
| RUTTO.EventoJornada | EventoId, CompanyId, JornadaId, ViajeId, TipoEvento, OcurridoEn, RecibidoEn, Observacion, Latitud/Longitud | Log append-only de InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada. Se requiere operationId persistente único por CompanyId para dedupe; el esquema actual no muestra esa columna. |
| Incidencias existentes | Solo se consulta/abre la ruta existente desde la tarjeta; SPEC09 no modifica su UI ni su persistencia. |
| SQLite móvil: JornadaOperationOutbox | No existe localmente | Tabla local para acciones no confirmadas: operationId, secuencia y estado/reintentos mínimos en claro; payload con JornadaId/ViajeId, tipo, hora ocurrida y closePreviousState cifrado AES-GCM. Reproduce acciones en orden hasta acuse. |
| SQLite móvil: JornadaStateCache | No existe localmente | Una fila por scope autenticado con snapshot de jornada/asignación/unidad/contador y hora de lectura cifrado AES-GCM. Es cache no autoritativa para UI offline y se reconcilia con API. No guarda contraseña ni token. |

## Relaciones y reglas

- User resuelve una relación operativa RUTTO activa. Sin vínculo o con vínculo ambiguo se deniega sin inferir el chofer.
- Los datos pertenecen a CompanyId autenticado. Todas las relaciones y lecturas verifican compañía en server/DB.
- Asignación pendiente = Viaje Programado + Jornada Abierta ligada, sin FinEn, para el chofer autenticado.
- Restricción PO: máximo una Jornada abierta (FinEn IS NULL) por CompanyId/OperadorId, incluso frente a requests simultáneos.
- En inicio se registra EventoJornada y se actualiza Viaje.InicioRealEn con el tiempo real. Jornada.InicioEn conserva el inicio programado asignado por SPEC06.
- Pausa y espera derivan del último evento start/end validado, jamás simultáneas.
- Finalizar con pausa/espera abierta requiere confirmar y cerrar estado secundario y Jornada en una transacción.
- Decisión PO 2026-12-26: al registrar `FinJornada`, guardar `RUTTO.Jornada.Estado='Finalizada'` y `FinEn` con el mismo `OcurridoEn`; no se inventa valor terminal de Viaje.
- La ruta Incidencias se abre desde Registro solo con jornada activa. Al regresar, la app vuelve a consultar estado y contador. El registro y sus efectos quedan fuera de SPEC09.
- Cada comando transmite operationId UUID estable. El servidor/SP deduplica por CompanyId + operationId. El esquema local no muestra esa columna; si el preflight de DEV confirma que no hay mecanismo equivalente, proponer columna nullable operationId en EventoJornada y unique filtered index para valores no nulos; filas históricas siguen nulas. No es una tabla nueva.
- OcurridoEn representa reloj del dispositivo y RecibidoEn lo fija server. Tolerancia/reloj futuro requiere definir política en preflight.
- Registro de incidencias permanece fuera de SPEC09. La pantalla de Registro solo relee estado y contador autorizados al volver; esto no habilita edición ni captura de incidencias desde esta pantalla.

## Cambios de esquema potenciales y preflight real

El PO autorizó implementar en DEV de la Mac y preparar la DB para pruebas. No se crearán nuevas tablas de servidor. El preflight en `MarVirtualDb_Dev` confirmó que faltan `EventoJornada.OperationId` y una restricción única por compañía/operador para `FinEn IS NULL`. Migration 003 fue aplicada y verificada el 2026-12-26: columna nullable `uniqueidentifier` e índice único filtrado por compañía activos; filas históricas siguen nulas. Migration 004 debe abortar ante duplicados y no se aplicará hasta que el PO concilie el grupo agregado con dos jornadas abiertas. No se cambiarán filas existentes por inferencia.

Conteos agregados observados en DEV: Jornada `Abierta` 2; Viaje `Programado` 2; cero EventoJornada. El PO definió `Jornada.Estado='Finalizada'` para el evento de cierre. Una consulta de catálogo de objetos con nombre Incidencia/Incident no encontró tablas, vistas ni SP, por lo que el contador no tiene fuente autorizada identificada. El contrato API mantiene `incidentCount=null` hasta localizarla.

El cliente SQLite usa `sqlite-net-pcl` y AES-GCM para payloads con llave protegida por SO; faltan pruebas del provider en iOS.




