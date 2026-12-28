# SPEC010 · Decisiones vigentes para FARO

## Acceso al selector de Operadores y Unidades

El PO ordenó revertir la última corrección que retiró el acceso administrativo efectivo al selector. Se restauró en DEV la variante que el PO había comprobado en Safari con su cuenta. No volver a solicitar la asignación de RoleScreens para esa cuenta como requisito de este flujo mientras esta decisión siga vigente.

- Se conserva el acceso administrativo existente para esta pantalla y RoleScreens para otros roles. No se crean permisos ni se cambian asignaciones globales.
- La API/DB siguen validando la aplicación RUTTO, usuario y compañía activos. El selector solo devuelve cuentas RUTTOAPP elegibles de la compañía de la sesión, sin asignar a otro operador.
- Fuente SQL 010_access y cambio 012; definición DEV esperada SHA256 241020FE92565200C1FD531666C6636C67F1CCF1BFE7FF674DACC806FEBBD7A7. Reversión 012.down disponible.
- Verificación técnica previa: login y listado HTTP 200, una opción, alta/edición Safari y selección sin guardar. La nueva comprobación tras restaurar se registra en DEV_REPORT.
- Riesgo aceptado por la reversión solicitada. Administrador conserva acceso efectivo aunque no tenga fila RoleScreens. El QA anterior registró FAIL contra el criterio anterior de asignación estricta; conservar ese resultado histórico y contrastar la política vigente en la siguiente revisión independiente. No declarar QA global PASS ni cierre.
- FARO debe usar esta decisión para seguimiento. No solicitar reiteradamente el cambio de rol ni introducir permisos nuevos. Escalar solo si cambia el alcance, el comportamiento o aparece una regresión de aislamiento.
