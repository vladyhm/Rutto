# Plan SPEC010 · RUTTO multiempresa y vínculo de operador

Estado IN_DEVELOPMENT · L3. Destino DEV con datos sintéticos. La candidata anterior requiere ajustes de autorización según la aclaración del PO y no está lista para publicar.

## Contexto técnico

- Angular en RuttoWeb, API .NET 8 y SQL Server en MarVirtualDb_Dev. El cliente móvil se integra desde su proyecto autorizado.
- El catálogo actual reutiliza POST/PUT de operadores. El selector consulta cuentas RUTTOAPP elegibles para la compañía de la sesión.
- Se reutiliza la autorización de pantallas existente. El preflight DEV identificó security.Screens Code=Operadores para RUTTO y security.RoleScreens. La pantalla activa tiene dos roles de la misma aplicación. Resolver por aplicación y código, comprobar el rol del usuario y su pertenencia a la compañía. El ID observado 1071 es local al entorno. Verificar la revocación en QA.
- El modelo y las relaciones se describen en [modelo-er-propuesta.md](modelo-er-propuesta.md) y [data-model.md](data-model.md). Contrato en [catalog-api.md](contracts/catalog-api.md).

## Comprobación de la Constitución

| Principio | Aplicación |
|---|---|
| Alcance | Solo vínculo de operador y sesión por compañía. Sin conceder pertenencia desde el modal. |
| Seguridad | Permiso de pantalla y compañía verificados en servidor en cada operación del vínculo. Mantener permisos de otros recursos. |
| Lógica en DB | Procedimientos verifican elegibilidad, unicidad y escritura atómica. API valida identidad, contrato y contexto. |
| DEV y reversión | Preflight de claves y asignaciones explícitas, scripts versionados, respaldo de procedimientos y rollback selectivo. Sin producción. |
| QA | Tester independiente con dos compañías sintéticas, revocación, concurrencia y regresión. |

## Fases

1. **Preflight de autorización**. Identificar en la fuente existente de permisos la pantalla y su relación efectiva con aplicación, rol y compañía. Verificar un usuario permitido y otro denegado con fixtures. Si no se puede comprobar, mantener el cambio bloqueado.
2. **Modelo y migración**. Revisar la candidata 003, inventariar relaciones y preparar asignaciones autorizadas explícitas. No inferir acceso web desde un operador ni habilitar todas las compañías. Respaldar definiciones y validar reversión antes de activar.
3. **Sesión y autorización**. Ajustar selección y renovación por compañía para RUTTO y RUTTOAPP. En operaciones de vínculo validar el permiso efectivo de pantalla sin exigir un rol fijo adicional. Mantener las reglas existentes de otros recursos. Revalidar permisos al operar. Validar los campos modificados en solicitudes mixtas y rechazar la operación completa si faltan permisos para cualquiera de ellos. El permiso de vínculo no amplía el alta ni la edición de otros campos.
4. **Vínculo**. Reutilizar catálogo de operadores, consulta de opciones elegibles y guardado transaccional. Angular incorpora selector opcional en alta/edición, confirmación al cambiar o quitar y estados de carga, error y lista vacía.
5. **Integración móvil**. Adaptar selección y renovación del cliente cuando haya más de una compañía. Resolver operador y jornada por usuario y compañía. No aceptar compañía libre en operaciones de catálogo.
6. **Verificación y entrega**. Compilar, ejecutar smoke con rollback, verificar autorización y regresión, preparar candidata y plan de reversión. Tester ejecuta la matriz independiente en DEV aislado. Conciliar resultados sin cerrar hasta orden expresa del PO.

## Dependencias y límites

El preflight de permisos está documentado en handoffs/10/SDD_PREFLIGHT.md. Las asignaciones iniciales y la prueba de revocación condicionan la activación. La pertenencia a compañías se administra fuera del modal por el canal de seguridad autorizado. No se publicará con la tabla de relaciones vacía. El parche API anterior es una base parcial y conserva la restricción Administrador que debe revisarse. No acredita SC-007 ni SC-008.

## Reversión

Conservar versiones y hashes de API, Angular y procedimientos. Revertir clientes/API y restaurar procedimientos compatibles antes de retirar objetos nuevos. La migración down rechaza borrar relaciones existentes. Cualquier retirada de asignaciones requiere un inventario aprobado y limpieza selectiva.
