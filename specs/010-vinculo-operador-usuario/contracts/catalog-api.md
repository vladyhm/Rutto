# Contrato SPEC010

## Catálogo de operadores

- Reutilizar POST /api/rutto/catalogos/operadores y PUT /api/rutto/catalogos/operadores/{id}.
- `operatorUserId` opcional vincula una cuenta elegible. `clearUserLink=true` desvincula. Omitir ambos conserva el vínculo. Enviar ambos se rechaza.
- GET /api/rutto/catalogos/operadores/usuarios-disponibles acepta `operadorId` opcional para conservar la opción propia al editar. Devuelve id, nombre y correo de cuentas elegibles de la compañía de sesión.
- El permiso efectivo de Operadores y Unidades autoriza vincular y desvincular. El servidor revalida en cada lectura y escritura. CompanyId no se acepta desde el cliente. Los permisos de otros recursos y campos se conservan. Un PUT mixto valida todos los cambios y se rechaza completo si alguno no está autorizado.
- Cuenta no elegible: 400. Asignación a otro operador: 409. Sin permiso o compañía: 403. Sin autenticación: 401. No revelar información de cuentas externas.

## Sesión

La autenticación de RUTTO/RUTTOAPP valida la compañía y el permiso aplicable. Con varias compañías devuelve una selección temporal; POST /api/Auth/login/company valida el token de selección y la compañía elegida. Renovar revalida la misma compañía. El token de selección no autoriza acceso a operaciones.

La autorización web debe admitir el permiso de pantalla para esta función sin otorgar acceso a otros recursos. RUTTOAPP conserva el rol Operador. El preflight identificó RUTTO/Operadores en security.Screens y security.RoleScreens. El servidor comprueba el rol del usuario en la misma aplicación y la compañía autorizada. No se codifica el ID numérico del entorno.
