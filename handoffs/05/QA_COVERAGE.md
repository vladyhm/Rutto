# QA Coverage — SPEC05

Tester independiente · 2026-12-16 · Candidata TS SHA-256 `d2d3c14c55ea3e967ec2d5ab63aef6ae6916fb272453894bda291808ba7d64cc`; SCSS SHA-256 `9851e4d63747b723f8d6a6e93196f5e2423ab16a80ed4ec4e722863c57836986`.

| Cobertura | Estado | Nota |
|---|---|---|
| Preparación / candidata | PASS | Safari DEV, cuenta UI existente y candidata identificada. |
| Modal ancho y responsive | PASS | Dialog 720 px escritorio, 374 px a 390×844; campos y acciones visibles, sin overflow horizontal. |
| Mapa visible | PASS | Teselas, localidades, atribución y controles visibles a 390×844 y 1440×870; canvas 330×190 y 676×260 px. macOS limitó alto de escritorio a 870 px; no se obtuvo 1440×900 exacto. |
| Places buscar/elegir / no resultado | BLOCKED | No se logró enviar texto al campo interno en Safari; no hubo llamada de búsqueda ni sugerencia. No cuenta como no-result del proveedor. |
| Punto por clic/arrastre | BLOCKED | Sin automatización física del puntero; no se simuló con eventos DOM. |
| Fallback manual / alta / refresh / baja lógica | PASS | Fixture UI propio UBI-30004; coordenadas guardadas exactas, fila confirmada tras lectura y luego Inactiva. |
| Editar / restauración de coordenadas / refresh | PASS | Formulario restauró coords anteriores; tras editarlas, recarga mostró nuevas coords y estado Inactiva. |
| Coordenadas inválidas / Cancelar | PASS | Fuera de rango mantuvo el modal sin mutación; Cancelar cerró sin guardar. |
| Fallo SDK / recuperación | BLOCKED | No se manipuló/bloqueó el SDK en QA independiente. |
| Requisito de viewport exacto 1440×900 | BLOCKED | La ventana macOS solo permitió 1440×870; el layout/mapa se vieron bien en ese tamaño cercano. |

**Dictamen:** `PARTIAL`, QA L2 no aprobada todavía. Los FAIL anteriores por buscar un elemento HTML `<canvas>` eran falsos positivos: Google Maps muestra teselas dentro de divs y se confirmó visualmente. Permanecen pendientes búsqueda/selección y no-result reales de Places, clic/arrastre, SDK fallback/recovery y viewport exacto 1440×900.

## Notas de ejecución

- Safari estuvo en el catálogo DEV y las pruebas de persistencia usaron únicamente el fixture Tester propio; UBI-30004 quedó Inactiva.
- Una inspección inicial trató la ausencia de un `<canvas>` nativo como mapa ausente. La revisión visual posterior confirmó el mapa en ambos tamaños medidos; los resultados finales de mapa son PASS.
- El intento de Places no obtuvo foco dentro del shadow root del widget (`document.activeElement` quedó en el DIV host); el texto no llegó al input, no se produjo solicitud de búsqueda y las coordenadas no cambiaron.
- No se dispuso de control de puntero físico para clic/arrastre. No se falsificaron interacciones por DOM.
- Safari fue restaurado al área de ventana que macOS permitió: `{0,30,1920,990}`; formulario cerrado al terminar.


## Decisión de cierre del PO — 2026-12-16

El PO ordenó cerrar SPEC05 y acepta el riesgo residual descrito en esta matriz. Este consentimiento no cambia los resultados Tester: QA L2 permanece `PARTIAL`, no `QA_PASSED`.
