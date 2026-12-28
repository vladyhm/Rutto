# Contrato propuesto — RUTTO Mobile Jornada (SPEC09)

## Estado

Rutas propuestas, no confirmadas como existentes. En repo local no está el checkout del API. API owner debe inventariar controller, DTO y policies antes de crear duplicados. CompanyId, UserId, ApplicationId y OperadorId se derivan de sesión y DB.

## Consultar jornada actual

GET /api/rutto/mobile/jornada/actual

Bearer obligatorio. Retorna perfil/compañía, unidad y máximo una asignación. Ejemplo ilustrativo sintético:

{
  "user": { "name": "Chofer QA" },
  "company": { "name": "Empresa QA" },
  "assignment": {
    "jornadaId": "901",
    "viajeId": "1301",
    "jornadaState": "Abierta",
    "tripState": "Programado",
    "unit": { "id": "88", "label": "Unidad QA" },
    "scheduledStart": "2026-12-24T09:00:00-06:00",
    "startedAt": null,
    "finishedAt": null,
    "flowState": "assigned"
  },
  "incidentCount": null,
  "allowedActions": [ "InicioJornada" ]
}

Sin vínculo elegible devuelve assignment null, unit null y allowedActions vacío. La UI presenta “Sin unidad asignada al momento”. `incidentCount` representa el total autorizado de incidencias de la jornada vigente y se vuelve a consultar al regresar de la ruta existente de Incidencias. Mientras T003 no identifique una fuente autorizada, el endpoint devuelve `null`, que significa conteo no disponible, y la UI no lo presenta como cero. Si la API actual obtiene el conteo por otro recurso, el preflight documenta esa consulta para reutilizarla. El contrato no debe divulgar existencia de otra compañía.

## Eventos y reglas

| Evento | Regla |
|---|---|
| InicioJornada | Solo asignación pendiente Viaje Programado + Jornada Abierta sin inicio. |
| InicioPausa | Jornada activa. Si espera está abierta, confirmar y registrar FinEspera antes. |
| FinPausa | Solo pausa abierta. |
| InicioEspera | Jornada activa. Si pausa está abierta, confirmar y registrar FinPausa antes. |
| FinEspera | Solo espera abierta. |
| FinJornada | Si pausa/espera está abierta, confirmación; cerrar estado secundario antes del fin en la misma transición. |

## Aplicar transición

POST /api/rutto/mobile/jornadas/{jornadaId}/actions

Body propuesto:

{
  "operationId": "UUID",
  "action": "InicioJornada | InicioPausa | FinPausa | InicioEspera | FinEspera | FinJornada",
  "occurredAt": "2026-12-24T09:02:15-06:00",
  "closePreviousState": false
}

Response 200 confirma operationId, evento y flowState actualizado. Repetir el mismo operationId devuelve resultado previo, sin escrituras duplicadas. 409 indica estado/concurrencia incompatible; 404 no revela recurso fuera de scope; 400 forma inválida; 401/403 sesión o policy; 503 indisponibilidad transitoria. RecibidoEn lo asigna server. No aceptar company/operator/unit en body.

Al iniciar pausa/espera con el otro estado abierto, closePreviousState true solicita la transición compuesta. Sin confirmación devuelve 409 con estado actual. Finalizar con estado secundario abierto también requiere closePreviousState true y cierra estado/jornada atómicamente, devuelve resumen.

## Navegación a Incidencias

Con jornada activa, la tarjeta superior muestra la entrada a la ruta Incidencias existente. Sin jornada activa, la acción no está disponible. Este contrato no agrega escritura ni mutación de incidentes. Al volver a Registro de jornada, consultar nuevamente el estado y el total de incidencias, para conservar pausa/espera/jornada y reflejar un eventual registro realizado en la pantalla existente.

## Cola offline

La app reenvía solo InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada en orden causal con el mismo operationId y occurredAt. Mantiene item local no confirmado y solo elimina/marca sincronizado ante recibo server. Sesión vencida pausa transmisión hasta reautenticación. Conflictos quedan visibles y no se reordenan ni se descartan silenciosamente.

## Frontera DB

Controller aplica política de operador RUTTO y adapta HTTP. Repository usa CommandType.StoredProcedure. SP verifica usuario-operador-compañía, viaje asignado, journey abierta, máximo una jornada abierta, tipo exacto InicioJornada, InicioPausa, FinPausa, InicioEspera, FinEspera y FinJornada, estado, hora, concurrencia y dedupe bajo transacción. Nada de SQL CRUD inline para operaciones.




