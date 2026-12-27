# Plan de pruebas — SPEC 07

**Entorno**: aplicación local `RuttoApp/Rutto/`; Android MAUI; viewport de referencia 390 × 884 px.  
**Datos**: valores ficticios de `spec.md`; no usar cuentas ni datos reales.

| Caso | Requisito | Preparación y pasos | Resultado esperado | Evidencia |
|---|---|---|---|---|
| QA07-001 | AC-001, AC-006 | Abrir las cuatro pantallas en 390 × 884 px y comparar cada captura lado a lado con el frame correspondiente; registrar diferencias por pantalla | Coinciden estructura, contenido, orden, alineación, escala, tipografía, colores, transparencia, gradientes, blur, sombras, bordes, espaciado e iconos; cero diferencias visuales pendientes | Capturas locales y registro del cotejo por pantalla |
| QA07-002 | AC-002 | Inspeccionar recursos de Figma y abrir las cuatro pantallas | Cada recurso y fuente visible es local, no vacío, corresponde a su slot y conserva proporción efectiva | Inventario de recursos y capturas |
| QA07-003 | AC-003 | Entrar, abrir Reportar incidencia y usar Atrás/volver | Se recorren Login → RegistroJornada → Incidencias → RegistroJornada sin error | Registro del recorrido |
| QA07-004 | AC-004 | En Incidencias, cambiar categoría, alternar evidencia, Registrar y repetir con Cancelar | Registrar incrementa solo el contador demo; Cancelar no lo incrementa | Estado visible antes/después |
| QA07-005 | AC-004 | Alternar Jornada/Recorridos y tocar Cerrar sesión | Se muestran las dos pantallas correspondientes y Login al cerrar sesión | Registro del recorrido |
| QA07-006 | AC-005 | Completar recorrido sin conexión y sin otorgar permisos | El flujo demo funciona sin solicitud de red, cámara o micrófono | Observación y revisión de código |
| QA07-007 | AC-001–AC-006 | Ejecutar build `net11.0-android` y registrar viewport/cotejos | Build y cotejos terminan o conservan diagnóstico exacto, sin declarar PASS cuando estén bloqueados | Salida en DEV_REPORT |

L1: Developer ejecuta estas comprobaciones y registra resultados reales. No se requiere dictamen independiente de Tester.
