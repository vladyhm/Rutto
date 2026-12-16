# SPEC 03 · Autenticación RUTTO y pantalla Principal

**Feature Branch** `003-login-auth-rutto`  
**Created** 2026-12-10  
**Status** CLOSED · Nivel L3 (QA parcial; excepción Google aceptada por PO)  
**Input** Implementar en DEV el acceso RUTTO con usuario/contraseña y Google; tras autenticar, abrir una pantalla Principal inicialmente en blanco. Validar las cuentas como en HINEBA y adaptar el flujo Google de MarVirtualPlatform.

## Contexto

SPEC 02 dejó el Login de RUTTO como pantalla visual e inerte. Este SPEC activa ambos métodos en DEV y añade la ruta Principal vacía. HINEBA es la referencia para autenticación por usuario/contraseña, validación de la cuenta y sesión; MarVirtualPlatform aporta el patrón técnico de Google Identity Services con challenge/nonce e invitación o vínculo administrativo. Las reglas de aplicación y autorización serán propias de RUTTO, con compañías, roles Administrador y Operador y la relación opcional Operador–`security.Users` definida en SPEC 01. Despliegues y pruebas en producción quedan fuera del alcance.

## Clarifications

### Session 2026-12-10

- Google se vincula en el primer acceso mediante invitación o asociación administrativa explícita; no por coincidencia de correo. Se reutilizan las tablas y procedimientos de control existentes; no se crean tablas, columnas ni endpoints adicionales para este flujo.
- Si la cuenta tiene acceso a varias compañías, el servidor selecciona la predeterminada. No se presenta selector en la UI.
- Administrador y Operador llegan a Principal. Para el bootstrap, Administrador tiene rol global a nivel de aplicación; el servidor determina la compañía activa.
- La API objetivo es `API_dev/Mantarraya.Auth.Api`. Se reutilizan las rutas Auth existentes; no se agregan endpoints HTTP. Google está limitado actualmente a `ELFARO` y requiere adaptación.
- Recuperación/restablecimiento de contraseña queda fuera de este SPEC.
- El bootstrap inicial DEV de la cuenta autorizada por el PO quedó completado y documentado en el handoff. Se creó también el rol `Operador`, sin asignarlo durante ese bootstrap. No cambiar password ni compañía.

## User Scenarios & Testing

### US1 · Iniciar sesión con credenciales en DEV (P1)

Como usuario de RUTTO con cuenta habilitada, quiero ingresar con usuario o correo y contraseña para acceder a la aplicación en DEV.

**Why this priority**: credenciales es uno de los dos métodos de acceso requeridos y debe funcionar en DEV dentro del alcance de este SPEC.

**Independent Test**: con cuentas sintéticas y estados controlados, recorrer autenticación válida, datos vacíos/incorrectos, cuenta no elegible, creación de sesión y destino Principal.

**Acceptance Scenarios**:

1. **Given** una cuenta RUTTO válida y con rol Administrador u Operador, **When** presenta credenciales correctas, **Then** el servidor emite una sesión RUTTO y la aplicación abre Principal.
2. **Given** credenciales incorrectas o una cuenta eliminada, inactiva, no aprobada, no verificada, bloqueada o sin autorización RUTTO, **When** intenta autenticarse, **Then** se deniega el acceso, no se crea sesión y la respuesta no revela si el usuario existe.
3. **Given** un envío repetido mientras la solicitud sigue pendiente, **When** se vuelve a activar el botón, **Then** no se duplica el intento.
4. **Given** que la persona activa “Mantener sesión iniciada”, **When** el login termina, **Then** el refresh token puede restaurar la sesión después de recargar el navegador; si está desactivado, la sesión termina al cerrar/recargar la pestaña.

### US2 · Iniciar sesión con Google (P1)

Como usuario RUTTO vinculado con Google, quiero autenticarme con Google para entrar a la misma pantalla Principal.

**Independent Test**: probar identidad Google previamente vinculada, credencial inválida/expirada, nonce/challenge inválido, usuario no autorizado y vinculación inicial autorizada.

**Acceptance Scenarios**:

