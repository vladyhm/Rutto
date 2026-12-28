# RUTTO DEV · Runbook v1.0

Referencia operativa de SPEC09 T014/T025, 2026-12-26. El dueño del despliegue es el Mac de Vladimir. Este procedimiento no autoriza producción, FARO ni cambios de datos de negocio.

## Baseline y entradas

| Elemento | Referencia verificada |
|---|---|
| SPEC06 | `mantarraya-dev-2-spec06-rollback`, DLL SHA256 `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65` |
| Fuente original | `/Users/snivper/.codex/worktrees/spec06-operacion-en-curso/API_dev/Mantarraya.Auth.Api`. Trabajar en copia privada aislada, nunca sobre el original. |
| Delta inicial | [T025-T014-runtime-delta.zip](T025-T014-runtime-delta.zip), SHA256 `ce4d93bc947f264f45485115d62348eaf5800803195bd12962afe7659d75224f`. Tres archivos runtime, manifiesto y parche de Program. |
| Corrección de claims | [T014-claim-scope-fix.zip](T014-claim-scope-fix.zip), SHA256 `f85aa1c0487f366348ce706069d8bc1c47c45a6ca8875b199d119f65adaf8d80`. Verificar manifiesto del primer delta y adaptar Program sin perder registros SPEC06. |
| Rev.1 | `mantarraya-dev-2-spec09-rev1-rollback`, DLL `18c3863f83cb5f9654f33deaf31209e75deb93796f3baf6c693c1170a752ba94` |
| Rev.2 activa | `mantarraya-dev-2`, DLL `bd22c1eb95c3ab9895be2e4e014424c42e664eabb4dd047c222b7682f600504c`. SQL de acceso revisado a v3 sin cambiar la DLL. |

La fuente recompilada no reprodujo el hash binario SPEC06. El contenedor original preservado es la referencia de rollback exacto. No copiar appsettings, claves ni licencia al repo o al contenedor.

## Compilar y comprobar

1. Validar hashes de los paquetes y aplicar solo el delta sobre la copia. Resolver Hineba con el snapshot local compatible si `/Volumes/Proyectos/Hineba` no está montado. Comparar las referencias antes de compilar.
2. Publicar net8 Release con el archivo privado aprobado por el PO. La licencia Community confirmada vence el 2028-03-25. No imprimir ni copiar su contenido. El mecanismo oficial recibe únicamente la ruta.
   
   `dotnet publish Mantarraya.Auth.Api.csproj -c Release -p:SixLaborsLicenseFile=/Users/snivper/.config/marvirtual/licensing/sixlabors.lic -o <salida-privada>`

3. Exigir salida 0 y validación de Six Labors sin advertencia de licencia. Registrar hash de DLL, advertencias y pruebas focales. No desactivar validaciones. Comprobar carga .NET 8 ARM64 y rutas antes de activar.

## Activación exclusiva en Mac

1. Usar el contexto Docker autorizado mediante ejecución puntual de `docker`. No cambiar permisos del socket, compartirlo ni conceder acceso general. Verificar nombre, ID, estado, hash efectivo de `/app/Mantarraya.Auth.Api.dll`, puerto `127.0.0.1:15010→8080` y redes `marvirtual-dev`, `rutto-api-dev-net`. FARO/15008 queda intacto.
2. Preparar candidata paralela con la configuración efectiva y las claves de protección preservadas por el mecanismo autorizado. Comparar configuración y redes en memoria sin imprimir valores. No volcar `docker inspect` completo. No copiar secretos al repo. El corte usado está en la copia privada `~/.codex/rutto-spec09-rev2/cutover.py`.
3. Conservar el contenedor anterior detenido y renombrado. Activar solo la candidata validada en 15010. Verificar Swagger 200, rutas anteriores y T014, y 401 sin bearer. Si falla, revertir inmediatamente. No ejecutar migración 004.
4. El proxy Angular local de `RuttoWeb/proxy.conf.json` apunta a `http://127.0.0.1:15010` para `/api/**`. Para Samsung, utilizar el proxy HTTPS o túnel SSH aprobado del entorno y verificar destino 15010, certificado y ruta Swagger desde el cliente. No desactivar validación TLS ni modificar known_hosts para eludir un error. Registrar la URL aprobada sin credenciales. La ruta HTTPS/túnel concreta depende del canal de Windows y no se verificó en esta ejecución.

## Acceso móvil y SQL

