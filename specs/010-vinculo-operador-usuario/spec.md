# SPEC 010 · RUTTO multiempresa y vínculo de operador móvil

Estado IN_DEVELOPMENT. Nivel L3 por identidad, autorización, persistencia y aislamiento.

## Objetivo

RUTTO web y RUTTOAPP móvil trabajan con varias GeneralCompanies. Cada usuario tiene acceso explícito a compañías por aplicación. Un usuario con permiso de la pantalla Operadores y Unidades vincula un operador con una cuenta móvil disponible de su compañía desde los modales de alta y edición.

## Decisión del PO

Los usuarios se relacionan por GeneralCompany. El selector muestra cuentas activas de RUTTOAPP de la compañía seleccionada, con rol Operador y aún sin asignar a otro operador de esa compañía.

## Clarificaciones

### Sesión 2026-12-26

- Q: ¿Quién administra el vínculo? → A: Los usuarios con permiso a la pantalla Operadores y Unidades.
- Q: ¿El permiso también habilita o revoca acceso RUTTOAPP en la compañía? → A: Solo vincular y desvincular cuentas de la compañía.

El PO ratifica que la autorización global permanece por roles y pantallas. Vincular utiliza el acceso existente a Operadores y Unidades sin permisos o niveles adicionales. Tras la reversión solicitada por el PO, se conserva para esta pantalla el acceso administrativo existente, además de RoleScreens para los demás roles. La pertenencia activa a la compañía y aplicación se valida siempre en servidor. Véase la decisión registrada en handoffs/10/FARO_DECISIONS.md.

El vínculo del operador y la pertenencia de la cuenta a la compañía son relaciones distintas. La pantalla no concede ni revoca acceso a RUTTOAPP ni modifica roles.

## Historias de usuario

### US1 · Seleccionar compañía

Un usuario autenticado con acceso a varias compañías elige una de sus compañías habilitadas. El servidor valida la elección antes de emitir la sesión. Con una compañía se selecciona automáticamente. Sin compañías habilitadas se deniega el acceso.

### US2 · Vincular operador

Un usuario con permiso de Operadores y Unidades abre Agregar operador o Editar operador y encuentra el campo opcional Usuario de aplicación. El desplegable muestra nombre y correo de las cuentas móviles disponibles. Al editar se conserva el vínculo actual autorizado. El usuario autorizado puede guardar sin cuenta, cambiarla o desvincularla mediante confirmación.

### US3 · Acceder a jornada móvil

El operador inicia sesión para una compañía autorizada. La aplicación recupera únicamente su operador y su jornada dentro de esa compañía. El mismo usuario puede tener un operador en cada compañía autorizada.

## Reglas

- FR-001 Las relaciones de usuario, aplicación y GeneralCompany se validan en servidor para emitir y renovar la sesión.
- FR-002 Cada operación valida la compañía de la sesión y las relaciones vigentes. El cliente no puede fijar CompanyId en el catálogo.
- FR-003 Vincular o desvincular requiere permiso vigente de la pantalla Operadores y Unidades en RUTTO y pertenencia autorizada a la compañía. RUTTOAPP exige rol Operador para funciones móviles. Los demás permisos conservan sus reglas existentes.
- FR-004 El selector y el guardado usan la misma regla de elegibilidad. Excluyen cuentas vinculadas a otro operador de la compañía, incluidos inactivos. La edición conserva el vínculo propio.
- FR-005 Omitir operatorUserId en edición conserva el vínculo. La acción explícita de desvincular solicita eliminar el vínculo. Un cambio requiere confirmación.
- FR-006 La escritura verifica en servidor permiso de pantalla del actor, compañía, pertenencia y rol del usuario destino, estado y unicidad de forma transaccional.
- FR-007 Angular accede mediante API y procedimientos versionados. Se reutilizan rutas y procedimientos existentes cuando corresponda.
- FR-008 Las cuentas sin vínculo de operador pueden consultar sus opciones autorizadas de compañía y no pueden acceder a jornadas hasta tener operador activo.
- FR-009 La pantalla no habilita ni revoca pertenencia a una compañía o aplicación. La desvinculación solo elimina la asociación con el operador.
- FR-010 El servidor comprueba el permiso de pantalla mediante la fuente de autorización vigente. Ocultar controles en Angular no autoriza operaciones. La compañía proviene de la sesión validada.

- FR-011 El permiso de vínculo por sí solo no autoriza modificar código, nombre, teléfono, estado ni crear operadores sin el permiso de alta correspondiente. La API valida cada cambio solicitado, incluso si llega en un PUT combinado.

## Criterios de éxito

- SC-001 Una cuenta con acceso a dos compañías obtiene contextos separados.
- SC-002 Una compañía ajena, inactiva o revocada se rechaza en sesión, renovación y operaciones.
- SC-003 El desplegable excluye cuentas ajenas, inactivas, de otra aplicación o asignadas a otro operador de la compañía.
- SC-004 Alta y edición conservan o cambian el vínculo según la acción explícita. Un conflicto no deja cambios parciales.
- SC-005 El acceso móvil resuelve el operador correcto de cada compañía sin cruzar jornadas.
- SC-006 La regresión web y móvil se verifica con datos sintéticos y QA independiente.
- SC-007 Un usuario con permiso de pantalla y compañía autorizada puede vincular y desvincular; uno sin permiso o de otra compañía recibe denegación sin cambios.
- SC-008 Desvincular conserva la cuenta, su rol y su pertenencia a la compañía. La lista no ofrece cuentas externas para habilitarlas.

- SC-009 Un usuario autorizado solo para el vínculo no puede modificar otros campos ni crear operadores sin el permiso correspondiente. Una solicitud mixta no autorizada se rechaza completa.

## Modelo aprobado para desarrollo

[Modelo E-R](modelo-er-propuesta.md) propone una tabla compartida de relación por usuario, aplicación y GeneralCompany. El PO autorizó continuar con el modelo y vincular al usuario desde alta y edición, mediante el permiso de la pantalla. La migración y asignaciones iniciales requieren preflight antes de publicar. El modal utiliza relaciones vigentes y no concede acceso a compañías.

## Fuera de alcance

Producción, administración de pertenencia a compañías, permisos de otras aplicaciones, creación de cuentas desde el modal de operador y cambios generales de roles.
