# CLARIFY — SPEC 05: Captura de coordenadas con Google Maps

**Fecha**: 2026-12-14  
**Resultado**: Las decisiones críticas ya estaban contestadas por PO en esta conversación; no fue necesario abrir preguntas nuevas.  
**Preguntas nuevas**: 0

## Decisiones consolidadas

| Tema | Decisión de PO / base aprobada | Efecto en SPEC |
|---|---|---|
| Búsqueda de lugar | Mostrar búsqueda como Google Maps; escribir dirección, mover el mapa al lugar y anclar el sitio | La selección centra el mapa y posiciona el pin |
| Ajuste del anclaje | Se interpreta “anclar” como fijar/refinar el pin por clic en mapa o arrastre | La coordenada de ambos campos corresponde al pin final |
| Alternativa | Se conserva captura manual de Latitud y Longitud | El formulario permite continuar si el mapa falla o no se necesita |
| Google Cloud DEV | Proyecto `RuttoWebMaps`; Maps JavaScript API y Places API (New) habilitadas; clave de navegador guardada en SECRET; referente DEV `localhost:4200` | Preflight debe revalidar APIs/referentes/restricciones sin mostrar el valor de la clave |
| Persistencia | Coordenadas van a la Ubicación existente | Reutilizar API/DB actuales; no guardar dirección de búsqueda ni agregar endpoint o esquema |
| Presentación | Plantilla Angular define UI; Figma únicamente orienta contenido | Mantener el modal/formulario y patrones de plantilla |

## Supuestos razonables documentados

- Una sugerencia elegida coloca un pin provisional; el usuario puede confirmar la posición mediante clic o arrastre.
- El contrato actual solo persiste coordenadas y atributos existentes. La dirección sugerida no se guarda.
- Si falla proveedor o red, el mapa puede mostrar error y los campos manuales permanecen disponibles.
- Una dirección pública/sintética de prueba basta para comprobar el flujo; no se usan domicilios personales ni datos reales de clientes.

## Ambigüedades restantes

No se detectó una pregunta pendiente que cambie el alcance o el diseño de interfaces. Quotas/alertas de gasto, versión exacta del SDK y configuración local de Angular son preflight/diseño técnico, no decisiones de producto; quedan en PLAN.
