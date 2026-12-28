# SPEC06 · Evidencia de horarios en DEV

Consulta de solo lectura en `MarVirtualDb_Dev`, 2026-12-28, hora de México. Alcance limitado a la compañía de JOR-10094, identificada en la pantalla. Sin nombres, coordenadas ni credenciales.

| Jornada | Inicio del resumen (hora local) | Fin almacenado (UTC) | Inicio del evento en México | Fin del evento en México | Duración por eventos |
|---|---|---|---|---|---|
| JOR-10095 | 28 dic 10:47 | — | 28 dic 10:47 | — | Abierta |
| JOR-10094 | 29 dic 17:26 | 28 dic 16:43:04 | 27 dic 17:27 | 28 dic 10:43 | 17 h 16 min |
| JOR-10093 | 27 dic 16:41 | 27 dic 23:21:24 | 27 dic 16:44 | 27 dic 17:21 | 37 min |
| JOR-10092 | 28 dic 16:10 | 27 dic 22:30:33 | 27 dic 16:18 | 27 dic 16:30 | 12 min |

Los campos `OcurridoEn` y `RecibidoEn` son casi simultáneos en los eventos consultados. La definición activa de `RUTTO.Operacion_Mobile_Jornada_Apply` inserta `@OccurredAtUtc` y `SYSUTCDATETIME()`, y guarda `FinEn = @OccurredAtUtc`. El inicio programado de la jornada usa hora local según SPEC06. El resumen de JOR-10094 y JOR-10092 no coincide cronológicamente con el fin; no se modificaron filas.

RuttoWeb convierte eventos y fin UTC a `America/Mexico_City` y conserva el inicio programado como hora local. En Safari se comprobó JOR-10094 con 17:27, 10:43 y total 17 h 16 min según eventos. Build Angular correcto. Queda por investigar por qué los inicios programados de las jornadas señaladas difieren de sus eventos.

## Maps

La clave de SECRET coincide con la configuración local. Una prueba temporal en `localhost:4200` dibujó el mapa; la aplicación abierta desde la IP de la red produjo `RefererNotAllowedMapError`. No se modificaron claves ni restricciones. En la consola consultada de MarVirtual no se encontró una clave activa o borrada para identificarla. No se llamó Google Routes.

El PO confirmó posteriormente la rotación de SEC-01. No se consultó ni registró el valor nuevo.

## Investigación de inicios programados

La consulta de `MarVirtualDb_Dev` confirmó que `Jornada.InicioEn` coincide exactamente con `Viaje.InicioProgramadoEn` en ambos casos. El procedimiento activo `Operacion_Viaje_Confirm` copia el parámetro `@InicioProgramadoEn` a ambas tablas. El procedimiento móvil registra el inicio real en `Viaje.InicioRealEn` y el evento, sin cambiar el inicio programado.

| Jornada / viaje | Inicio programado México | Inicio real México | Fin real México |
|---|---|---|---|
| JOR-10092 / 10066 | 28 dic 16:10 | 27 dic 16:18 | 27 dic 16:30 |
| JOR-10094 / 10068 | 29 dic 17:26 | 27 dic 17:27 | 28 dic 10:43 |

Las tablas no son temporales, no tienen CDC ni triggers en DEV. No se pudo determinar quién eligió las fechas programadas. Se comprobó que trasladar ambos horarios a los inicios reales conservando sus 90 minutos previstos produciría solapamientos, incluso entre las dos propuestas. Se conservaron los datos. El listado identifica ahora el campo como inicio programado.
