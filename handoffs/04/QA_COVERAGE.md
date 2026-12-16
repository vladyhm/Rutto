# Cobertura QA independiente · SPEC 04

**Corte** 2026-12-12 · America/Mexico_City

**Evidencia** [Informe de QA independiente](TEST_REPORT.md)

| Caso | Criterio | Dictamen del primer corte | Evidencia y límites |
| --- | --- | --- | --- |
| QA-01 · Panel estático | SC-001 | PASS | Panel ilustrativo completo; cero solicitudes de catálogo ni escrituras. |
| QA-02 · Responsive y modales | SC-005 | PASS | 390 × 844 y 1440 × 900 con modales accesibles y guardado real de Ubicación. |
| QA-03 · CRUD Admin | SC-002 | FAIL | Unidad, Ubicación y Ruta pasan. Operador Save 503 en alta válida; SQL 1934. |
| QA-04 · Operador bloqueado | SC-003, SC-008 | PASS | 16/16 operaciones 403, tres rutas web denegadas y refresh revocado. |
| QA-05 · Aislamiento | SC-003 | FAIL | Tenant B invisible e intacto. Operador PUT 503 para un ID ajeno y uno ausente; ambos deben devolver 404. |
| QA-06 · Validación | SC-004 | FAIL | Validaciones de Unidad, Ubicación y Ruta ensayadas. Guardados negativos de Operador devuelven 503 y pierden el error específico. |
| QA-07 · Swagger y mapas | SC-006, SC-007 | PASS | Definición seleccionable con 16 operaciones y cero solicitudes a Google Maps. |
| QA-08 · Caída de servicio | SC-004 | PARTIAL | La UI se recupera de un 503 inyectado en navegador. Falta fallo real aislado de backend o SQL. |
| QA-09 · Frontera de datos | SC-009 | PASS | Frontera HTTP, procedimientos almacenados para CRUD y autoridad SQL comprobadas en fuente. |

| Comprobación adicional del primer corte | Criterio | Dictamen | Evidencia |
| --- | --- | --- | --- |
| Clic ilustrativo «Viajes» del menú lateral a 390 × 844 | SC-001 | BLOCKED | Timeout de 8 s al intentar click en `.side-link.muted` con texto exacto «Viajes». El menú lateral no es visible a ese ancho. |

## Retest de la corrección SQL · Operadores

| Caso | Criterio | Dictamen del retest | Evidencia |
| --- | --- | --- | --- |
| QA-03 · CRUD Admin de Operador | SC-002 | PASS | 201 con teléfono nulo, búsqueda y edición 200, baja lógica 204 y reactivación 200 con persistencia. |
| QA-05 · Aislamiento de Operador | SC-003 | PASS | B ausente del listado de A. PUT y DELETE 404 indistinguibles para IDs ajeno e inexistente. Estado B intacto. |
| QA-06 · Validación de Operador | SC-004 | PASS | Duplicado 409 y longitud 400 con sus códigos de contrato. Sin filas parciales. |
| Retiro de fixtures de Operadores | Evidencia DEV | PASS | Cero filas sintéticas residuales después de la limpieza. |

Se conserva el primer corte para todos los demás casos, incluido el hallazgo móvil pendiente y QA-08 parcial.

## Reconciliación de revalidación · 2026-12-14

Esta actualización añade evidencia reciente sin borrar el primer corte ni promover los bloqueos históricos. Ver [informe de QA](TEST_REPORT.md).

| Área/caso | Estado vigente | Revalidación y salida pendiente |
| --- | --- | --- |
| T006 · navegación/menu | PARTIAL / fallo responsive observado; retest del cambio nuevo BLOCKED por Mac bloqueada | Evidencia previa: viewports exactos en Safari Responsive Design Mode, DPR 1x. A 390×844, Operadores y Ubicaciones cargan, pero los enlaces `.side-link` caen fuera del viewport (x=406–874) y quedan recortados. A 1440×900, la navegación entre ambos catálogos funciona; el cuerpo medía 1442×902, con 2 px recortados. Fuente `catalog-shared.scss` presente: reglas nuevas definen sidebar horizontal desplazable (`overflow-x:auto`), logo de ancho mínimo y enlaces no encogibles; confirma intención del cambio, no comportamiento en navegador. El retest se bloqueó: Safari avisó que la Mac estaba bloqueada y no permitió desbloqueo automático; no se pudo configurar viewport, medir ancho ni interactuar. Condición: repetir ambos viewports con Mac desbloqueada. El clic «Viajes» se conserva BLOCKED histórico y no se repitió porque no forma parte del menú aprobado. |
| QA-03/05/06 · catálogo | PASS en retests documentados para los escenarios ejercitados; conservar FAIL del primer corte | El retest del Tester corrigió Operador CRUD, aislamiento y validación. El corte original había aprobado esos escenarios en Unidad, Ubicación y Ruta; Developer registró el 2026-12-13 regresión de alta/edición y refresco para los cuatro catálogos con limpieza sin residuos. T016 sigue PARTIAL: falta completar bajo el smoke vigente el conjunto de validación y aislamiento de los cuatro recursos. |
| QA-08 · caída de dependencia | PARTIAL | Solo está acreditado el 503 simulado en la capa navegador y su recuperación UI. Salida: ejecutar con dependencia backend o SQL realmente indisponible en instancia DEV aislada; verificar recuperación y ausencia de persistencia parcial sin interrumpir servicios compartidos. |
| Residuos de revalidación | Sin nuevos residuos | El corte del 2026-12-14 fue de solo lectura y no creó fixtures. Limpieza documentada en corridas anteriores permanece como evidencia de esas corridas, no como una limpieza ejecutada hoy. |

**Dictamen de gates L3:** T006 permanece abierto por el menú móvil inaccesible visualmente y el recorte de 2 px en desktop; QA-08 sigue PARTIAL, sin falla real de dependencia aislada; T016 requiere completar el smoke de validación/aislamiento de los cuatro catálogos. No se recomienda promover el QA general ni declarar cerrado el SPEC con esta evidencia.
