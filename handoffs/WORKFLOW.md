# RUTTO · flujo SDD

Aplica a cada SPEC de RUTTO, en cualquier chat de trabajo designado. Precedencia: Constitución y decisiones explícitas del PO → este flujo → guía de bloques → handoff vigente, sin ampliar permisos. Para iniciar, define SPEC y criterios, plan, tareas y pruebas; analiza su coherencia antes de implementar. En la carpeta del SPEC crea su handoff desde la [plantilla](templates/CURRENT_TASK.md), no en este archivo.

## Roles y estados

- **Coordinator:** clasifica, prepara, concilia evidencias, despacha y recibe; mantiene el estado formal.
- **Developer:** construye, corrige, hace preflight y smoke técnico y registra `DEV_REPORT.md`.
- **Tester:** L2/L3, comprueba preparación desde su entorno y ejecuta sus propios casos; registra `TEST_REPORT.md` y `QA_COVERAGE.md`.
- **PO (Vladimir):** decide alcance, cambios materiales, riesgo no cubierto, producción y cierre. No es responsable de la coordinación técnica.

`DRAFT → READY_FOR_DEV → IN_DEVELOPMENT`. En L1: `DEV_VERIFIED → READY_TO_CLOSE`. En L2/L3: `READY_FOR_QA → IN_QA → QA_PASSED → READY_TO_CLOSE`. Si QA falla, registrar el fallo, volver a desarrollo y repetir casos afectados y regresión pertinente. Nunca registrar `CLOSED` sin orden expresa del PO. Si hay excepción, conservar el riesgo y los dictámenes reales.

## Tabla global y despacho

En cada entrega o bloqueo, cualquiera de los tres roles publica una tabla global de **todo el SPEC**, no solo de su turno. Conciliar alcance, Tasks, matriz y evidencia; no incluir acciones terminadas. Coordinator conserva una sola tabla vigente al inicio de `CURRENT_TASK.md`; el historial queda separado. Usar las columnas de la [plantilla](templates/CURRENT_TASK.md) y solo estos responsables: `Coordinator`, `Developer`, `Tester`, `PO (Vladimir)`. No vaciar la tabla de un SPEC abierto si aún falta verificación o decisión de cierre.

1. Justo debajo, escribir una sola orden imperativa: **rol, tarea, acción y evidencia esperada**. Elegir la primera acción lista y autorizada según prioridad, incluidos desbloqueos. Si ya está en curso, citar el inicio y lo que falta, sin duplicarla. Si no hay acción lista, indicar el requisito exacto y su responsable; no inventar trabajo.
2. Si corresponde al mismo rol, ejecutar en ese turno, no enviarse un mensaje a sí mismo. Si cambia el rol, entregar de verdad por la vía autorizada; el texto de la orden no arranca otro agente. Usar el chat vigente por defecto y verificar el ID exacto devuelto por Codex, nunca reescribirlo. Ante un envío rechazado por `Invalid conversation`, verificar destino y reintentar solo una vez, si no hay un turno activo que impida el envío ni orden equivalente en cola. No reenviar un envío incierto sin verificar.
3. Distinguir escrito, recibido, cola confirmada e inicio real. Solo marcar `EN_CURSO` con evidencia. Coordinator procesa el resultado y continúa con la siguiente acción; si hay una limitación de despacho, registra la recuperación por vía autorizada y sigue lo independiente. No depender de un monitor.
4. Solo se pausa toda la ejecución si no queda trabajo independiente autorizado. Si solo el PO puede resolverlo, presentar en una línea recomendación, riesgo y acción siguiente; si el túnel o un servicio necesario no está disponible y se confirmó la caída, avisar con tramo, impacto y responsable. El aviso no detiene otros frentes.

## Trabajo local, datos y diagnóstico

Usar macOS/Bash y el entorno documentado de RUTTO. No asumir puertos, contenedores, conectores, accesos ni dependencias de otro proyecto. Para pruebas rutinarias no exigir acceso Docker ni recibo de imagen: registrar entorno/build verificables y no atribuir resultados a una candidata exacta sin evidencia. Developer y Tester preparan y reponen fixtures sintéticos dentro del alcance aprobado; documentan su finalidad y limpieza. No usar datos reales ni secretos en evidencias.

Antes de activar diagnóstico temporal en DEV, Developer demuestra en su propio entorno que puede recuperar la evidencia mínima por vía autorizada, con una muestra sintética o evidencia existente. Documentar campos permitidos y retiro verificable; no gastar el intento funcional en probar el acceso. Si no hay evidencia de lectura, reproducir localmente o usar evidencia accesible. Si un caso se bloquea, Coordinator nombra requisito, responsable y condición de salida, y despacha los independientes. Un resultado local o simulado no acredita integración.
