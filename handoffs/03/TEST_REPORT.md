# Informe de QA independiente · SPEC 03

**Productor** Tester de Tribu 01

**Corte** 2026-12-11 · America/Mexico_City

**Dictamen** PARTIAL. Credenciales, acceso a Principal, refresh, logout, presentación en dos tamaños y ruta negativa de Google comprobados en DEV. El inicio de sesión Google con identidad válida sigue bloqueado.

## Acuse de candidata y alcance

Leí el handoff, el informe técnico, la matriz y el contrato. Desde macOS confirmé que la imagen de API DEV en ejecución coincide con la huella de la candidata del informe técnico, que Swagger en 15008 y RuttoWeb en 4200 responden HTTP 200, y que la sesión SQL en 1433 corresponde a la base DEV indicada en SECRET. Ejecuté HTTP directo y Chromium aislado sobre la web real. Usé diez cuentas de prueba generadas para esta ejecución, dos elegibles y ocho variantes negativas, con asignaciones y vínculo de operador sintéticos. No incluí la cuenta de bootstrap ni una identidad real. [Informe técnico](DEV_REPORT.md) · [Matriz](../../specs/003-login-auth-rutto/quickstart.md)

## Resultados de ejecución

| Caso | Resultado | Evidencia saneada |
| --- | --- | --- |
| Credenciales Administrador y Operador | PASS | Administrador por correo y Operador por nombre de usuario devolvieron 200. Comparé aplicación, rol y compañía de servidor en respuesta y claims. La compañía coincide con la predeterminada de DEV. |
| Credenciales y elegibilidad negativas | PASS | Contraseña errónea y cuenta inexistente, además de cuentas inactivas, bloqueadas, eliminadas, sin verificación, sin aprobación, sin membresía, sin rol o con rol Operador sin vínculo activo, recibieron 401 con el mismo cuerpo. Se comprobó cero emisión de refresh antes de los casos positivos. Omitir la contraseña dio 400. |
| Principal y restauración | PASS | Navegar a Principal sin sesión devolvió a Login. A 390 × 844 y 1440 × 900, ambos roles llegaron a Principal vacía sin desbordamiento de Login ni Principal. La sesión de Administrador sin casilla regresó a Login al recargar. La de Operador con casilla persistió el refresh, lo rotó y restauró Principal. Tras revocar el refresh, otra recarga devolvió a Login y limpió el almacenamiento. |
| Rotación, replay y revocación | PASS | Ambos roles renovaron mediante HTTP 200 con reemplazo y mantuvieron aplicación, rol y compañía. El token sustituido devolvió 401. Logout devolvió 200 y el token revocado devolvió 401 al intentar renovar. |
| Google sin identidad real | PASS en los casos ejecutados | Desde 4200, challenge HTTP 200 con nonce presente y vencimiento futuro, y GIS HTTP 200 desde Chromium. Challenge y login desde 4301 devolvieron 403. Una credencial inventada desde 4200 devolvió 401 genérico sin sesión; no se siguió la selección de cuenta Google. |
| Google éxito, vínculo e invitación | BLOCKED | Falta una cuenta OAuth sintética autorizada y, para primer vínculo, una invitación sintética vigente. No se verificaron identidad vinculada, alta con invitación, falta de invitación con token válido ni expiración, desacoplamiento o replay de nonce con una credencial firmada y válida. |
| Logs y limpieza | PASS en el alcance comprobado | Revisé los logs de API del intervalo de ejecución para detectar valores literales de los fixtures y los tokens generados por HTTP. Cero coincidencias. Eliminé únicamente las filas sintéticas de cuentas, membresía, roles asignados, operador, refresh y challenges. Las consultas posteriores devolvieron cero residuos. |

La primera ejecución detectó errores del verificador de QA en el parseo de la fecha y el manejo de la vista vacía, junto con una variable de registro sin inicializar. Corregí el verificador y repetí con fixtures nuevos. La primera y segunda ejecuciones limpiaron sus propios datos. La candidata y su configuración permanecieron iguales.

El primer corte no incluyó el vencimiento del refresh, un fixture positivo con varias compañías ni el caso de token Google válido. Se comprobó selección de compañía configurada para ambos roles, rechazo de Operador sin vínculo y limpieza de sesión rechazada por revocación. La verificación del bootstrap es histórica y queda referida al informe técnico.

## Retest independiente · compañía y refresh vencido

**Corte** 2026-12-11 · America/Mexico_City

- **SC-004 · PASS.** Preparé un Operador sintético con dos vínculos operativos activos: uno en la compañía predeterminada real de DEV y otro en una segunda compañía enteramente sintética, con asociación RUTTO activa. Verifiqué los dos vínculos por SQL. El login HTTP devolvió 200 y tanto la respuesta como el JWT eligieron la predeterminada del servidor. La solicitud omitió selección de compañía. No se actualizó la compañía predeterminada ni su asociación, y ambas se preservaron.
- **Refresh vencido · PASS.** A partir de la sesión sintética emitida, actualicé una sola fila de refresh con una fecha anterior al reloj SQL. Acoté el cambio por aplicación, cuenta sintética y hash del refresh de esa sesión, y confirmé que estaba vencido y sin revocación previa. La renovación HTTP devolvió 401 sin emitir sesión. Desde Chromium, un contexto nuevo con ese refresh intentó acceder a Principal: recibió 401, regresó a Login y borró el refresh persistido. El conteo SQL confirmó que no se emitió un reemplazo.
- **Limpieza · PASS.** Retiré las filas nuevas de refresh, Operador, rol, membresía, cuenta, compañía sintética y su asociación. Las lecturas de control devolvieron cero residuos y la asociación predeterminada permaneció activa. La ejecución no cambió API, configuración, OAuth ni esquema.

El dictamen del SPEC sigue **PARTIAL** por los casos de Google que requieren una identidad OAuth sintética válida y, para el primer vínculo, una invitación de prueba. El vencimiento se verificó con fecha controlada en DEV, sin esperar el TTL natural.
