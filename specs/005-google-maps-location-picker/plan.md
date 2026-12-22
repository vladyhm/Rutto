# Implementation Plan: Captura de coordenadas con Google Maps

**Branch**: `005-google-maps-location-picker` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/005-google-maps-location-picker/spec.md`

## Summary

Conectar el mapa informativo del formulario existente de Ubicaciones a Google Maps para permitir buscar una dirección, centrar/refinar un pin y sincronizar el punto con Latitud/Longitud. Conservar la edición manual y el guardado/listado por la API existente. No se cambian contratos, SP ni esquema de DB.

## Technical Context

**Language/Version**: TypeScript / Angular 22, proyecto RuttoWeb existente.  
**Primary Dependencies**: Bootstrap y componentes oficiales de `/Volumes/Proyectos/Plantilla/angular`; Google Maps JavaScript API y Places API (New). Evaluar loader/dynamic import oficial compatible con el proyecto; no agregar dependencia sin justificarla.  
**Storage**: Columnas existentes de `RUTTO.Ubicacion` (`Latitud decimal(9,6)`, `Longitud decimal(9,6)`); sin migración.  
**Testing**: Build de Angular, Developer smoke L2 y QA independiente Tester en navegador, 390×844 y 1440×900; usar direcciones públicas de prueba, sin datos personales.  
**Target Platform**: DEV local `http://localhost:4200`; proveedor Google Cloud `RuttoWebMaps`.  
**Project Type**: Aplicación web Angular existente.  
**Performance Goals**: Los campos reflejan el punto dentro de 1 s tras seleccionar/ajustar; el mapa muestra carga/éxito/error sin estados indefinidos. El tiempo de respuesta de Google no es controlable por RUTTO.  
**Constraints**: DEV únicamente; clave restringida al referente DEV y a Maps JavaScript API/Places API (New), guardada fuera de archivos versionados bajo `secrets/Credenciales.env` (nombre configurado `#ID GOOGLEMAPS`, nunca imprimir el valor). La clave se entrega al navegador y por ello es visible en el bundle; su protección depende de restricciones de referente/API y monitoreo, no de ocultarla. No habilitar producción ni modificar API, DB, SP o datos persistentes aparte de reutilizar las coordenadas existentes.
**Scale/Scope**: Un formulario existente de ubicación; búsqueda, selección/refinamiento de un punto y captura manual.

## Constitution Check

- PO definió el comportamiento, autorizó preparar la API de Google Maps en DEV y aprobó comenzar el desarrollo el 2026-12-14: PASS.
- Cambios permanecen DEV; la API/DB compartidas no se modifican: PASS.
- Angular consume la API existente y nunca accede directamente a SQL: PASS.
- No se agregan reglas de negocio ni estructuras persistentes: PASS; latitud/longitud continúan gestionadas por el contrato existente.
- La lógica del dominio persiste en SP donde corresponda; este flujo solo adquiere/valida coordenadas de interfaz y no justifica cambios de SP: PASS.
- Plantilla Angular oficial gobierna componentes y estilos; Figma no es fuente visual: PASS.
- Riesgo L2: integración externa acotada con clave de navegador y costo por consumo; se exige preflight de restricciones, presupuesto/cuotas y manejo de fallos, además de QA independiente. No se ejecutarán pruebas con gasto no acotado.

## Research Decisions

Ver [research.md](research.md). Decisiones principales:

1. Usar el widget actual Place Autocomplete de Places API (New) junto con Maps JavaScript API; solicitar únicamente geometría/localización necesaria.
2. Elegir una sugerencia recentra mapa y marcador; el clic en mapa o arrastre del marcador permite precisar el anclaje.
3. Mantener captura manual como alternativa sin requerir que el mapa cargue.
4. Configurar una clave distinta por entorno; ahora solo DEV. Revalidar restricciones y consumo antes del smoke.

## Architecture and Design