1. **Given** una identidad Google previamente vinculada a una cuenta RUTTO elegible, **When** completa el acceso de Google, **Then** RUTTO valida la identidad y autorización y abre Principal.
2. **Given** una cuenta todavía no vinculada, **When** completa la verificación Google y presenta una invitación válida o vínculo administrativo permitido, **Then** se crea la vinculación y se abre Principal.
3. **Given** una identidad no vinculada ni invitada, **When** intenta entrar, **Then** el acceso se deniega sin vincularla por coincidencia de correo y sin crear sesión.

### US3 · Llegar a Principal de forma autenticada (P1)

Como Administrador u Operador autenticado, quiero aterrizar en Principal, que por ahora no presenta contenido, y que su ruta no sea accesible sin sesión autorizada.

**Independent Test**: completar cada método de login, observar Principal vacía y probar acceso directo anónimo y expiración/revocación de sesión.

**Acceptance Scenarios**:

1. **Given** un inicio válido por cualquiera de los métodos, **When** termina la autenticación, **Then** ambos roles llegan a la misma ruta Principal y la vista no contiene módulos funcionales adicionales.
2. **Given** una persona sin sesión válida, **When** navega directamente a Principal, **Then** vuelve a Login y no obtiene información protegida.
3. **Given** varias compañías autorizadas para la cuenta, **When** se crea la sesión, **Then** el servidor establece la compañía predeterminada sin pedir selección en la UI.

### Edge Cases

- Respuesta de API ausente, malformada o lenta; el formulario recupera su estado, limpia contraseña y no deja sesión parcial.
- Error de conexión, configuración, origen no permitido o indisponibilidad del proveedor Google.
- Challenge vencido/reutilizado, token Google con firma/emisor/audiencia/nonce incorrectos, o invitación vencida/usada.
- Usuario válido en `security.Users` pero sin rol RUTTO, sin compañía elegible o sin vínculo Operador cuando sea requerido.
- Usuario asociado a varias compañías sin predeterminada vigente.
- Refresh expirado/revocado durante Principal; debe limpiar sesión y regresar a Login.

## Requirements

### Functional Requirements

- **FR-001**: RUTTO MUST habilitar usuario/correo y contraseña en DEV; la autenticación y autorización se validan en el servidor.
- **FR-002**: La validación MUST aceptar usuario o correo y contraseña, y seguir las reglas de elegibilidad del flujo HINEBA: cuenta existente, no eliminada, activa, aprobada (`SalesActivationStatus=true`), email confirmado (`EmailActivated=true`) y no bloqueada. La contraseña se valida en servidor y nunca se persiste ni registra en claro.
- **FR-003**: La respuesta de credenciales inválidas y cuentas no elegibles MUST evitar enumerar si una cuenta existe y MUST dejar la sesión en estado anónimo.
- **FR-004**: RUTTO MUST ofrecer Google como segundo método en DEV con validación servidor a servidor de la credencial Google, challenge de un uso y nonce.
- **FR-005**: La primera vinculación Google MUST requerir invitación vigente o vínculo administrativo explícito; coincidencia de email no es suficiente.
- **FR-006**: La autorización MUST reconocer los roles RUTTO Administrador y Operador; ambos ingresan a Principal.
- **FR-007**: La compañía activa/predeterminada MUST determinarse en servidor entre las compañías activas habilitadas para RUTTO. El rol Administrador opera a nivel de aplicación; un Operador solo puede autenticarse si tiene asociación activa con un operador de esa compañía.
- **FR-008**: Ambos métodos MUST crear el mismo tipo de sesión interna RUTTO, con renovación y cierre de sesión coherentes.
- **FR-009**: Tras autenticación válida, RUTTO MUST navegar a Principal, una vista inicialmente vacía y protegida por sesión y autorización.
- **FR-010**: La UI MUST bloquear envíos duplicados, validar campos obligatorios, mostrar errores recuperables y limpiar la contraseña tras resultado.
- **FR-011**: La autenticación no MUST almacenar ni exponer credenciales, Google ID token, nonce, invitación, refresh token o secretos en logs, URL o evidencia.
- **FR-012**: Los endpoints existentes, origen permitido, código de aplicación RUTTO, mapeo de identidad, invitación y compañía predeterminada MUST quedar documentados en contrato antes de implementar. La persistencia de Google MUST reutilizar las tablas y procedimientos de control existentes y MUST NOT crear tablas o columnas.
- **FR-013**: Recuperación de contraseña y restablecimiento no forman parte de este SPEC; podrán definirse en un SPEC posterior.
- **FR-014**: La implementación MUST reutilizar las rutas HTTP de autenticación existentes y MUST NOT añadir rutas HTTP en este SPEC. Una necesidad futura de rutas nuevas requiere cambio de alcance y aprobación del PO.
- **FR-015**: La aplicación de seguridad RUTTO MUST reconocer los roles `Administrador` y `Operador`; Administrador tiene alcance a nivel de aplicación.
- **FR-016**: El bootstrap inicial de RUTTO en DEV MUST quedar registrado como una operación administrativa completada en su handoff. La implementación y QA posteriores MUST usar cuentas sintéticas; no incluir cuentas personales reales en fixtures o matrices recurrentes.
- **FR-017**: La opción “Mantener sesión iniciada” MUST controlar la persistencia del refresh token: seleccionada, persistirlo para restaurar sesión tras recarga; deseleccionada, mantenerlo solo en memoria. El access token permanece en memoria en ambos casos; ambos tokens se limpian al logout o al rechazo definitivo de refresh.

