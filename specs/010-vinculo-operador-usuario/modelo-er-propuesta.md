# Propuesta E-R · RUTTO multiempresa

Estado APROBADO PARA DESARROLLO por el PO. Migración preparada, sin aplicación permanente.

## Modelo comprobado

En DEV, ApplicationUsers relaciona usuarios con aplicaciones y CompanyApplications relaciona GeneralCompanies con aplicaciones. UserRoles asigna roles dentro de una aplicación. Operador pertenece a GeneralCompanies y puede referir a Users. Su índice único filtrado limita un usuario a un operador por compañía.

No existe en los metadatos revisados una relación independiente que identifique qué usuario está habilitado en qué GeneralCompany para una aplicación. Users.CompanyId referencia el modelo REFA y tiene tipo int. GeneralCompanies usa GUID.

El código web revisado resuelve hoy una compañía configurada mediante DefaultCompanyId. El acceso móvil v3 resuelve un único operador activo global por usuario. Ambos necesitan cambios para admitir varias compañías.

## Propuesta

Agregar una tabla de relación compartida de seguridad, provisionalmente llamada security.UserCompanyApplications. Cada fila habilita una cuenta en una aplicación para una GeneralCompany concreta. El rol sigue asignado por aplicación en UserRoles. Una cuenta puede tener varias filas, una por compañía y aplicación habilitadas.

```mermaid
erDiagram
    USERS ||--o{ APPLICATION_USERS : tiene
    APPLICATIONS ||--o{ APPLICATION_USERS : habilita
    GENERAL_COMPANIES ||--o{ COMPANY_APPLICATIONS : habilita
    APPLICATIONS ||--o{ COMPANY_APPLICATIONS : disponible_en
    APPLICATION_USERS ||--o{ USER_COMPANY_APPLICATIONS : participa
    COMPANY_APPLICATIONS ||--o{ USER_COMPANY_APPLICATIONS : autoriza
    USERS ||--o{ USER_ROLES : recibe
    ROLES ||--o{ USER_ROLES : asigna
    APPLICATIONS ||--o{ ROLES : define
    GENERAL_COMPANIES ||--o{ OPERADOR : contiene
    USERS o|--o{ OPERADOR : vincula
```

Los nombres del diagrama abrevian las tablas existentes. USER_COMPANY_APPLICATIONS es la única tabla nueva propuesta.

| Campo propuesto | Tipo | Regla |
|---|---|---|
| GeneralCompanyId | uniqueidentifier | FK a security.CompanyApplications junto con ApplicationId |
| ApplicationId | uniqueidentifier | Parte de ambas FK |
| UserId | uniqueidentifier | FK a security.ApplicationUsers junto con ApplicationId |
| IsActive | bit | Habilitación vigente |
| CreatedAt | datetime2 | Fecha UTC de creación |
| CreatedByUserId | uniqueidentifier | Actor autorizado de la asignación |
| UpdatedAt | datetime2 nullable | Último cambio UTC |

Clave primaria propuesta GeneralCompanyId, ApplicationId, UserId. Las FK compuestas impiden asociar un usuario sin membresía de aplicación o una compañía sin esa aplicación. La aplicación, cuenta, compañía y relaciones activas se verifican también en los procedimientos. La relación queda en security con actor y fecha de creación.

## Acceso y selección

1. RUTTO web autentica al usuario y obtiene sus compañías habilitadas para RUTTO. Con una compañía se selecciona automáticamente. Con varias se solicita elegir una. Sin compañías habilitadas se deniega el acceso.
2. El servidor comprueba la relación y los permisos aplicables para emitir un token con companyId. El vínculo exige el permiso de Operadores y Unidades. Al renovar o cambiar compañía se vuelve a validar. Cada operación verifica el vínculo vigente.
3. RUTTOAPP aplica el mismo proceso para su propia aplicación y el rol Operador. El token identifica la compañía seleccionada. La jornada se resuelve por usuario y compañía, con un único operador activo dentro de ese contexto.
4. El desplegable consulta cuentas activas con rol Operador en RUTTOAPP y relación activa con la compañía de la sesión. Excluye las ya vinculadas a otro operador de esa compañía. En edición conserva la opción actual autorizada.
5. El catálogo valida la misma relación al guardar. El índice existente de Operador protege la unicidad por compañía. Una persona puede tener un registro de operador en cada compañía para la que tenga autorización.

Los roles actuales son por aplicación y usuario. Por tanto, el rol aplica a cada compañía donde se concedió acceso a esa aplicación. Si se requieren roles distintos por compañía dentro de una misma aplicación, habrá que ampliar el modelo de roles antes de implementar esa variante.

## Administración y migración

El PO autorizó a usuarios con permiso de Operadores y Unidades a vincular y desvincular operadores de cuentas ya habilitadas para su compañía. La pertenencia usuario–compañía–aplicación se aprovisiona por el canal de seguridad autorizado y queda fuera del modal. No se concede ni revoca esa pertenencia al desvincular un operador.

Preparar un inventario de vínculos existentes y proponer asignaciones verificables. Los operadores existentes sirven como evidencia candidata para RUTTOAPP tras verificar cuenta, rol y compañía. Las asignaciones web requieren confirmación explícita por compañía. Evitar habilitar todas las cuentas en todas las compañías. La migración debe ser aditiva, con preflight, revisión de conflictos y rollback de las asignaciones creadas por ella.

## Cambios afectados

- Autenticación web y móvil, selección de compañía, renovación y cambio de contexto.
- Procedimientos de autorización de catálogos y operación móvil. Sustituir la búsqueda global de un único operador por la búsqueda dentro de la compañía autorizada.
- Catálogo de operadores, consulta de cuentas disponibles y guardado transaccional.
- Pruebas de dos compañías, cuentas compartidas, revocación, roles, concurrencia y regresión del acceso actual.

El PO aprobó el desarrollo. Las asignaciones históricas se revisarán antes de aplicar la migración en DEV.
