# SPEC010 · preflight de permisos

Corte 2026-12-26 America/Mexico_City. Consulta de solo lectura a MarVirtualDb_Dev mediante la conexión autorizada del entorno RUTTO. Sin cambios de datos ni procedimientos.

- security.Screens contiene una pantalla activa en RUTTO con Code=Operadores, Route=/Operadores, ID local 1071 y título registrado «Oeradores y Unidades».
- security.RoleScreens relaciona RoleId y ScreenId. Se observaron dos roles asociados a esa pantalla de la misma aplicación y cero de otras aplicaciones.
- El permiso de pantalla no contiene compañía. Debe combinarse con UserRoles, Roles, la membresía usuario–aplicación–GeneralCompany y el contexto validado de sesión.
- Evidencia reproducible [011_rutto_operator_screen_permission.sql](../../db/preflight/011_rutto_operator_screen_permission.sql). No se fijará el ID numérico local en código.
- Pendiente comprobar en una candidata integrada el permiso efectivo y su revocación desde una sesión abierta. El preflight de metadatos no acredita QA.
