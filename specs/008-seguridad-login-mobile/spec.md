# SPEC 08 — Seguridad de Login para RUTTO Mobile

**Estado**: `CLOSED` — cierre autorizado expresamente por el PO el 2026-12-24, aceptando los pendientes documentados de T019/T020 (iPhone) y T021 (QA independiente de sesión real). Los resultados parciales no se elevan a PASS.
**Nivel**: L3 — autenticación, sesión y autorización de rutas móviles.
**Proyecto**: `RuttoApp/Rutto/` (.NET MAUI).
**Referencia de comportamiento**: `D:\Proyectos\Hineba\HinebaApp`, SPEC 025 y su cliente Auth MAUI. Reutilizar rutas Auth existentes; no crear endpoints.

## Objetivo

Reemplazar el acceso ficticio de RUTTO Mobile por autenticación real DEV y autorizar las pantallas móviles mediante la respuesta vigente de `my-screens`. La app debe respetar la política de denegación segura de HINEBA y conservar el diseño existente de Login salvo los ajustes funcionales de los campos.

## Alcance y límites

- Aceptar correo/usuario y contraseña en Login, llamar al Auth existente con `applicationCode=RUTTO`, conservar tokens de acuerdo con el patrón MAUI HINEBA y consultar pantallas autorizadas antes de abrir una ruta protegida.
- El alcance de rutas acordado por el PO para la cuenta `cuenta QA autorizada` es `registro-jornada`, `incidencias` y `jornadas-registradas`.
- Objetivo DEV RUTTO confirmado por el PO: `https://api-dev-rutto.mar-virtual.com:8443/api/`. El preflight de solo lectura validó TLS y publicación Auth: `GET /api/Auth/my-screens` devolvió 401 anónimo; `GET /api/Auth/login`, `/refresh` y `/logout` devolvieron 405 (rutas POST). Swagger común devolvió 404. Aún falta validar payloads autenticados y la lista efectiva de pantallas.
- No usar producción, no exponer ni persistir contraseña/token en logs/evidencia, no almacenar contraseñas y no crear rutas HTTP nuevas.
- No cambiar contraseñas ni otorgar acceso fuera de RUTTO. Cualquier grant debe limitarse a la cuenta identificada y a las tres pantallas acordadas; si el mecanismo disponible es por rol y amplía acceso a otras cuentas, pausar y escalar al PO.
- Escribir a DB solo mediante mecanismo/procedimiento autorizado y después de preflight de solo lectura que confirme ambiente DEV, identidad única y alcance efectivo. La orden de permisos del PO aplica solo a DEV y a las tres rutas indicadas.

## Clarificaciones

### Sesión 2026-12-23

- Q: ¿Qué pantallas debe autorizar `my-screens` para `cuenta QA autorizada`? → A: RegistroJornada, Incidencias y JornadasRegistradas.
- Q: ¿Qué valores `route` debe devolver `my-screens` para esas pantallas? → A: `registro-jornada`, `incidencias`, `jornadas-registradas`.
- Q: ¿Qué transporte se autoriza para enviar credenciales al API DEV desde iPhone? → A: HTTPS accesible desde iPhone; el PO confirmó `https://api-dev-rutto.mar-virtual.com:8443/api/` el 2026-12-23.

## Historias y aceptación

### US1 — Iniciar sesión (P1)

Como operador RUTTO, quiero autenticarme con mi usuario/correo y contraseña para entrar a la app con una sesión emitida por el servidor.

- **AC-001**: Login envía los campos al endpoint existente `POST /api/Auth/login` con `applicationCode=RUTTO`.
- **AC-002**: Credenciales inválidas, cuenta no elegible o fallo de red permanecen en Login, limpian contraseña y no abren pantallas protegidas.
- **AC-003**: No se prellenan credenciales de demostración ni se escriben credenciales/tokens en logs o almacenamiento persistente.

### US2 — Autorizar pantallas (P1)

Como usuario autenticado, quiero que el servidor determine las pantallas permitidas antes de navegar.

- **AC-004**: Tras Login válido, la app consulta `GET /api/Auth/my-screens` con el bearer de la sesión.
- **AC-005**: La navegación a cada ruta móvil requiere coincidencia exacta entre ruta local y `screens[].route` recibida para la aplicación RUTTO.
- **AC-006**: Falta de permiso, respuesta inválida, aplicación incorrecta, error/401 o rutas desconocidas deniegan acceso y dejan sesión limpia o conservan solo una ruta autorizada.
- **AC-007**: Una sesión nueva empieza en Login y no restaura tokens/permisos después de terminar el proceso, siguiendo la política móvil de HINEBA.

