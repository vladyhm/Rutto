# Matriz de aceptación SPEC010

Entorno DEV aislado, candidata identificada por versión. Dos compañías A/B y cuentas sintéticas con roles y permisos separados. Registrar IDs de fixtures y retirar solo esos registros al finalizar.

| Criterio | Preparación y acción | Resultado esperado |
|---|---|---|
| SC-001 | Usuario con acceso A/B inicia sesión, elige cada compañía y renueva. | Token y operaciones conservan el contexto elegido. |
| SC-002 | Usuario solo A intenta B; revocar relación y renovar. | Denegación sin datos ni escrituras. |
| SC-003 | En A preparar cuenta móvil libre, asignada, inactiva y otra de B. Abrir alta y editar. | Solo elegibles de A; edición conserva la propia autorizada. |
| SC-004 | Guardar sin cuenta, vincular, cambiar, confirmar desvinculación y competir por la misma cuenta. | Vínculo correcto; una sola asignación y ningún cambio parcial en conflicto. |
| SC-005 | Vincular la misma cuenta en A/B y consultar jornada móvil en cada sesión. | Solo operador y jornada de la compañía elegida. |
| SC-006 | Ejecutar regresión de login web, Google, móvil y renovación con cuentas sintéticas. | Sesión válida o denegación según permisos vigentes. |
| SC-007 | Usuario con permiso de pantalla en A vincula; otro sin permiso y uno de B intentan lo mismo. Revocar pantalla y repetir con sesión abierta. | Solo el autorizado vincula; los demás reciben 403 sin modificar datos. |
| SC-008 | Desvincular una cuenta de A y consultar su pertenencia y rol. | Solo cambia Operador.UserId. La cuenta, rol y membresía permanecen. |
| SC-009 | Con permiso solo de vínculo, intentar cambiar otros campos en el mismo PUT e intentar un alta sin permiso. | Denegación completa sin cambios parciales. |

Tester registra versión, pasos, resultados y limpieza selectiva en sus reportes. El smoke previo no sustituye QA.