`RUTTO` y `RUTTOAPP` son aplicaciones distintas. El token móvil identifica RUTTOAPP y rol Operador. El procedimiento anterior exigía además membresía/rol web RUTTO. La consulta agregada no encontró un operador con ambos vínculos. La regla móvil revisada valida la aplicación y rol móviles activos, usuario activo y un único vínculo de operador a compañía activa asociada a RUTTO. No concede acceso web ni acepta CompanyId del cliente. La regla web de SPEC06 sigue separada (FR-011). El contrato recibido de T014 respalda el scope móvil; confirmar con Windows la trazabilidad a la SPEC09 completa.

- [v3](T014-mobile-access-v3.sql) modifica exclusivamente los dos procedimientos móviles. Los únicos consumidores estáticos encontrados de Mobile_RequireOperator son Jornada_Actual y Jornada_Apply. Aplicar en transacción, con bloqueo de aplicación y comprobación de catálogo `MarVirtualDb_Dev` y hashes previos. No modificar filas ni migración 004.
- Hashes previos UTF-8 de definiciones SQL, respectivamente RequireOperator y ResolveCompanyForOperator, `7b7de945fd154d4915a37b8489ac600a8d2c0bfc2f09d23fb319bd83f6ee3baa` y `b914888baa6952552c1ba614959967e63a961b922b8e3cfae88c9895b58150bd`.
- Hashes v3 aplicados en DEV, en el mismo orden, `3b0acf309098d94bf4d73cea09353eaf82a6d99f410dc41087925859edb5d201` y `96062dd64a5f6798d547746a59edc05b20900609b6fbc802768066b111133e6f`.
- Para revertir, comprobar esos hashes y ausencia de otra versión dependiente. Ejecutar [rollback v3](T014-mobile-access-rollback-v3.sql) en una transacción con el mismo bloqueo, verificar definiciones restauradas y confirmar. El prefijo ALTER puede cambiar el hash textual respecto de CREATE. Si difieren las definiciones más allá del prefijo, abortar y revisar. No ejecutar DROP de procedimientos compartidos.

## Smoke y rollback de API

El smoke local verificó Swagger 200, rutas GET/POST de viajes, jornadas/eventos y T014, y 401 anónimo en rutas protegidas. No acredita autorización positiva. Windows Tester debe verificar un operador sintético móvil sin permiso web, compañía única y GET 200, y rechazo por app/rol incorrecto, vínculo ausente o ambiguo. Transiciones solo con fixtures propios autorizados y limpieza selectiva. iPhone queda con PO.

Para volver a rev.1, verificar primero hash e identidad del respaldo y que el nombre de destino esté libre. Detener `mantarraya-dev-2`, renombrarlo a un nombre libre de candidata retenida, renombrar `mantarraya-dev-2-spec09-rev1-rollback` a `mantarraya-dev-2` y arrancarlo. Para SPEC06, repetir con `mantarraya-dev-2-spec06-rollback`. Restaurar SQL compatible antes de habilitar tráfico. Comprobar hash, puerto, redes, Swagger y 401. Conservar las candidatas detenidas, sin eliminar contenedores. Si falla la recuperación, restaurar los nombres y el contenedor previamente activo. Nunca actuar sobre FARO/15008.

## Ejecución SQL y acceso remoto

Los scripts [apply protegido](T014-mobile-access-apply-guarded-v3.sql) y [rollback protegido](T014-mobile-access-rollback-guarded-v3.sql) verifican catálogo, hashes SQL UTF-16, bloqueo y transacción. Ejecutar solo mediante cliente autorizado en DEV. Ante 52100–52102 detener el cambio y revisar el estado real. El apply exige la definición previa exacta. El rollback se probó dentro de una transacción exterior revertida y se verificó que los hashes v3 quedaron intactos.

Si el cliente Windows usa túnel SSH, establecerlo desde el host autorizado con `ssh -N -L 127.0.0.1:15010:127.0.0.1:15010 <host-SSH-aprobado>`, solo si el puerto local está libre y el destino es el Mac propietario. Verificar la huella del host por el canal aprobado. Este túnel no convierte HTTP en HTTPS. Para un Samsung físico usar el proxy HTTPS aprobado y accesible desde el dispositivo, con certificado confiable y destino al túnel. Verificar Swagger y el GET protegido desde ese origen. No publicar 15010 a Internet ni asumir que localhost del teléfono es el Mac. Si no existe proxy autorizado, registrar el bloqueo del canal y solicitar al dueño su URL y certificado.