### US3 — Permisos DEV del usuario indicado (P1)

Como PO, quiero que `cuenta QA autorizada` tenga las tres rutas móviles acordadas en RUTTO DEV.

- **AC-008**: Preflight identifica la cuenta exacta en DEV y el estado vigente de permisos sin mostrar identificadores sensibles ni credenciales.
- **AC-009**: Si faltan permisos, el cambio se limita a esa cuenta y a las tres rutas autorizadas, conserva membresías/permisos de otras apps y se registra con evidencia saneada y reversión.
- **AC-010**: Si no hay una mutación de alcance individual segura, la ejecución se detiene antes de un grant por rol más amplio y se presenta el impacto al PO.

### US4 — Corregir discrepancias visuales en iPhone (P1)

Como operador de RUTTO, quiero que las pantallas móviles conserven el diseño aprobado y que sus controles no se encimen en iPhone.

- **AC-011**: Login conserva el degradado de fondo aprobado; no se muestra únicamente una superficie plana con círculos decorativos. La evidencia se compara con el frame Figma aprobado en un iPhone y viewport registrados.
- **AC-012**: El menú inferior de RegistroJornada y JornadasRegistradas comparte tamaño y posición. En capturas tomadas en el mismo iPhone/orientación/viewport, bordes y dimensiones coinciden con una diferencia máxima de 1 dp.
- **AC-013**: En Incidencias, el botón de micrófono no toca ni se superpone con el área/controles de foto; conserva separación visible y no colisiona con Registrar, Cancelar o el borde inferior.
- **AC-014**: Las correcciones conservan los contenidos, iconos y jerarquía visual aprobados; Developer aporta capturas nuevas de los tres estados y cotejo contra la referencia correspondiente.

## Defectos visuales observados por el PO

Capturas actuales entregadas por el PO y conservadas en [`evidence/iphone-current/`](evidence/iphone-current/):

| Pantalla | Hallazgo | Criterio relacionado | Evidencia |
|---|---|---|---|
| Login | No se percibe el degradado de fondo; se ven círculos sobre un fondo aparentemente plano. | AC-011 | `login-gradient.png` |
| RegistroJornada y JornadasRegistradas | Los menús inferiores tienen posición/composición distinta entre pantallas. | AC-012 | `registro-jornada-menu.png`, `jornadas-registradas-menu.png` |
| Incidencias | El botón de micrófono queda pegado al control de foto. | AC-013 | `incidencias-microphone.png` |

## Supuestos y preguntas pendientes

- Las rutas Auth existentes son `/api/Auth/login`, `/api/Auth/my-screens`, `/api/Auth/refresh` y `/api/Auth/logout`; contrato móvil y disponibilidad de `my-screens` en el contenedor DEV actual requieren preflight.
- RUTTO usa `ApplicationCode=RUTTO`; el `ApplicationId` y la semántica/rutas exactas de respuesta deben verificarse contra DEV antes de fijar validación de aplicación.
- Los defectos visuales reportados por PO el 2026-12-23 forman parte del alcance y no se consideran corregidos hasta captura/cotejo en iPhone.
- El endpoint TLS confirmado es `https://api-dev-rutto.mar-virtual.com:8443/api/`; no enviar credenciales reales por HTTP.
- El PO ingresará la contraseña directamente en el dispositivo durante el smoke; no se solicita ni registra en este handoff.
- La intervención de grants queda acotada a la autorización expresa ya dada por el PO, sujeta a confirmar identidad, ambiente y alcance sin impacto colateral.

## Criterios de éxito

- Se verifican con UI de la app los casos de acceso válido, credencial incorrecta, permiso ausente, respuesta `my-screens` inválida/no disponible y cierre/expiración.
- Las tres rutas solo se abren cuando sus slugs exactos se reciben para la aplicación RUTTO; cualquier otra ruta se deniega.
- Ningún secreto/token aparece en reportes/logs ni queda persistido por la app.
- El smoke autenticado con `cuenta QA autorizada` solo se ejecuta contra DEV y después de resolver transporte, registrar permisos y hacer preflight de destino.

