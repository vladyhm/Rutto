# Clarify · SPEC 03

## Resuelto por el PO

1. **Vinculación Google inicial:** invitación o vínculo administrativo explícito; no auto-vincular por email verificado.
2. **Varias compañías:** el servidor determina la compañía predeterminada.
3. **Roles y destino:** existen Administrador y Operador; ambos llegan a la misma pantalla Principal.

## Decisiones confirmadas en conversación

4. **Endpoints:** reutilizar los endpoints de Auth que ya existen; no crear rutas HTTP nuevas. Se requiere adaptar la implementación existente para RUTTO.
5. **Recuperación de contraseña:** no se añade a este alcance; podrá definirse en un SPEC posterior.
6. **Persistencia de Google:** reutilizar las tablas, índices y procedimientos de control Auth existentes; no crear tablas, columnas ni endpoints adicionales. Developer debe verificar sus garantías en DEV mediante inspección de solo lectura antes de implementar.

La API inspeccionada está en `API_dev/Mantarraya.Auth.Api`. Ya existen rutas para credenciales, challenge/login Google, refresh y logout. El handler Google está restringido actualmente a `ELFARO`, por lo que reutilizar las rutas no significa que RUTTO ya tenga acceso funcional. Deben adaptarse handlers, resolución de aplicación/roles/compañía y persistencia relacionada.

## Clarificación adicional

6. **Ámbito de Administrador:** para el acceso inicial, el Administrador se asignará a nivel de aplicación en `security`; el servidor fijará la compañía predeterminada. Esto no crea una asociación de Administrador a cada operador ni compañía.
7. **Bootstrap inicial:** la cuenta autorizada por el PO fue asociada a RUTTO y recibió el rol `Administrador` en DEV. `Operador` quedó disponible y no se asignó durante ese bootstrap. El resultado saneado consta en el handoff; las pruebas posteriores usarán cuentas sintéticas.
8. **API destino:** el PO confirmó `/Volumes/Proyectos/API_dev` como API a reutilizar.

El bootstrap DB fue un alta inicial acotada, separada de la implementación funcional del SPEC. No modificar contraseña, empresa, otras aplicaciones ni otras cuentas. No repetirlo como parte de QA.
