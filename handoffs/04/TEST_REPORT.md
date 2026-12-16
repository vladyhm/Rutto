# Informe de QA independiente · SPEC 04

**Productor** Tester de Tribu 01

**Corte** 2026-12-12 · America/Mexico_City

**Acuse** Desde macOS ARM64 comprobé la imagen activa publicada en `mantarraya-dev-2` contra la huella del informe técnico, Swagger HTTP 200, SQL DEV coincidente con SECRET y 13 procedimientos visibles. Verifiqué RuttoWeb en `http://localhost:4301` sobre IPv6 y su proxy a `127.0.0.1:15010` mediante una ruta protegida. El servicio Docker de referencia ocupaba la misma numeración en IPv4 y devolvía HTML en esa ruta. Para probar el producto inicié el servidor Angular de RuttoWeb en IPv6 y verifiqué el proxy antes de iniciar sesión. Usé HTTP directo y Chromium temporal `160.0.8195.19`. [Handoff](CURRENT_TASK.md) · [Informe técnico](DEV_REPORT.md)

**Dictamen del primer corte** FAIL por CRUD de Operadores, con resultados independientes positivos en los otros tres catálogos y en la autorización UI/API. El fallo de dependencia en el origen API/SQL sigue sin ejecutar en un servicio aislado.

## Ejecución y resultados

| Caso | Resultado | Evidencia y límites |
| --- | --- | --- |
| QA-01 · Panel estático | PASS | Inicié sesión como Administrador sintético y observé cuatro indicadores, gráfica, viajes, eventos y enlaces de catálogos. En 1440 × 900, pulsar los textos ilustrativos Viajes y Jornadas no emitió tráfico a la API. La sesión de panel no hizo llamadas a catálogos ni escrituras. |
| QA-02 · Mobile layout | PASS | A 390 × 844 y 1440 × 900 medí el ancho del documento, abrí el panel y los modales de Operador, Unidad y Ruta y comprobé los controles Guardar/Cancelar. En el modal Ubicación recorrí los campos, guardé datos sintéticos (HTTP 201), confirmé la fila visible y repetí en ambas medidas. Las listas de navegador se filtraron en el proxy de prueba para evitar capturar filas preexistentes. En móvil el menú lateral ilustrativo no era visible. La prueba de interacción con ese menú se acredita en escritorio. |
| QA-03 · CRUD de Administrador | FAIL | Unidad, Ubicación y Ruta completaron alta (201), búsqueda/listado filtrado, edición (200), baja lógica (204) y reactivación (200). Operador devolvió 503 para el alta válida con teléfono ausente/nulo, en dos ejecuciones. |
| QA-04 · Operador denegado | PASS | El Operador sintético obtuvo un token vía autenticación y recibió 403 en las 16 operaciones del catálogo. La web rechazó la sesión, revocó el refresh (200), no persistió refresh y devolvió a Login desde las tres rutas protegidas. |
| QA-05 · Aislamiento | FAIL | En los cuatro catálogos, la búsqueda en A no devolvió filas B y la comprobación SQL mostró los estados y datos de B intactos. Para Unidad, Ubicación y Ruta, editar y dar de baja un ID B devolvió 404 indistinguible de un ID ausente. En Operador, dar de baja devolvió 404 y editar devolvió 503 para ambos IDs. La respuesta esperada de contrato es 404. |
| QA-06 · Validación | FAIL | Duplicados de Unidad y Ruta devolvieron 409, coordenadas fuera de rango, distancia/duración no positivas y uso de ubicación ajena, inactiva o ausente devolvieron 400. La baja de Ubicación en uso devolvió 409 y se conservó activa. Operador devolvió 503 donde se esperaba 409 en duplicado y 400 en nombre de más de 200 caracteres. |
| QA-07 · Swagger y mapa | PASS | Seleccioné `RAG-RUTTO` en Swagger UI y Chromium mostró 16 operaciones para cuatro recursos. El modal mostró el mapa ilustrativo y la captura de red no registró solicitudes a Google Maps en ambos tamaños. |
| QA-08 · Caída de dependencia | PARTIAL | Simulé 503 solo en Chromium mediante interceptación de listados y guardado. La pantalla mostró un error recuperable, conservó valores del formulario, permitió cancelar y volvió a listar al retirar el fallo. El guardado simulado no llegó al backend. Falta probar la respuesta real con backend o SQL indisponible en un entorno aislado. |
| QA-09 · Frontera API/SP | PASS | Revisé el cliente Angular de catálogos, el controlador, el repositorio y los 13 procedimientos. Angular usa el cliente HTTP, la compañía se toma del contexto autenticado, el repositorio usa `CommandType.StoredProcedure` y el SQL contiene reglas de autorización, compañía, validación y transacciones. El defecto 1934 de los módulos desplegados se registra por separado. |

