# Investigación SPEC010

Los metadatos DEV comprobados muestran ApplicationUsers, CompanyApplications y UserRoles. No existe una relación individual usuario–GeneralCompany–aplicación en el modelo revisado. Users.CompanyId referencia otro modelo y tiene tipo int. Operador.CompanyId referencia GeneralCompanies y UserId admite null.

La candidata anterior utiliza un rol Administrador fijo para web. La decisión posterior del PO exige permiso de Operadores y Unidades para vincular y desvincular. Es necesario identificar la fuente efectiva de ese permiso y revalidarlo en servidor antes de activar la candidata.

La pantalla no concede acceso a RUTTOAPP. Las relaciones de compañía se aprovisionan por el canal autorizado de seguridad y su inventario inicial debe aprobarse antes de activar la migración. En el inventario previo se observó una compañía activa y cero operadores activos con UserId.
