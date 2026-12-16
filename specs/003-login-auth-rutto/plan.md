# Plan · SPEC 03

**Branch** `003-login-auth-rutto` · **Date** 2026-12-10 · **Level** L3 · **Status** CLOSED (QA parcial; excepción Google aceptada por PO)
**Spec** [spec.md](spec.md) · **Research** [research.md](research.md) · **PO target API** `/Volumes/Proyectos/API_dev`

## Resumen

Activar autenticación RUTTO con contraseña y Google sobre las rutas Auth existentes de Mantarraya.Auth.Api, reutilizar las validaciones de cuenta y sesión acordadas a partir de HINEBA, y dirigir ambos roles a la ruta protegida Principal vacía. No se agregan rutas HTTP. El login Google requiere cambios porque hoy solo admite ELFARO.

## Contexto técnico

- **Frontend:** Angular 22, TypeScript, aplicación `RuttoWeb/`; conservar la plantilla existente y habilitar los controles actuales.
- **API:** ASP.NET Core / .NET 8, `API_dev/Mantarraya.Auth.Api`; cambios en `Controllers/AuthController.cs`, modelos y repositorio de Auth existentes.
- **Base:** SQL Server `security` y `RUTTO`; acceso DEV local por Docker y SECRET. No se hereda acceso de otros proyectos.
- **Sesión:** seguir HINEBA para access token en memoria, refresh rotatorio y limpieza. La casilla visible “Mantener sesión iniciada” controla persistencia: marcada, refresh token en `localStorage`; desmarcada, refresh token solo en memoria y sesión perdida al recargar/cerrar pestaña. JWT incluye aplicación, rol y compañía resuelta en servidor. Aplicar expiración configurada, no registrar tokens y limitar contenido de terceros para reducir impacto XSS.
- **Google:** reutilizar Google Identity Services, rutas challenge/login y tablas/procedimientos de control existentes; validar token en servidor y preservar consumo atómico/único. Los procedimientos existentes pueden adaptarse en DEV para admitir RUTTO conservando ELFARO; no crear tablas, columnas ni endpoints.
- **Verificación:** criterios por historia, preflight de API/DB DEV, smoke Developer y QA independiente L3; todas las pruebas funcionales usan cuentas sintéticas. El bootstrap DEV previamente autorizado se considera una operación administrativa histórica documentada en el handoff.
- **Restricciones:** no crear rutas HTTP, no auto-vincular por correo, no modificar otras aplicaciones/cuentas, no mostrar credenciales en logs; API objetivo `API_dev`.
- **Alcance:** dos métodos de login, selección server-side de compañía, guards y Principal vacía. Recuperación de contraseña y módulos posteriores fuera de alcance.

## Revisión de Constitución

- L3 por autenticación, autorización multi-compañía, persistencia de identidades y roles.
- Implementación y validación de este SPEC limitadas a DEV. No incluye despliegue, pruebas ni cambios en producción; el bootstrap autorizado también fue solo para DEV.
- Cada cambio de base tiene preflight de destino, transacción/idempotencia y verificación post-commit. QA independiente antes de cierre.
- API y web no se implementan hasta que los contratos y las tareas sean coherentes y Coordinator promueva el SPEC.

## Diseño

1. Registrar la aplicación RUTTO en el catálogo de `security` si aún no existe; habilitar membership y roles por aplicación. Crear `Administrador` y `Operador` idempotentemente. El bootstrap inicial ya completado se conserva como antecedente saneado en su handoff; no forma parte de los fixtures de implementación o QA.
2. Adaptar el login de credenciales existente para aceptar usuario o correo, resolver la cuenta dentro de `applicationCode=RUTTO`, comprobar membership, estados de cuenta y rol RUTTO, y emitir una sesión. El procedimiento actual filtra solo por `UserName`; ampliar la resolución sin crear rutas. Respuestas externas de fallo no deben enumerar cuentas.
3. Resolver en servidor la compañía activa mediante `Auth:RUTTO:DefaultCompanyId` por entorno. Validar que esté habilitada para la aplicación antes de emitir sesión. `Administrador` es global a la aplicación; `Operador` debe tener un vínculo válido en `RUTTO.Operador` para esa compañía. Rechazar configuración ausente/inactiva o asociación no válida; no aceptar CompanyId del cliente.
4. Generalizar la lógica de las rutas Google existentes de su restricción ELFARO para RUTTO, usando configuración de client ID/origen permitidos por entorno y reutilizando las tablas/procedimientos Auth existentes para nonce e identidad. La primera vinculación requiere invitación o asociación administrativa explícita. Se permite adaptar procedimientos existentes en DEV con regresión ELFARO; no crear endpoints, tablas o columnas. Preservar unicidad global por proveedor/sujeto, expiración y consumo de un uso atómico.
5. Mantener refresh/logout existentes y misma política de sesión para password y Google. La selección “Mantener sesión iniciada” controla `localStorage`; access token permanece solo en memoria, refresh rota y se elimina al cerrar sesión o detectar expiración/revocación.
6. En Angular, conectar el formulario y el botón Google existentes al servicio de Auth, proteger Principal con guard de sesión y limpiar estado ante errores/logout/refresh expirado. No añadir módulos o controles ajenos al alcance.

## Estructura afectada

```text
RuttoWeb/src/app/
├── app.routes.ts                                  # ruta login y Principal
└── features/auth/cover/login/                     # integración de ambos formularios
API_dev/Mantarraya.Auth.Api/
├── Controllers/AuthController.cs                  # handlers existentes
├── Data/AuthRepository.cs                         # resolución/membership/sesión
└── Models/Auth/                                   # contratos actuales a extender
db/bootstrap/003_rutto_auth_dev.sql                # bootstrap DEV; no contiene secretos
specs/003-login-auth-rutto/                        # contratos y guía de ejecución
```

La carpeta de API está fuera de la raíz de escritura del SPEC en esta sesión; su modificación deberá realizarla el Developer desde el checkout autorizado de API_DEV. El handoff distingue el bootstrap DEV autorizado del resto de la implementación.

## Orden de implementación

1. Confirmar bootstrap DB DEV y registrar reporte saneado.
2. Confirmar contrato de sesión, compañía predeterminada y políticas de credenciales/Google.
3. Inspeccionar en solo lectura las tablas, índices y procedimientos existentes de control Google en DEV; registrar garantías y confirmar cómo se mapea RUTTO sin añadir estructura.
4. Adaptar API y validar ambos métodos contra API_DEV y SQL DEV, serializando los cambios en `AuthController.cs` y `AuthRepository.cs`.
5. Conectar UI Angular, guard y Principal vacía, serializando cambios que compartan componentes de login y sesión.
6. Ejecutar casos obligatorios por historia; Tester valida de forma independiente.

## Riesgos de seguridad

Cuando se selecciona “Mantener sesión iniciada”, el refresh token en `localStorage` sigue siendo accesible a JavaScript; aplicar rotación, expiración, limpieza, CSP y controles XSS. El valor `Auth:RUTTO:DefaultCompanyId` será una configuración protegida por ambiente, validada contra `security.CompanyApplications`; no se fija una compañía por código. El bootstrap inicial no habilita login funcional mientras API/UI sigan sin adaptarse.
