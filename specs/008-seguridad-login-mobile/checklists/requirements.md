# Specification Quality Checklist: Seguridad de Login para RUTTO Mobile

**Purpose**: Validar integridad y testabilidad de requisitos antes de planificar.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

## Contenido

- [x] Objetivo y alcance descritos desde el valor de seguridad/navegación.
- [x] Límites DEV, producción y secretos explícitos.
- [x] Historias y criterios de aceptación cubren Login y `my-screens`.
- [x] Las tres rutas autorizadas quedaron aclaradas por el PO.
- [x] Las tres discrepancias visuales de iPhone quedaron registradas con capturas y criterios AC-011–AC-014.
- [x] Política de transporte aclarada por el PO: HTTPS; URL DEV entregada y accesible.
- [x] TLS y publicación de rutas Auth revalidados; payload `my-screens` autenticado y permisos siguen pendientes.
- [x] Permisos solicitados limitados a cuenta y tres rutas; se define condición de bloqueo por grants más amplios.

## Readiness

- [x] No quedan decisiones críticas de seguridad/transporte; queda preflight funcional autenticado.
- [ ] Cada criterio tiene caso, precondiciones y evidencia asignables.
- [ ] SPEC y permisos listos para planificar/desarrollar.

## Notas

El GET de Swagger a `192.168.3.182:15010` recibió conexión rechazada desde el entorno de trabajo el 2026-12-23. No se hicieron llamadas autenticadas ni cambios de permisos.
