# Research — Google Maps para captura de coordenadas

## Decisión: Place Autocomplete (New) en Maps JavaScript API

**Decisión**: Usar el componente Place Autocomplete actual de Maps JavaScript API y solicitar únicamente la geometría/location necesaria al seleccionar un resultado. Renderizar el mapa de la misma API y mantener un marcador que pueda moverse.

**Rationale**: El componente oficial integra predicciones, selección, manejo de sesión y controles de teclado/accesibilidad; el evento de selección permite pedir los campos necesarios y centrar la vista. Encaja con el requisito de búsqueda de dirección y reduce implementación propia de resultados. La guía actual marca `PlaceAutocompleteElement` como widget vigente; su `gmp-select` entrega un `placePrediction` que se convierte a `Place` para pedir `location`. [Place Autocomplete Widget](https://developers.google.com/maps/documentation/javascript/place-autocomplete-new) · [Migración al widget nuevo](https://developers.google.com/maps/documentation/javascript/legacy/places-migration-ac-widget)

**Alternativas consideradas**:
- Caja de búsqueda personalizada con Places Autocomplete Data API: mayor control visual, pero requiere construir sugerencias, accesibilidad, sesiones y estados.
- Geocoding de texto libre: no satisface bien el flujo de sugerencias/selección y requiere revisión aparte de API/costos.
- Mapa informativo existente: no captura punto; insuficiente para el objetivo.

## Decisión: marcador avanzado en DEV

Usar `AdvancedMarkerElement` de la librería `marker`, con `mapId: 'DEMO_MAP_ID'` únicamente para DEV. Google requiere un mapa ID para los marcadores avanzados y permite el ID de demostración para pruebas; producción queda fuera de alcance y requerirá su propia configuración/ID si se aprueba. Esto evita basar el feature nuevo en `google.maps.Marker`, que Google ya deprecó. [Marcadores avanzados](https://developers.google.com/maps/documentation/javascript/advanced-markers/add-marker) · [Migración desde marcadores heredados](https://developers.google.com/maps/documentation/javascript/advanced-markers/migration)

## Decisión: coordenadas finalizadas por pin, no por texto escrito

Al seleccionar sugerencia, el mapa y el pin se posicionan en el resultado. Clic en mapa o arrastre ajustan el pin. Al cambiar el punto, una sola conversión a seis decimales actualiza los campos Latitud/Longitud. Esto evita persistir un lugar aproximado distinto al pin que el usuario confirma. La captura manual sigue admitida.

## Decisión: permisos y clave DEV

Google recomienda restringir claves por aplicación y por API. Para Maps JavaScript API web aplica restricción Website/HTTP referrer; Places API (New) debe autorizarse además de Maps JavaScript API. Las claves expuestas en navegador deben tratarse como públicas y restringidas; usos no autorizados pueden generar cargos. No se debe usar una API key de servidor en el navegador. [Prácticas de seguridad de claves](https://developers.google.com/maps/api-security-best-practices)

La documentación recomienda pedir solo los campos necesarios y vigilar cuotas/consumo. No fijamos precios porque cambian por SKU/país/plan; Developer debe revisar consumo y alertas en Google Cloud antes de probar la candidata. [Uso y facturación Maps JavaScript API](https://developers.google.com/maps/documentation/javascript/usage-and-billing) · [Optimización de Place Autocomplete](https://developers.google.com/maps/documentation/javascript/place-autocomplete-new#cost_optimization_best_practices)

## Estado verificado por contexto de PO (debe repetirse en preflight)

- Proyecto Google Cloud: `RuttoWebMaps`.
- APIs habilitadas: Maps JavaScript API y Places API (New).
- Facturación: vinculada, según pantalla compartida por PO.
- Key de browser: el valor está en `.secrets/Credenciales.env`, identificado como `#ID GOOGLEMAPS`; nunca copiarlo a estos documentos.
- Restricción de sitio observada: `localhost:4200`.
- No se confirmó aquí el estado de cuotas/alertas, otros referentes ni uso efectivo/SKU; registrarlo sin cambiar configuración.

## Decisión de carga en Angular

Usar carga diferida y `google.maps.importLibrary()` para las librerías `maps` y `places`, con control de carga única y ciclo de vida del modal. Elegir loader oficial o carga dinámica compatible con Angular 22 y el lockfile vigente durante desarrollo. No actualizar Angular ni añadir dependencias de forma amplia solo para el mapa. Exigir `@types/google.maps` únicamente si la configuración TypeScript lo requiere, fijando una versión compatible.

## Incertidumbres resueltas en investigación

- La búsqueda nueva requiere Places API (New), ya declarada habilitada por el PO.
- Se recomienda seleccionar solo los campos usados; el flujo necesita `location` y, si la UI lo requiere, `formattedAddress`; no persiste ese texto.
- El widget actual reporta el evento `gmp-select`; la integración debe evitar el evento heredado `gmp-placeselect`.
- El fallback no depende de Google: el formulario ya tiene campos manuales y el contrato existente acepta Latitud/Longitud.
