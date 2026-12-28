# SPEC09 · entrega Mac / Windows

- [Runbook DEV RUTTO v1.0](RUNBOOK-DEV-RUTTO-v1.0.md)
- [Preflight y resultados T025](T025-PREFLIGHT.md)

La DLL rev.2 permanece activa en 15010. Se corrigió el alcance SQL móvil a v3 sin modificar permisos web ni filas. El catálogo DEV confirma que RUTTO y RUTTOAPP son aplicaciones distintas. El modelo web de SPEC06 mantiene su acceso ADMIN; el contrato móvil recibido exige RUTTOAPP/Operador y resolución única de compañía. La SPEC09 completa no está en este checkout, por lo que Windows debe confirmar esa correspondencia.

## Siguiente entrega de Windows Tester

| Caso | Resultado esperado |
|---|---|
| Operador sintético RUTTOAPP activo, compañía única, sin membresía web | GET jornada actual 200 con contexto propio |
| App o rol incorrectos | 403 o rechazo de política antes de acceso |
| Sin vínculo activo o vínculo ambiguo | 403 sin datos de otra compañía |
| Transiciones | Solo fixtures propios y cleanup autorizado, según SPEC09 |

Se verificaron negativos SQL 52001/52002 y smoke anónimo. La prueba positiva autenticada y el dictamen independiente siguen pendientes. No compartir tokens ni credenciales. Este handoff local queda disponible para la coordinación autorizada.

El rollback SQL protegido se ejecutó dentro de una transacción exterior revertida. Los hashes v3 posteriores coinciden. El runbook incluye los scripts protegidos y el procedimiento de acceso remoto. No se verificó el proxy HTTPS desde Samsung.
