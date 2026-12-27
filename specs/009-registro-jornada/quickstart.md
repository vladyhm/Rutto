# Quickstart de validación — SPEC 09

Guía futura. Sin implementación ni ejecución actual.

## Prerrequisitos

- SPEC aprobada. API source: `D:\Proyectos\API_dev`, API/DB DEV alojados en Mac y endpoint de app `https://api-dev-rutto.mar-virtual.com:8443/api/`. Identificar versión de API, host/instancia/base de DB y mecanismo autorizado de despliegue en Mac antes de publicar.
- API implementada dentro del segmento RUTTO y desplegada a DEV de la Mac. Scripts DB RUTTO versionados, aplicados únicamente a DB DEV de la Mac, con rollback y evidencia de target.
- Policies, esquema, estados, índices y SPs inspeccionados. Preflight/rollback registrado.
- Datos sintéticos en dos compañías con chofer sin asignación, chofer asignado, operador/unidad y jornadas en pausa/espera.
- Tester independiente y build identificada; Samsung para Developer smoke. iPhone lo valida PO según instrucción vigente.

## Casos de prueba

1. Login permitido, consultar actual. Comparar Users.Name, GeneralCompanies.Name, operador y unidad con fixtures. Sin unidad, texto exacto.
2. Sin asignación, mostrar vacío y ocultar botones de operación.
3. Viaje Programado + Jornada Abierta: mostrar solo Iniciar jornada. Iniciar, recargar y verificar evento real y estado.
4. Doble inicio y segundo dispositivo. Confirmar máximo una Jornada abierta para el chofer, sin duplicado.
5. Pausa/espera y transiciones inválidas. Cerrar la previa al iniciar la otra. Cancelar confirmación y comprobar que no hay transición parcial.
6. Desde la tarjeta Incidencias abrir la ruta existente y volver. Verificar que Registro reconsulta y conserva el estado de jornada autoritativo, sin probar ni modificar el registro de incidencia.
7. Finalizar sin estado secundario y con pausa/espera abierta, cancelar/confirmar; revisar fin/resumen.
8. Simular timeout antes/después del commit y reenviar mismo operationId, verificar una transición.
9. Modo avión, queue, reiniciar app, reconectar y validar cifrado, orden, replay, acuse, sesión expirada y conflicto recuperable.
10. Solicitudes cross-company/cross-user denegadas sin filtración.

## Evidencia

Registrar build/commit, API/DB target saneados en Mac, versión desplegada, plataforma/dispositivo/OS, identidad sintética, pasos, esperado/observado y capturas/logs sin secreto. Developer registra smoke; Tester ejecuta QA L3 independiente. No incluir tokens, passwords ni IDs reales.