1. **Formulario existente**: integrar en `RuttoWeb/src/app/features/catalogs/locations-routes/locations-routes.component.ts`, `.html` y `.scss`; preservar el modal, orden de campos, tamaños responsive y estilo de la plantilla. La integración se limita a la pestaña de Ubicaciones.
2. **Carga de proveedor**: cargar Maps JavaScript API de forma diferida al abrir el formulario de ubicación. Solicitar la librería `places` y crear el control `PlaceAutocompleteElement`; cargar la librería `maps` para el mapa. Evitar descargar el SDK para visitas a Rutas u otras pantallas. Controlar carga duplicada y destrucción/limpieza de listeners al cerrar modal.
3. **Selección/anclaje**: al escoger sugerencia, leer solo `location`/geometría necesaria, mover el mapa y colocar un `AdvancedMarkerElement`; mapa clicable y marcador arrastrable refinan el punto. Usar `DEMO_MAP_ID` solo en DEV (Google lo permite para pruebas, producción queda fuera de alcance). Una única función normaliza coordenadas a 6 decimales y sincroniza el formulario y el pin. Edición manual actualiza el pin cuando el mapa esté disponible.
4. **Errores/fallback**: errores de carga, restricciones/referrer, Places, selección vacía y sin resultados muestran texto entendible. Los campos manuales quedan habilitados; no exponer la clave ni respuesta técnica cruda. Toda rama de carga finaliza en `finally/finalize` equivalente y no deja spinner activo.
5. **Configuración**: usar el mecanismo de configuración dev de Angular CLI (file replacement) con `RuttoWeb/src/environments/environment.development.ts`, que lee la clave desde `RuttoWeb/src/environments/maps-local.ts`. `maps-local.ts` se genera localmente desde `secrets/Credenciales.env`, se excluye por `RuttoWeb/.gitignore` y nunca se crea en producción. `angular.json` debe reemplazar el environment solo en la configuración de development; `environment.ts` y production no contienen/importan la clave. La clave, al cargarse en browser, sigue visible en el bundle de desarrollo; se protege con restricciones Google Cloud a `localhost:4200` y las APIs necesarias. No cambiar clave/restricciones sin autorización y preflight.
6. **Persistencia**: conservar `rutto-catalog-api.service.ts` y los contratos/endpoints existentes. El guardado pasa el par latitud/longitud existente, y después confirma la lectura del listado; no almacenar dirección buscada ni coordenadas en otro servicio.

## Data Model

No hay entidades, columnas ni relaciones nuevas. Ver [data-model.md](data-model.md): `Ubicación` reutiliza `Latitud` y `Longitud` actuales; `Punto anclado` y `Resultado de búsqueda` son estados transitorios del formulario.

## External Interface

No hay interfaz pública nueva ni modificación del API. El contrato UI del formulario/mapa está en [contracts/map-picker.md](contracts/map-picker.md). El CRUD existente se referencia desde SPEC04: `specs/004-catalogos-operativos/contracts/catalog-api.md`.

## Project Structure

### Documentation (this feature)

```text
specs/005-google-maps-location-picker/
├── spec.md
├── clarify.md
├── plan.md
├── research.md
├── data-model.md
├── contracts/map-picker.md
├── quickstart.md
├── tasks.md
└── checklists/requirements.md
handoffs/05/CURRENT_TASK.md
```

### Source Code (repository root)

```text
RuttoWeb/src/app/features/catalogs/locations-routes/
├── locations-routes.component.ts
├── locations-routes.component.html
└── locations-routes.component.scss
RuttoWeb/src/app/core/catalogs/rutto-catalog-api.service.ts  # reuse only, no contract change anticipated
RuttoWeb/src/environments/environment.ts                     # base/production config, no key
RuttoWeb/src/environments/environment.base.ts                # shared public values, never the Maps key
RuttoWeb/src/environments/environment.development.ts         # development only
RuttoWeb/src/environments/maps-local.ts                      # local generated key file, gitignored
RuttoWeb/angular.json                                        # DEV-only file replacement
RuttoWeb/.gitignore                                          # exclude maps-local.ts
RuttoWeb/scripts/write-maps-local.mjs                        # local prestart config writer; never prints key
RuttoWeb/package.json                                        # generate local config before ng serve
```

**Structure Decision**: Integrate in the existing location form. No new Angular app, server API route, SQL object, database column or external map proxy.

## Quality Gates and Rollback

- Before development, verify the active API/DB used by the existing form, Google project and enabled API names, browser referrers, API restrictions, billing account, quota/alert controls, secret key name presence (without printing value), and local RuttoWeb configuration. If any do not match documented DEV state, stop affected smoke and report; do not change cloud settings unilaterally.
- Before merge or DEV use, ensure no key is committed, logged, included in screenshots/reports, or placed in API request parameters other than the required browser SDK load. Confirm key restrictions are appropriate for browser Maps/Places.
- On failure, fall back to manual fields; do not remove existing location form behavior. Rollback consists of reverting the Angular integration/config change and rebuilding the current local app; no API/DB rollback is needed.
- Developer records build and smoke in `handoffs/05/DEV_REPORT.md`; Tester independently records L2 cases and evidence in `TEST_REPORT.md` and `QA_COVERAGE.md`. Do not report QA pass from Developer evidence.

## Constitution Check (post-design)

- Existing DB/API boundary preserved: PASS.
- No migrations, new endpoints, secrets in source, or production configuration: PASS.
- External service costs and key restrictions are gates, with manual mode available: PASS, conditional on DEV preflight.
- Independent QA and responsive scenarios are planned: PASS.

## Complexity Tracking

No constitution exceptions or new architecture components.
