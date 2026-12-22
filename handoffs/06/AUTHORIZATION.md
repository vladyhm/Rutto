# SPEC06 · autorización de coordinación Faro 09 ↔ Tribu 09

**Fecha:** 2026-12-16  
**Origen:** instrucción explícita y permanente del PO en esta conversación.  
**Estado:** AUTORIZACIÓN REGISTRADA LOCALMENTE · continuidad verificada en la ejecución programada del 2026-12-20.

El PO autoriza de forma permanente la comunicación bidireccional entre Faro 09 y Tribu 09 para SPEC06, sin aprobación nueva por mensaje o ID de tarea, para:

- solicitar y corregir tablas de seguimiento;
- enviar órdenes de coordinación;
- despachar tareas ya autorizadas;
- comunicar resultados.

Esta autorización no inicia trabajo técnico ni modifica los límites técnicos o decisiones del SPEC. Las próximas ejecuciones manuales o programadas de Task SPEC deben aplicar esta autorización y verificar la continuidad.

## Límites y verificación

- El handoff operativo de SPEC06 es `handoffs/06/CURRENT_TASK.md`; este archivo conserva la autorización permanente, no sustituye el seguimiento vigente.
- En el ciclo del 2026-12-16 se envió al hilo Tribu de SPEC06 una solicitud correctiva, turno `01a28148-18f7-7ea3-87ef-00d091811d35`; el Coordinator respondió y publicó tabla global corregida. No se inició trabajo técnico.
- El hilo «Tribu» vigente se identificó como el de SPEC06. La autorización se incorporó al prompt de la automatización `e2d0a1af-04e5-4ce9-b22b-48c7bf75cf24`, ya retargeteada a SPEC06; aún falta verificarla en la siguiente ejecución programada.
- Para cada ciclo de SPEC06, aplicar la autorización, verificar la tabla actual y los mensajes posteriores del hilo Tribu antes de despachar.
- **Continuidad comprobada (2026-12-20):** la ejecución programada de Faro aplicó el alcance SPEC06, leyó el seguimiento y consultó el hilo Tribu vigente. No se realizó despacho porque no había acción interna lista sin decisiones/prerequisitos pendientes del PO. Registro de ciclo en `CURRENT_TASK.md`.