### Key Entities

- **Cuenta de seguridad**: usuario interno autenticable existente en `security.Users`.
- **Operador RUTTO**: entidad de SPEC 01 con vínculo opcional a usuario y alcance por `CompanyId`.
- **Identidad Google**: sujeto Google validado y vinculado explícitamente al usuario interno; no se resuelve solo por correo.
- **Sesión RUTTO**: tokens internos asociados a cuenta, roles RUTTO y compañía activa.
- **Principal**: pantalla inicial protegida, vacía en este alcance.

## Success Criteria

- **SC-001**: En DEV, credenciales válidas obtienen sesión RUTTO y llegan a Principal; credenciales inválidas no crean sesión. El flujo se verifica con la configuración y cuentas sintéticas autorizadas para DEV.
- **SC-002**: Google vinculado o vinculado correctamente por invitación/admin obtiene la misma sesión RUTTO y el mismo destino.
- **SC-003**: Administrador y Operador autorizados llegan a Principal; Principal directo sin sesión se rechaza.
- **SC-004**: Cuenta con varias compañías usa la predeterminada definida por el servidor sin selector de compañía.
- **SC-005**: Casos de password inválido, cuenta inactiva/bloqueada/no verificada, vínculo Google inválido y sesión vencida dejan sesión limpia y respuesta sin secretos.
- **SC-006**: En viewports de 390×844 y 1440×900 CSS px, Login y Principal no presentan desbordamiento horizontal; el logo y los bloques de contenido permanecen alineados dentro de sus paneles, y Login conserva el diseño aprobado en SPEC 02.
- **SC-007**: El registro del bootstrap DEV documenta que existe una membresía RUTTO activa y el rol `Administrador` fue asignado durante la operación administrativa autorizada; el rol `Operador` existe y no fue asignado en ese bootstrap. Esta verificación es histórica y no requiere usar la cuenta real en QA.

## Out of Scope

Contenido funcional de Principal, dashboards/módulos, alta masiva de operadores, auto-vinculación Google por email, recuperación/restablecimiento de contraseña, administración de roles UI y autorización por pantalla distinta a la entrada a Principal.

## Assumptions

- Principal será una ruta protegida con cuerpo visual vacío; tendrá el mínimo necesario de estructura para permanecer en la app.
- Los roles vigentes se llaman exactamente Administrador y Operador.
- `security.Users` y las siete tablas RUTTO del SPEC 01 son el modelo de identidad y operador a integrar.
- El PO autorizó y completó el bootstrap inicial de una cuenta en DEV mediante la base de datos; esto no autoriza cambios en producción. El detalle histórico se conserva en el handoff, sin incluir identificadores personales en requisitos o QA.
- La sesión de RuttoWeb sigue HINEBA en access token en memoria, refresh rotatorio y sincronización/limpieza; la opción “Mantener sesión iniciada” del login controla si el refresh se guarda en `localStorage` o solo en memoria.
- `Auth:RUTTO:DefaultCompanyId` se configura por entorno y debe apuntar a una compañía activa habilitada para RUTTO; no se hardcodea ni se acepta desde el navegador.
- Los mensajes de error no expondrán si la cuenta existe.
