# SPEC010 · integración pendiente de RUTTOAPP

La candidata API conserva el rol Operador para RUTTOAPP y resuelve la jornada con la compañía del token. La aplicación móvil requiere integración y pruebas en su proyecto autorizado.

1. Enviar el login existente con applicationCode RUTTOAPP.
2. Si la respuesta contiene requiresCompanySelection=true, conservar temporalmente selectionToken y mostrar únicamente companies. Enviar selectionToken y companyId a POST /api/Auth/login/company.
3. Con una sola compañía se recibe directamente accessToken, refreshToken y companyId. Guardar la sesión mediante el almacenamiento seguro del cliente. No persistir el token temporal como sesión.
4. Renovar mediante POST /api/Auth/refresh con refreshToken y applicationCode RUTTOAPP. El servidor revalida la compañía asociada al token de renovación. Si se deniega, limpiar la sesión e iniciar sesión de nuevo.
5. Usar el accessToken emitido para las operaciones móviles. No enviar una compañía libre en las operaciones de jornada.

## Verificación requerida

Con cuentas sintéticas de A y B, verificar selección, renovación, revocación y acceso exclusivo a la jornada del operador de la compañía elegida. Comprobar también el caso de cuenta aún no vinculada. Registrar versión y resultados sin tokens. La candidata móvil y el acuse de entrega siguen pendientes.
