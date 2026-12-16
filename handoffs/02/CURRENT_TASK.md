# Seguimiento · SPEC 02

Estado formal **CLOSED** · Nivel **L2** · Corte 2026-12-10, America/Mexico_City  
Alcance: diseño de una pantalla login-cover de RUTTO con la plantilla Angular aprobada, logo local y colores del nodo Figma.  
Destino: `RuttoWeb`. El cierre inicial se registró por orden expresa del PO: «terminemos». T001–T006 pasaron; T007–T008 registran la corrección visual posterior solicitada por el PO. Candidata inicial `4877ccd896e3b8b6a4d81af4d357918eb8ed6e2b11dd840197162226c68527e9`. [Informe Developer](DEV_REPORT.md) · [Informe Tester](TEST_REPORT.md) · [Cobertura QA](QA_COVERAGE.md).  
Fuentes: [SPEC](../../specs/002-login-cover-rutto/spec.md), [Plan](../../specs/002-login-cover-rutto/plan.md), [Tasks](../../specs/002-login-cover-rutto/tasks.md), [matriz](../../specs/002-login-cover-rutto/quickstart.md).

| Referencia | Siguiente acción | Responsable | Estado del trabajo | Dependencia y condición de salida | Evidencia y siguiente responsable | Acción manual del Product Owner |
| --- | --- | --- | --- | --- | --- | --- |
| — | Sin acciones pendientes; SPEC 02 cerrado conforme a la orden expresa del PO | Coordinator | CLOSED | T001–T018 completas; build y QA independiente PASS | DEV_REPORT, TEST_REPORT y QA_COVERAGE actualizados | No |

**Cierre:** el PO ya había ordenado terminar SPEC 02; T001–T018 están completas, incluido el último retest independiente PASS.

**Resultado:** build producción con `CI=true` exitoso; Karma **3/3**; QA-01–QA-05 **PASS**. Viewports 390 × 844 y 1440 × 900 sin desbordamiento. Submit, Enter y Google no navegaron ni generaron solicitudes. `RuttoWeb/node_modules` apunta a `/private/tmp/rutto-web-deps-20261210/node_modules` para evitar escrituras lentas en el volumen compartido.

## Historial

- 2026-12-10 · Coordinator inspeccionó la plantilla y Figma; preparó SPEC, plan, tareas y checklist.
- 2026-12-10 · PO autorizó implementación y pidió terminar SPEC 02. Developer completó T001–T005; Tester completó T006 y aprobó QA-01–QA-05.
- 2026-12-10 · La instalación se trasladó del volumen compartido a disco local. El override de `brace-expansion` se acotó para conservar la API esperada por `minimatch` 3.x y mantener versiones corregidas.
- 2026-12-10 · Build y Karma pasan con `CI=true`. Esa variable evita el SIGABRT de caché LMDB en este sandbox; no se cambió la configuración de Angular. [Incidente documentado](https://github.com/openai/codex/issues/27218).
- 2026-12-10 · Cierre registrado por orden previa del PO: «terminemos».
- 2026-12-10 · El PO detectó diferencias visuales en el panel izquierdo y pidió corregir el recuadro, la ubicación del logo, la tipografía y el acomodo según Figma. Se reabrió SPEC 02 para T007–T008; cierre anterior preservado en esta historia.
- 2026-12-10 · Tras aprobar T007–T008, el PO pidió centrar el logo, aumentar el aire vertical y reducir el tamaño aparente del texto. Se reabre SPEC 02 para T009–T010.
- 2026-12-10 · T009–T010 pasaron a escala del nodo de Figma. El PO mostró el login a pantalla completa y pidió más tamaño para los textos y mejor alineación. Se reabre SPEC 02 para T011–T012 en escritorio amplio y móvil.
- 2026-12-10 · T011–T012 pasaron en 1440, 1875, 1920 y móvil. El PO pidió que el comportamiento responsive siga el login-cover de la plantilla. Se reabre SPEC 02 para T013–T014.
- 2026-12-10 · T015–T016 aprobaron el aumento del logo. El PO pidió intensificar ligeramente los colores del degradado izquierdo. Se reabre SPEC 02 para T017–T018.
- 2026-12-10 · T017–T018 pasaron; el degradado fue intensificado y conservó legibilidad y transición continua. Cierre final del SPEC 02 conforme a la orden previa del PO.
- 2026-12-10 · Aclaración del PO: alcance limitado a la página Login. Se quitaron del árbol `src` los módulos de páginas, errores y flujos de autenticación que no usa Login. Se conservaron solo la pantalla `auth/cover/login`, el shell Angular, los estilos globales necesarios, logo y Google. Build posterior a la limpieza pasó; artefactos `dist` y temporales de instalación/QA se eliminaron, conservando reportes, capturas y dependencias enlazadas.
