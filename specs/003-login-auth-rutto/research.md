# Research · SPEC 03

## Hallazgos de los proyectos de referencia

### HINEBA · credenciales y sesión

- `PlataformaWeb/src/app/features/login/pages/login-page/login-page.component.ts` inicia una sesión anónima, envía las credenciales, crea la sesión local, consulta `/Auth/my-screens`, resuelve una ruta autorizada y navega solo si la autorización termina correctamente. Ante error limpia sesión y contraseña.
- `LoginApiService` envía `userName`, `password` y `applicationCode`; valida campos requeridos y limita el tiempo de la solicitud.
- `Mantarraya.Auth.Api/Controllers/AuthController.cs` comprueba cuenta existente, eliminación, activación, aprobación, email verificado, bloqueo y hash de contraseña antes de emitir JWT y refresh token. El cliente no sustituye la validación de servidor.
- HINEBA dispone de `SessionService` con access token en memoria, refresh persistente en `localStorage`, rotación/renovación y limpieza de sesión. Para RUTTO, la casilla “Mantener sesión iniciada” controla si el refresh se persiste o permanece en memoria.
- No se encontró un flujo de login Google de HINEBA Web en los archivos inspeccionados. Su flujo de credenciales y sesión es la referencia; Google se toma de MarVirtualPlatform.

### MarVirtualPlatform · Google

- El login solicita challenge/nonce al backend, inicializa Google Identity Services en popup y envía la credencial al servidor.
- El contrato Google de MarVirtualPlatform valida firma, emisor, audiencia, expiración, `sub` y nonce antes de crear una sesión interna. La invitación/vinculación inicial es explícita y no se resuelve por coincidencia de correo.
- Sus endpoints y autorización actual usan `ELFARO`; **no** son permisos RUTTO y no deben aceptarse sin adaptar aplicación, compañía, operadores y roles.
- La implementación RUTTO debe inspeccionar y reutilizar las tablas/procedimientos de control Auth ya existentes en DEV para identidad, challenge e invitación; no se permite añadir tablas, columnas o endpoints. Las garantías físicas se reportan tras preflight de solo lectura, no se presumen a partir del modelo lógico.

### RUTTO · modelo y alcance existente

- SPEC 01 define `RUTTO.Operador.UserId` nullable hacia `security.Users.Id` y unicidad por compañía para un usuario vinculado. El bootstrap de Administrador será un rol a nivel de aplicación en `security`; no requiere asociar el registro de Operador.
- SPEC 02 implementa la pantalla visual solamente; autenticación, API, almacenamiento de sesión, guards y rutas posteriores están fuera de ese SPEC.
- RuttoWeb no contiene actualmente API de autenticación. El PO indicó reutilizar las rutas HTTP Auth existentes; la API inspeccionada está en `API_dev/Mantarraya.Auth.Api`. No se agregarán rutas nuevas en este SPEC.
- Las rutas existentes cubren login de credenciales, challenge/login Google, refresh y logout. Google está restringido a `ELFARO`; será necesario modificar el handler y la resolución de aplicación para admitir RUTTO. La reutilización de endpoints no significa que el flujo esté listo sin desarrollo.
- Inspección de entorno local: Docker mantiene `sql-dev` en `127.0.0.1:1433` y `mantarraya-dev` en `127.0.0.1:15008`. GET a `http://127.0.0.1:15008/swagger/index.html` respondió HTTP 200. `sqlcmd` está disponible dentro de `sql-dev`; handoffs de SPEC 01 registran conexión anterior por `pytds` a `127.0.0.1:1433` y comparación de `DB_NAME()` con SECRET.
- La API actual emite claims de usuario, aplicación y roles; no incluye compañía. El contrato RUTTO agrega compañía validada por servidor y exige cotejar la salida exacta de refresh/logout durante la implementación.
- Principal debe permanecer sin contenido y ser el destino común de Administrador y Operador. Compañía predeterminada la determina el servidor.
- El PO confirmó `API_dev` como destino y autorizó el bootstrap inicial DEV de una cuenta: aplicación RUTTO y rol Administrador. El rol Operador se creó sin asignarlo durante ese bootstrap. El resultado saneado consta en el handoff; no se usa como fixture de QA.

## Riesgos y decisiones de diseño pendientes

- Una identidad Google válida no implica autorización RUTTO; el backend debe resolver el usuario interno y membership RUTTO.
- `applicationCode`, origen autorizado, asociación a roles y selección de compañía para RUTTO deben resolverse server-side; no confiar en un rol/CompanyId elegido por el frontend.
- El valor/configuración exacta de la compañía predeterminada y la política de almacenamiento del refresh token deben confirmarse en la revisión del plan/seguridad L3.
- Recuperación y restablecimiento de contraseña quedan expresamente fuera de este SPEC.
- El flujo de DEV aplica validación server-side de contraseña y autorización RUTTO. La implementación, aceptación y QA de este SPEC ocurren únicamente en DEV; no incluyen despliegue ni validación en otros entornos.
