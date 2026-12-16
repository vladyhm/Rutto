# Investigación — SPEC 04

## Alcance comprobado

- La migración local `db/migrations/001_rutto_schema.up.sql` define `[RUTTO].[Operador]`, `[Unidad]`, `[Ubicacion]` y `[Ruta]`. Cada tabla tiene `CompanyId` FK a `security.GeneralCompanies(Id)`; los enlaces de Ruta a origen/destino incluyen `CompanyId`. Operador, Unidad y Ruta tienen bandera activa; Ubicacion no.
- Las claves naturales mostradas por Figma (`CodigoOperador`, código económico, clave de ubicación y `CodigoRuta`) no coinciden todas con el DDL actual: `Ubicacion` no contiene clave de negocio; el esquema no define unicidad para códigos de catálogo, solamente índices únicos/PK de IDs. Requiere contrato/decisión técnica antes de implementar y posible aprobación para cambio de esquema.
- Los formularios guía muestran operador: clave, estado, nombre y teléfono; unidad: código económico, estado, marca, placas y modelo/año; ubicación: clave, tipo, nombre y latitud/longitud; ruta: clave, estado, origen/destino, distancia y duración.
- La pantalla Panel Operativo muestra métricas, tarjetas, gráfica, viajes y eventos ilustrativos. Se excluye su lógica y llamadas de negocio.
- Figma muestra un mapa para Ubicación, pero el PO excluyó Google Maps y pidió que solo sea informativo. No se cargarán SDK ni se usarán las acciones ilustradas.

## Plantilla visual

- Proyecto accesible de la plantilla: `/Volumes/Proyectos/Plantilla/angular`.
- Tabla/búsqueda/acciones de lista: `src/app/features/pages/hrm/staffs/staffs.component.html`.
- Modal CRUD oficial de referencia: mismo archivo, secciones `add_staff` y `edit_staff`; `src/app/features/pages/modal/modal.component.html` solo representa confirmación de borrado.
- La aplicación RUTTO debe componer componentes existentes y sus tokens. No copiar estilo, tipografía, colores, medidas, layout ni assets de Figma.

## API/seguridad

- Código fuente común localizado en `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api`.
- Auth RUTTO ya entrega identidad, código de aplicación, roles y compañía predeterminada en sesión/token (ver `Controllers/AuthController.cs`, ruta de sesión RUTTO y resolución de compañía).
- El token de auth contiene claims `companyId` y roles; la sesión de respuesta también incluye `companyId`. `RuttoWeb/src/app/core/auth/auth.models.ts` actualmente admite roles `Administrador` y `Operador`, y [contrato de SPEC03](../../specs/003-login-auth-rutto/contracts/auth-api.md) describe que ambos van a Principal. La nueva orden del PO para SPEC04 restringe la web al rol `Administrador`; SPEC04 debe aplicar un control después de login y revocar el refresh recién emitido de Operador con el endpoint logout existente. No se agregará endpoint de auth.
- No se hallaron controladores ni repositorios CRUD para RUTTO en el código fuente consultado. Los endpoints existentes HINEBA sirven como patrón de autorización por usuario/aplicación/rol/compañía (`Controllers/HinebaCatalogController.cs`, `Data/HinebaCatalogRepository.cs`), no como contrato reutilizable sin adaptación.
- `Program.cs` registra grupos Swagger mediante `SwaggerDoc(...)`, un `DocInclusionPredicate` y entradas explícitas `SwaggerEndpoint(...)`; existen grupos `RAG-INVENTORY`, `RAG-TURNNO`, `RAG-Refacciones` y `RAG-MarVirtual`, pero no `RAG-RUTTO`. PO confirmó añadir la nueva definición seleccionable en ambos puntos de Swagger.
- El entorno Angular DEV apunta a `http://127.0.0.1:15010/api/Auth`; los catálogos conservarán el mismo host y prefijo `/api`. Tras la captura del contenedor activo, el GET `http://127.0.0.1:15010/swagger/index.html` respondió HTTP 200 en esta sesión. No se consultó DB en este turno.

## Decisiones y riesgos resueltos o pendientes

1. **Resuelto por PO**: solo rol ADMINISTRADOR accede a plataforma web; OPERADOR no entra.
2. **Resuelto por PO**: “RAG RUTTO” es la definición seleccionable de Swagger/OpenAPI.
3. **Resuelto por PO**: baja lógica en los cuatro catálogos; agregar `Ubicacion.Activa` aditivamente, manteniendo el registro y las relaciones.
4. **Decisión de diseño documentada**: clave visible de ubicación se deriva del ID generado (`UBI-{id:D2}`); no se añade columna innecesaria.
5. **Gate L3 pendiente**: antes de la migración consultar la DB DEV real con credenciales autorizadas de forma saneada, verificar estructura, duplicados y restricciones, y preparar rollback. Swagger de `mantarraya-dev-2` en `127.0.0.1:15010` respondió HTTP 200 en esta sesión. No dirigir tráfico al servicio 15008.
6. **Lógica de negocio en DB**: decisión PO para SPEC04: Angular solo llama a la API; el repositorio API debe usar procedimientos almacenados versionados para todas las lecturas y escrituras de catálogos. Los SP son autoridad para las reglas de dominio dependientes de datos, el aislamiento de compañía y la atomicidad. API conserva authN/authZ y adaptación HTTP. La Constitución v1.1.0 convierte esta preferencia en principio general del proyecto.
7. Al no haber `rowversion` en el esquema, no se ofrece control optimista de edición concurrente en v1; no se añade columna de versión.
