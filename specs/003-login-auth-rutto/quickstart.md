# Quickstart DEV · SPEC 03

## Entorno aprobado

- **API:** `/Volumes/Proyectos/API_dev/Mantarraya.Auth.Api`, publicada en Docker como `mantarraya-dev`, `127.0.0.1:15008 → 8080`. GET Swagger local devolvió HTTP 200.
- **SQL Server:** contenedor `sql-dev`, puerto publicado `127.0.0.1:1433 → 1433`.
- **Credenciales:** leer solo desde `.secrets/Credenciales.env`. No copiarlas a terminal visible, SQL, reportes, commits ni capturas. El archivo incluye comandos shell además de pares clave/valor; no ejecutarlo con `source`.
- **Conexión ya probada para la BD:** `pytds` en macOS a `127.0.0.1:1433`; handoff de SPEC 01 confirmó `DB_NAME()` contra la base configurada en SECRET. Si ese cliente no está disponible, usar el `sqlcmd` que existe dentro de `sql-dev` y pasar secretos de forma segura, sin abrir un túnel SSH.

## Resultado preflight SPEC 03

- Contenedores activos confirmados: `sql-dev` y `mantarraya-dev`.
- `GET /swagger/index.html`: HTTP 200. `GET /swagger/Auth/swagger.json` listó las rutas Auth existentes, incluidas login, Google challenge/login, refresh y logout; ninguna ruta nueva se propone.
- La conexión DEV del bootstrap confirmó `DB_NAME() = MarVirtualDb_Dev`, coincidente con el destino configurado en SECRET.
- El resultado del bootstrap y sus límites están en [DEV_REPORT](../../handoffs/03/DEV_REPORT.md). El login HTTP de RUTTO todavía no está habilitado; el preflight y bootstrap no son prueba funcional.

## Preflight de Developer

1. Confirmar que los contenedores `mantarraya-dev` y `sql-dev` están activos y que los mapeos locales coinciden con los indicados arriba.
2. Confirmar que `GET http://127.0.0.1:15008/swagger/index.html` responde HTTP 200. Esto confirma disponibilidad HTTP/Swagger; no acredita login.
3. Con SQL en modo lectura, comprobar `DB_NAME()`, versión y `EngineEdition`; comparar el nombre efectivo con SECRET sin imprimir secretos. Verificar de forma proyectada únicamente: aplicación RUTTO, membership y roles RUTTO, y company applications activas. No leer hashes, tokens u otros datos personales.
4. Si la aplicación está inactiva/duplicada o la base no coincide con DEV, detener cualquier mutación y reportar el bloqueo sin incluir GUIDs.
5. El bootstrap administrativo inicial ya fue ejecutado y verificado según [DEV_REPORT](../../handoffs/03/DEV_REPORT.md); no repetirlo como parte de pruebas funcionales. Para nuevas verificaciones y QA, usar exclusivamente fixtures sintéticos.
6. Confirmar configuración DEV de origen permitido/client ID Google y compañía default; no imprimir valores secretos. No probar login de producción.
7. En modo de solo lectura, identificar las tablas, índices y procedimientos Auth ya existentes que gestionan identidad Google, challenge e invitaciones; verificar su ámbito por aplicación, unicidad, expiración y consumo único/atómico. Registrar nombres y resultados saneados en `handoffs/03/DEV_REPORT.md`. No aplicar DDL ni crear endpoints; si falta una garantía, detener el subflujo y escalar.

## Matriz funcional a ejecutar al implementar

Usar usuarios sintéticos para el resto de los casos. Para Google, usar credenciales y cuentas de prueba autorizadas por Google; no usar invitaciones/productos reales.

| Caso | Preparación resumida | Esperado |
| --- | --- | --- |
| Password válido Administrador | Usuario DEV con membership y rol RUTTO, estados elegibles | JWT RUTTO, compañía de servidor, Principal |
| Password válido Operador | Operador activo vinculado a usuario en compañía default | Misma sesión/destino Principal |
| Password inválido | Credencial incorrecta | `401` genérico, sin sesión/refresh |
| Mantener sesión iniciada | Login válido con casilla marcada y desmarcada; recargar pestaña en ambos casos | Marcada restaura desde refresh persistido; desmarcada retorna a Login tras recarga |
| Usuario inactivo, bloqueado, eliminado, no verificado o sin aprobación | Una condición por fixture sintético | Denegado, sin sesión |
| Usuario sin membership/rol RUTTO | Cuenta sintética de otra app | Denegado sin filtrar su existencia |
| Operador sin asociación en compañía default | Usuario con rol Operador, asociación ausente/inactiva | Denegado |
| Google sujeto vinculado | ID token válido y challenge actual | Misma sesión/compañía que password |
| Google primer vínculo con invitación | Invitación válida, no usada y no expirada | Vínculo atómico y acceso; reuso denegado |
| Google no vinculado ni invitado | Cuenta/sujeto de prueba sin vínculo | Denegado, no auto-vincula por correo |
| Google token/challenge inválido | Expirado, nonce erróneo/reutilizado, firma/audience incorrecta | Denegado sin sesión |
| Principal directa anónima/token expirado | Navegar ruta directa, vencer/revocar sesión | Vuelve a Login; no muestra contenido |
| Layout en viewport 390×844 | Abrir Login y Principal con viewport de 390×844 CSS px | Sin desbordamiento horizontal; logo y contenido alineados dentro del panel |
| Layout en viewport 1440×900 | Abrir Login y Principal con viewport de 1440×900 CSS px | Sin desbordamiento horizontal; logo y contenido alineados dentro del panel |

## Evidencia y limpieza

Developer guarda `DEV_REPORT.md` con productor, fecha/zona, versión, destino efectivo saneado, hashes de archivos si aplica, pasos y resultados. Tester registra acuse, matriz `QA_COVERAGE.md` y `TEST_REPORT.md` desde su entorno. No incluir contraseñas, tokens, correos ni datos personales. Los fixtures sintéticos se eliminan al finalizar.
