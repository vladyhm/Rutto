# Modelo de identidad y sesión · SPEC 03

## Entidades

| Entidad | Fuente | Regla en RUTTO |
| --- | --- | --- |
| Aplicación | `security.Applications` | Código único `RUTTO`; activa. |
| Membership de usuario | `security.ApplicationUsers` | Una cuenta necesita membership activa a RUTTO para autenticar. |
| Rol de aplicación | `security.Roles` | Roles `Administrador` y `Operador`, cada uno pertenece a RUTTO. |
| Asignación de rol | `security.UserRoles` | La cuenta recibe roles solo dentro de la aplicación correspondiente. El bootstrap DEV inicial y su resultado constan en el handoff administrativo; no se usa como fixture de QA. |
| Operador | `RUTTO.Operador` | Debe estar activo y asociado al usuario que actúa como Operador. La relación y unicidad por compañía siguen SPEC 01. |
| Identidad Google | Tabla de control Auth existente en `security` (identificada en preflight DEV) | Reutilizar la clave global existente `(Provider, ProviderSubject)`, que vincula un sujeto a una cuenta interna; validar por separado que esa cuenta tenga membership/rol RUTTO. No usar correo como clave de vínculo ni cambiar la tabla/índice. |
| Challenge Google | Tabla/procedimiento de control Auth existente (a identificar en preflight DEV) | Reutilizar persistencia y consumo actuales; verificar expiración, ámbito de aplicación y consumo único/atómico. No crear tabla ni columna. |
| Invitación Google | Tabla/procedimiento de control Auth existente (a identificar en preflight DEV) | Reutilizar invitaciones/vínculos existentes; verificar ámbito de cuenta/aplicación, expiración y consumo único/atómico. No crear tabla ni columna ni endpoint administrativo. |
| Sesión RUTTO | JWT + `security.RefreshTokens` | Misma identidad, aplicación, roles y compañía activa para password y Google. Access token en memoria. La casilla de persistencia guarda refresh en `localStorage` si está marcada; si no, se conserva en memoria. Rotación/revocación y limpieza en ambos casos. |
| Compañía activa | `security.CompanyApplications` + `Auth:RUTTO:DefaultCompanyId` server-side | Debe estar habilitada para RUTTO. Administrador es global a aplicación; Operador debe corresponder a un Operador activo en la compañía elegida. El cliente no envía ni decide `CompanyId`. |

## Invariantes de autorización

1. `security.Users` por sí sola no concede acceso a RUTTO; requiere `ApplicationUsers.IsActive`, usuario elegible y rol RUTTO.
2. El bootstrap DEV inicial quedó limitado a RUTTO y no alteró credenciales, compañía ni permisos en otras aplicaciones, según el reporte saneado del handoff.
3. El servidor elige la compañía por configuración de entorno, valida que esté activa en `CompanyApplications` y la asocia a la sesión. La selección ausente, inválida o no autorizada deniega acceso.
4. Un usuario con rol Operador necesita una fila activa de `RUTTO.Operador` en la compañía activa y el vínculo de cuenta debe pertenecer a ese mismo operador.
5. Roles enviados por el navegador, email verificado por Google, ID token Google o `CompanyId` del cliente no son fuente de autorización.

## Claims mínimas de sesión

- Identificador interno de usuario (`sub`).
- Identificador y código de aplicación (`applicationId`, `applicationCode=RUTTO`).
- Roles RUTTO emitidos como claims de rol.
- Identificador de compañía activa, validado por API.
- Emisor, audiencia, expiración y tiempos según configuración vigente de JWT.

Antes de implementar, Developer inspeccionará en modo de solo lectura las tablas, índices y procedimientos existentes en DEV que soportan identidad Google, challenge e invitación, y documentará sus nombres y garantías efectivas (unicidad, expiración, consumo único y atomicidad) en el handoff. El preflight encontró identidad con unicidad global por proveedor/sujeto y consumo atómico de challenge/invitación; algunas rutinas filtran actualmente por `ELFARO` y requieren adaptación para RUTTO. Se pueden modificar los procedimientos Auth existentes en DEV para admitir RUTTO y preservar ELFARO, pero no se crearán tablas, columnas ni endpoints adicionales. Si una garantía no puede preservarse con las estructuras actuales, se detendrá ese subflujo y se reportará al Coordinator/PO. La custodia de refresh token también se verificará contra la implementación existente.
