# Modelo de datos SPEC010

| Entidad | Relación y reglas |
|---|---|
| security.Users | Identidad compartida. Users.CompanyId pertenece a otro modelo y no determina GeneralCompany. |
| security.ApplicationUsers | Membresía de usuario en aplicación. |
| security.CompanyApplications | Aplicación habilitada para una GeneralCompany. |
| security.UserCompanyApplications | Nueva relación explícita por GeneralCompanyId, ApplicationId y UserId. Clave compuesta, FK a las dos relaciones anteriores, estado, actor y fechas UTC. |
| security.UserRoles / Roles | Roles por usuario y aplicación. No se cambia su alcance a roles por compañía. |
| RUTTO.Operador | CompanyId y UserId nullable. Índice único filtrado por compañía y usuario. Desvincular pone UserId en null sin modificar identidad, rol o membresía. |
| Permiso de pantalla existente | security.Screens y security.RoleScreens, junto con UserRoles y Roles. El preflight identificó RUTTO/Operadores. Se exige pantalla activa, rol de la misma aplicación y pertenencia vigente a la compañía. El permiso no concede acceso a otras compañías ni recursos. |

La elegibilidad del selector exige cuenta activa, aplicación RUTTOAPP activa, rol Operador, relación activa con la compañía y ausencia de otro operador asignado en esa compañía. Al editar se admite el vínculo propio si sigue autorizado. Los vínculos inactivos de otros operadores también reservan la cuenta.

La administración de vínculos no modifica membresías ni roles. Un mismo usuario puede tener un operador por cada compañía autorizada.