## Hallazgo reproducido · Operadores

La invocación aislada, transaccional y saneada de `RUTTO.Catalog_Operador_Save` devolvió SQL 1934. El motor señaló explícitamente que `QUOTED_IDENTIFIER` tiene una configuración incorrecta para el INSERT en presencia de índices filtrados. En el catálogo, las 13 definiciones de RUTTO tenían `uses_quoted_identifier = 0`. La tabla Operador tiene un índice filtrado y el intento diagnóstico terminó sin cuenta ni fila persistida. El HTTP 503 sigue siendo un fallo en los casos que esperaban 201, 404, 409 o 400.

Preparé cuentas de Administrador y Operador sintéticas en la compañía del contexto DEV y un segundo tenant totalmente sintético. No usé la cuenta de bootstrap ni cambié registros de negocio existentes. Eliminé de forma selectiva los fixtures de ambas corridas y el diagnóstico; sus consultas post-limpieza devolvieron cero filas residuales. No se dirigieron solicitudes a 15008 ni se reiniciaron los servicios compartidos. Falta la regresión de persistencia tras reinicio aislado.

[Panel a 1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec04-qa-panel-1440.png) · [Modal a 390 × 844](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec04-qa-ubicacion-390.png) · [Modal a 1440 × 900](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec04-qa-ubicacion-1440.png) · [Swagger](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec04-qa-swagger.png)

### Evidencia del paso móvil no ejecutable

En la primera comprobación a 390 × 844, tras renderizar los indicadores e inspeccionar el ancho del documento, el verificador intentó `page.locator('.side-link.muted').getByText('Viajes', { exact: true }).click()`. Venció el timeout de 8 s porque el menú lateral no está visible a ese ancho. Se conserva ese resultado como **BLOCKED** para la interacción ilustrativa móvil. La observación de presentación móvil y la interacción equivalente en escritorio corresponden a pasos distintos.

En una corrida separada de navegador, la presentación a 390 × 844 volvió a mostrar todos los bloques e indicadores previstos sin desbordamiento ni solicitudes de catálogo. Se capturó antes de cualquier acción sobre el menú. Repetí la denegación de Operador, los modales y el guardado de Ubicación, la ausencia de solicitudes a Google Maps y la recuperación de 503 simulado. No se invocó `Catalog_Operador_Save` en esta corrida. La consulta post-limpieza de cuentas, roles, membresías, refresh, compañía, asociaciones y filas de los cuatro catálogos volvió a devolver cero residuos. [Captura del panel móvil](/Users/snivper/.codex/visualizations/2026/12/09/01a25cb4-7558-7110-ae9d-ebc1be58f39a/spec04-qa-panel-390.png)

## Retest de Operadores · corrección de los procedimientos

**Corte** 2026-12-12 · America/Mexico_City

Tras el aviso de Coordinator, verifiqué desde macOS la misma imagen API DEV en `mantarraya-dev-2` y 13/13 módulos visibles con `uses_quoted_identifier=1` y `uses_ansi_nulls=1`. Repetí exclusivamente los casos afectados de Operadores con un Administrador sintético y un segundo tenant sintético nuevos, sobre el puerto 15010.

| Caso | Dictamen del retest | Evidencia |
| --- | --- | --- |
| QA-03 · CRUD | PASS | Alta con teléfono nulo 201. Listado y búsqueda encontraron la fila. Edición 200, baja lógica 204 con estado inactivo en el listado y reactivación 200 con estado activo. |
| QA-05 · Aislamiento | PASS | La búsqueda de A omitió el registro B. PUT y DELETE devolvieron 404 con el mismo cuerpo para los IDs ajeno e inexistente. Verifiqué en SQL que la fila B quedó intacta. |
| QA-06 · Validación | PASS | Alta con código duplicado devolvió 409 `DUPLICATE_CODE`. Alta con nombre de 201 caracteres devolvió 400 `INVALID_REQUEST`. SQL confirmó que las solicitudes fallidas no insertaron filas. |

La limpieza selectiva incluyó operador, cuenta, membresía, asignación de rol, refresh, compañía sintética y asociación. Las lecturas post-limpieza devolvieron cero residuos. Se conservan el FAIL inicial, las evidencias de navegador y el hallazgo móvil del clic en «Viajes» con `.side-link.muted`. Continúa pendiente comprobar la caída real de una dependencia en una instancia aislada. Este retest se limita a los casos de Operadores.

## Revalidación de navegación y estado vigente

**Corte** 2026-12-14 · America/Mexico_City

