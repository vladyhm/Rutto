# Contrato de autenticación RUTTO

**Base URL DEV comprobada:** API Docker `http://127.0.0.1:15008` (Swagger responde HTTP 200).  
**Controlador existente:** `/api/Auth`. **No se agregan rutas HTTP.**  
Los cuerpos siguientes se basan en modelos actuales de `API_dev/Mantarraya.Auth.Api`; los ajustes RUTTO indicados son trabajo de este SPEC.

## Credenciales

`POST /api/Auth/login`

```json
{
  "userName": "nombre-de-usuario-o-correo",
  "password": "<password>",
  "applicationCode": "RUTTO"
}
```

Aunque conserva el nombre de propiedad actual `userName`, el campo acepta nombre de usuario o correo. La API actual y `Auth_GetUserWithRoles` solo buscan `Users.UserName`, por lo que la implementación debe habilitar lookup por correo además de usuario. Valida password, los estados de cuenta, membership, roles RUTTO y compañía autorizada. Para usuario/contraseña inválidos, cuenta no elegible o sin membership/rol, responde `401` con un error genérico sin indicar si la cuenta existe. Campos faltantes responden `400`.

Éxito (`200`):

```json
{
  "accessToken": "<JWT>",
  "refreshToken": "<opaque-token>",
  "user": { "id": "<id>", "userName": "<name>", "email": "<email>" },
  "applicationCode": "RUTTO",
  "roles": ["Administrador"],
  "companyId": "<server-resolved-id>"
}
```

La API actual devuelve también `token` como alias de `accessToken`; mantenerlo solo si lo necesitan clientes existentes. No incluir password, Google credential, nonce o invitación en respuesta/log.

## Google

1. `POST /api/Auth/login/google/challenge`

   ```json
   { "applicationCode": "RUTTO" }
   ```

   Responde `200` con `{ "nonce": "<single-use>", "expiresAt": "<UTC>" }`. Rechazar origen no permitido (`403`), solicitud inválida (`400`) o configuración Google no disponible (`503`).

2. El navegador completa Google Identity Services popup usando el nonce y obtiene una credencial ID token.

3. `POST /api/Auth/login/google`

   ```json
   {
     "credential": "<Google-ID-token>",
     "applicationCode": "RUTTO",
     "invitationCode": "<optional-first-link-code>"
   }
   ```

   El servidor valida firma, `iss`, `aud`, `exp`, `sub`, nonce y challenge de un uso. El `sub` existente inicia sesión solo si está vinculado a cuenta RUTTO elegible. La primera vinculación requiere invitación válida o vínculo administrativo previamente provisionado por el proceso de seguridad/DB autorizado; no se agrega endpoint administrativo y el email coincidente no basta. Respuesta exitosa usa el mismo contrato de sesión/roles/compañía que password.

La API debe persistir y consumir estos controles usando las tablas e interfaces de datos Auth ya existentes. Este contrato no autoriza tablas, columnas ni rutas nuevas. El modelo existente tiene unicidad global por proveedor/sujeto y los procedimientos de consumo tienen controles atómicos; las rutinas actualmente limitadas a ELFARO se adaptarán para admitir RUTTO y conservar ELFARO, sin alterar el esquema de tablas.

## Refresh y logout

- `POST /api/Auth/refresh`: reutiliza la ruta vigente con `refreshToken` y `applicationCode=RUTTO`; rota token y mantiene aplicación, roles y compañía. Debe denegar tokens vencidos, revocados, reutilizados o de otra aplicación y limpiar la sesión cliente.
- `POST /api/Auth/logout`: reutiliza el `RefreshRequest` ya publicado: `{ "refreshToken": "<opaque-token>", "applicationCode": "RUTTO" }`. La ruta responde `200`/`400`; revoca el refresh token de esa aplicación y limpia el estado cliente. La respuesta de éxito no tiene un DTO tipado en Swagger; tratar `200` como confirmación y descartar sesión cliente.

## Autorización para Principal

- Los dos roles permitidos son `Administrador` y `Operador`; ambos reciben el mismo destino `Principal`.
- `companyId` se deriva en servidor desde la compañía predeterminada configurada por entorno y se verifica contra `security.CompanyApplications`.
- Si rol `Operador`, además debe existir asociación activa `RUTTO.Operador` para ese usuario y compañía.
- Principal requiere JWT válido para aplicación RUTTO y cualquiera de esos roles. La ruta no contiene datos ni operaciones en este SPEC.
- El access token se conserva en memoria. Si “Mantener sesión iniciada” está marcada, el refresh token se guarda en `localStorage`; si no, permanece en memoria y se pierde al recargar/cerrar pestaña. En ambos casos rota al renovar y se elimina al cerrar sesión o al fallo definitivo de renovación.

## Política de errores y datos sensibles

| Caso | Resultado esperado |
| --- | --- |
| Credentials/usuario no elegible | `401`, mensaje genérico, no crea refresh ni sesión |
| Google token/challenge/vínculo no elegible | `401`, mensaje genérico, no crea sesión |
| Origen Google no permitido | `403` |
| Campo requerido/formato inválido | `400` |
| Servicio o configuración no disponible | `503` sin configuración sensible |
| Principal anónima/token inválido | guard cliente vuelve a Login; API protegida rechaza `401` |

No registrar credenciales, Google ID tokens, refresh tokens, hashes de invitación, claves, cadenas de conexión ni tokens completos.
