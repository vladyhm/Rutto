# Quickstart de validación — SPEC 06 Operación en curso

## Prerrequisitos

- Candidata RuttoWeb y API construidas conforme al plan; trabajo limitado a DEV.
- Contenedor/API y DB de DEV verificados por Developer contra el destino autorizado antes de cualquier cambio.
- Antes de cualquier llamada Google, verificar proyecto autorizado y billing, Routes API habilitada, secreto de servidor y restricciones API/aplicación, y límites de cuota/alertas. No imprimir la clave.
- Sesión ADMIN sintética válida en DEV y datos sintéticos de una compañía: operador activo, unidad activa, ruta activa y registros de Jornada/Viaje/EventoJornada para consulta. No usar credenciales o datos reales.
- El Tester debe preparar sus propios fixtures L3 y registrar acuse de candidata, acceso y datos en el handoff antes de QA.

## Arranque local

```bash
npm start
```

Ejecutar desde la raíz del proyecto RuttoSystem, donde el paquete reenvía al Angular en `RuttoWeb`. La configuración local del proxy `/api/**` debe apuntar al API DEV autorizado. No cambiar ni reiniciar el contenedor compartido como parte del smoke web.

## Validación funcional

1. Iniciar sesión como rol autorizado y abrir **Operación en Curso → Programación de Viajes**.
2. Confirmar que Operadores, Rutas y Unidades usan las listas filtrables existentes y omiten registros inactivos. Probar selección por clic y por arrastrar/soltar en cada columna; ambas deben llenar el mismo bloque.
3. En Ubicaciones y Rutas, crear una Ruta entre dos ubicaciones con coordenadas sintéticas y comprobar que el modal no solicita distancia/duración. Al guardar, verificar que la tabla muestra la distancia/duración devueltas por Google y que los campos existentes quedan guardados. Editar solo el código/estado y confirmar que no dispara una llamada Routes; cambiar origen/destino y confirmar recálculo. Simular error del servicio y verificar que no hay escritura parcial y se muestra error recuperable.
4. Probar Limpiar y una confirmación incompleta. El primer caso vacía solo el borrador local; el segundo no escribe y comunica los campos faltantes.
5. Con fixtures sintéticos, seleccionar recursos y una hora de salida. Verificar que el fin se calcule con `DuracionEstimadaMinutos`; cuando sea NULL, capturar el fin manualmente. Confirmar y validar que existe exactamente una Jornada nueva abierta con `InicioEn` igual a salida programada y un Viaje programado asociado a esa Jornada y Ruta.
6. Repetir exactamente la solicitud de forma controlada y verificar que regresa el mismo resultado sin Jornada ni Viaje adicional. Intentar un intervalo que se traslape con el operador o unidad y verificar conflicto sin escritura parcial.
7. Abrir **Jornadas y Eventos**. Seleccionar la jornada creada y comprobar sus datos; la consulta debe mostrar una bitácora vacía claramente hasta que exista un evento real. Si hay eventos sintéticos preexistentes, comprobar el orden por `OcurridoEn` y datos opcionales. Confirmar que no se capturan estados/eventos ni hay filtros `desde`/`hasta` o filtros operativos de estado.
8. Verificar que no aparecen acciones de creación/edición/eliminación de jornada/eventos, ni solicitudes de escritura de eventos desde estas pantallas.
9. Repetir los escenarios prioritarios en los tamaños aprobados por SPEC, inicialmente 390×844 y 1440×900, incluyendo carga, vacío y error.
10. Retirar fixtures propios de forma selectiva en orden de dependencia y registrar verificación posterior sin filas residuales. Nunca borrar filas preexistentes ni ejecutar cleanup amplio.

## Resultado esperado

El guardado de Rutas calcula estimados y solo persiste tras una respuesta válida de Google; Programación reutiliza dichos valores y confirma Viaje/Jornada dentro de la compañía autenticada. Una colisión/reintento no crea duplicados ni escrituras parciales, y la bitácora permanece de solo lectura. El smoke Developer no sustituye el dictamen QA independiente requerido por L3.