**Destino** Aplicación local autenticada con API DEV autorizada `mantarraya-dev-2`/15010. Se usó la sesión ya abierta; no se consultaron ni imprimieron credenciales. No se hicieron escrituras ni se iniciaron/detuvieron servicios.

| Comprobación | Resultado | Pasos y límites |
| --- | --- | --- |
| T006 · menú y navegación aprobados | PARTIAL / fallo responsive observado | En Safari Responsive Design Mode confirmé exactamente 390×844 y 1440×900 (DPR 1x). A 390×844: Operadores y Unidades y Ubicaciones y Rutas cargaron; sus rutas cambiaron al pulsar los enlaces desde el árbol accesible. La inspección de solo lectura indicó `innerWidth=390`, `innerHeight=844`, `documentElement.scrollWidth=390` y `body.scrollWidth=390`, pero los tres enlaces `.side-link` quedaron en x=406–874, fuera del viewport, recortados por `overflow-x:hidden`. El toggle cambia el estado accesible y el diseño visual, pero no pone las tres opciones dentro del ancho visible. No se acredita navegación móvil utilizable ni PASS. A 1440×900, Panel Operativo ya estaba verificado en el corte anterior; en esta corrida navegué Operadores → Ubicaciones → Operadores, y ambas tablas renderizaron. El cuerpo inspeccionado mide 1442×902 frente al viewport 1440×900 con `overflow-x:hidden`, lo que indica recorte horizontal residual de 2 px; no impide la navegación en desktop, pero impide afirmar ausencia total de overflow. |
| T016 · refresco de catálogos tras alta/edición | PARCIAL | Evidencia de Tester anterior cubre CRUD, validación y aislamiento del primer corte y el retest de Operadores; Developer reportó el 2026-12-13 regresión de altas/ediciones de los cuatro catálogos, dos ediciones consecutivas de Operador, refresco visible y cero residuos. En esta revalidación independiente, Ubicaciones y Rutas abrió con tabla y filas visibles, sin guardar cambios. No repetí mutaciones sintéticas en este corte: sigue pendiente completar el smoke T016 de validación y aislamiento para los cuatro recursos bajo la evidencia más reciente. |
| QA-08 · indisponibilidad de dependencia | PARTIAL | El registro vigente solo demuestra recuperación UI ante 503 interceptado en navegador, que no llegó al backend. No se provocó ni acredita una caída real aislada de API o SQL. Para completar el caso se requiere una instancia DEV aislada que permita interrumpir una dependencia sin afectar servicios compartidos y verificar error, recuperación y ausencia de escrituras parciales. No se alteró servicio alguno en este corte. |

La revalidación exacta confirma que el menú móvil actual no expone visualmente sus enlaces dentro del viewport 390 px aunque estos se mantengan en el árbol accesible; además, el documento oculta un excedente horizontal de 2 px en 1440×900. El antiguo paso móvil de clic en «Viajes» se conserva como **BLOCKED histórico**: no se repitió porque «Viajes» fue retirado del menú aprobado y su clic ya no es parte de T006. No se convierte ese resultado histórico en PASS. No se generaron fixtures en este corte; no hubo residuos que limpiar. El historial QA-01 a QA-09 y sus dictámenes previos se mantienen.

**Gates L3 para conciliación:** T006 requiere corregir y revalidar la disponibilidad visual/uso de los tres enlaces a 390×844 y retirar el recorte de 2 px a 1440×900; QA-08 requiere ensayo aislado de dependencia real; T016 requiere cerrar el smoke completo de validaciones y aislamiento de los cuatro catálogos. En consecuencia, este informe no recomienda cierre formal todavía.

### Intento de retest del menú compacto actualizado

**Corte** 2026-12-14 · America/Mexico_City · **Resultado independiente: BLOCKED por entorno**

El coordinador pidió revalidar el cambio de `RuttoWeb/src/app/features/catalogs/catalog-shared.scss` en Safari autenticado a 390×844 y 1440×900, sin mutaciones. El archivo fuente está disponible y sus reglas responsive definen una barra lateral horizontal con `overflow-x:auto`, logo con ancho mínimo fijo y enlaces que no se encogen; esto es evidencia de la implementación prevista, no confirma el resultado compilado ni el comportamiento real. `cua.getApp('Safari')` respondió: “The Mac is locked and automatic unlock could not unlock it.” No pude inspeccionar la versión compilada, entrar a Responsive Design Mode, medir el ancho del documento ni hacer clic en el menú. Por tanto, el cambio fuente pendiente de verificación no altera el PARTIAL previo de T006, y no se afirma PASS ni regresión del código nuevo. Condición de salida: desbloquear la Mac y repetir la comprobación visual/interactiva en ambos tamaños, incluido el scroll horizontal del menú y el overflow desktop. No hubo interacción, escrituras ni residuos en este intento.
