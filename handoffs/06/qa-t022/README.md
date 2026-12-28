# SPEC06 · T022 · QA SQL independiente

Ejecuta los casos de idempotencia y aislamiento contra el procedimiento desplegado en DEV. La prueba de fallo intermedio usa una copia temporal instrumentada de ese procedimiento, tablas temporales y autorización sintética. No prueba un fallo inducido en las tablas reales.

## Ejecución controlada

Requiere .NET 8, acceso SQL autorizado a MarVirtualDb_Dev y la versión de procedimiento cuyo SHA256 UTF-8 figura en Program.cs. Proporcionar la cadena por el mecanismo privado del entorno mediante `RUTTO_QA_CONNECTION`. Definir `RUTTO_QA_WRITE=DEV_SYNTHETIC_ROLLBACK` únicamente en una sesión de prueba autorizada. No guardar ni imprimir credenciales.

Ejecutar `dotnet run --project handoffs/06/qa-t022/qa-t022.csproj` desde la raíz. El programa verifica destino y hash antes de escribir. Requiere además `RUTTO_QA_COMPANY_ID`, `RUTTO_QA_USER_ID`, `RUTTO_QA_APPLICATION_ID` y `RUTTO_QA_USERNAME` suministrados por el mecanismo privado de QA. Valida esa combinación exacta, su pertenencia activa y el rol RUTTO Administrador mediante lectura y el SP. No elige otro administrador si falta el contexto. Crea fixtures con prefijo único T022QA dentro de transacciones. No modifica permisos. Revierte las transacciones y verifica ausencia por etiquetas exactas y compañía sintética. Las tablas y el procedimiento de la prueba de fallo son temporales de sesión. Si falla la limpieza o cambia el hash, detener y revisar antes de repetir.

El acceso SQL directo limita la evidencia a la capa de procedimientos. No cubre autenticación HTTP ni concurrencia. No se ejecuta Routes ni se usa producción.
