# Plan — SPEC 07 Diseño y navegación de RUTTO Mobile

## Principio de implementación

Figma es la especificación visual exacta. La intención funcional autorizada permite prototipo y navegación; no concede margen para cambiar los frames. Primero recuperar referencias y recursos locales completos, luego implementar cada pantalla con MAUI y cotejar capturas al mismo viewport de Figma (390 × 884 px). Corregir diferencias de diseño antes de validar el bloque.

## Bloque

### B-007-001 — Cuatro pantallas fieles y navegables

- **Requisitos**: FR-001–FR-008; AC-001–AC-006.
- **Nivel**: L1.
- **Incluye**: assets y fuentes locales, cuatro layouts, estado ficticio en memoria y rutas de navegación.
- **No incluye**: red, API, permisos, acceso a sensores ni persistencia.
- **Dependencias**: frames Figma 79:2, 79:137, 79:329 y 79:429; proyecto MAUI `RuttoApp/Rutto/`.
- **Salida**: build Android y cotejo visual de los cuatro recorridos/pantallas contra capturas originales.
- **Riesgo**: la fuente, desenfoque y transparencias pueden perder fidelidad en recursos/controles no equivalentes de MAUI; la aceptación requiere cotejo, no inferencia.

## Decisiones técnicas

- Mantener .NET MAUI, TargetFrameworks y patrones actuales del proyecto.
- Usar Shell para navegación sin barras nativas añadidas sobre el diseño.
- Traducir los layouts del frame a controles MAUI conservando orden, medidas, alineaciones y relaciones visuales; no reemplazar efectos por colores sólidos ni fuentes por alternativas sin documentar un bloqueo.
- Descargar y guardar localmente cada asset indicado por Figma. Comprobar existencia, callsite y geometría efectiva de cada recurso visible.
- Los datos demo viven en memoria. No introducir `HttpClient`, almacenamiento ni permisos.

## Estrategia de verificación

1. Confirmar recursos de Figma y fuentes localmente; inspeccionar metadatos/dimensiones sin cambiar assets.
2. Compilar MAUI Android.
3. Renderizar las cuatro pantallas en 390 × 884 px.
4. Comparar cada captura lado a lado con su nodo Figma: estructura, texto, posición, escala, fuentes, colores, gradientes, opacidad, halos/blur, bordes, sombras e iconos.
5. Corregir diferencias dentro de este alcance y repetir la comparación.
6. Recorrer las transiciones AC-003–AC-005 y registrar resultados, viewport y limitaciones en `handoffs/07/DEV_REPORT.md`.

No se declarará coincidencia visual ni `DEV_VERIFIED` si el render no estuvo disponible o si quedan diferencias sin resolver.
