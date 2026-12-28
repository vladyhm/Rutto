# SPEC09 T025 — preflight local de T014

## Resultado

Publicación Debug para net8.0 completada en copia aislada local. No se desplegó ni se modificó FARO, RUTTO, DB o contenedores. La candidata es de compilación, pendiente de revisión y preparación de despliegue.

## Baseline y delta

- DLL original local: SHA256 `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`, coincide con el valor comunicado para DEV. La copia de fuentes se compiló antes de aplicar el delta y produjo `4073c3d22181479f7f3c2d1e86b6ff2a01969009063edcfbd12009a551f83da1`. No se reprodujo el hash binario original.
- El ZIP y los tres archivos de runtime y el parche coincidieron con los hashes del manifiesto. Se adaptaron las tres inserciones de Program.cs conservando la rama existente de operación.
- DLL candidata SHA256 `7e07a9b4c93cc29f886924ba5d61ae3c3a5b9bb6101bf58abf441179efd0b634`.
- Copia y logs privados en `~/.codex/rutto-spec09-preflight-xszdwf74`. No se copiaron appsettings, secretos ni binarios previos al proyecto aislado.

## Compilación y licencia

SDK instalado 9.0.321, destino net8.0. No hay SDK/runtime 8 instalado en la máquina. Hineba se resolvió desde el snapshot local compatible con la compilación. El enlace `/Volumes/Proyectos/Hineba` no está montado.

ImageSharp 3.2.1 emitió la advertencia de que no se encontró licencia Six Labors. Debug permite continuar según el mensaje del paquete. Release requiere una licencia válida configurada mediante el mecanismo oficial (`SixLaborsLicenseKey`, `SixLaborsLicenseFile` o archivo admitido por el paquete). No se alteró ni omitió la validación. La compilación no acredita licencia ni ejecución del runtime net8.

## Comprobación focal

Arnés local aislado en net9 que incluye los contratos del delta. Pasaron cinco casos de claims y JSON. No se realizaron peticiones HTTP, escrituras ni pruebas contra DB. Falta revisión de la candidata y prueba en runtime autorizado antes de cualquier despliegue. Para revertir este preflight basta descartar la copia aislada; el origen permanece intacto. El rollback de un futuro despliegue requiere conservar y verificar la imagen anterior antes de publicarlo.

## Validación Linux ARM64

Se ejecutó un verificador aislado con el runtime 8.0.34 de la imagen local `sha256:0c5ca259587bb0a6f7869c45dd3a0c7e718c394e8a8ed30fdf4a17414e9f5aa6`. Contenedor efímero sin red, con sistema de archivos de solo lectura y sin puertos. Se cargaron metadatos de la DLL candidata y se encontraron los controladores de operación, jornadas/eventos y mobile, con rutas base `api/rutto/operacion/viajes`, `api/rutto/operacion/jornadas` y `api/rutto/mobile`. Pasaron tres comprobaciones de scope sintético. Esta prueba acredita carga y metadatos en .NET 8. No acredita arranque HTTP ni acceso a DB.

## Licencia y condición de activación

La documentación de ImageSharp 3 indica que desde 3.2 la referencia directa requiere una clave válida en la compilación. La licencia Split 1.0 distingue las condiciones de uso Apache y comercial según tipo de organización, ingresos y dependencia. No se encontró `sixlabors.lic` en las ubicaciones revisadas ni variables de licencia configuradas. El mensaje Debug permite continuar técnicamente, pero no acredita el derecho de uso. No se inició la aplicación completa ni se activó una candidata. PO debe confirmar la licencia aplicable y, cuando corresponda, proporcionar la clave válida por el canal secreto autorizado. No compartir su valor en el chat.

Fuentes https://docs-v3.sixlabors.com/articles/imagesharp/index.html y https://sixlabors.com/posts/license-changes/.

## Procedimiento reversible propuesto para DEV

1. Verificar licencia aplicable y configurar su mecanismo oficial sin registrar valores. Recompilar y validar con licencia. Revisar la candidata y conservar hash y manifiesto.
2. Verificar identidad de `mantarraya-dev-2`, DLL efectiva SHA256 `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`, puerto `127.0.0.1:15010→8080` y redes `marvirtual-dev`, `rutto-api-dev-net`. No modificar el contenedor original. Recuperar configuración efectiva, TLS y secretos mediante el canal autorizado, sin imprimirlos ni exportarlos.
3. Preparar contenedor paralelo con nombre y puerto temporal libres, redes y configuración autorizadas equivalentes. Validar TLS y rutas SPEC06/T014 con solicitudes autenticadas y datos sintéticos autorizados. Mantener aisladas las escrituras y no llamar producción. Coordinar evidencia HTTP con TRIBU Windows antes de activar.
4. Solo tras revisión y autorización de activación, detener el original conservándolo y promover la candidata al puerto 15010 con las redes y configuración verificadas. Si falla el smoke, retirar la candidata y arrancar el original con su identidad y configuración conservadas. Verificar hash, TLS y rutas al volver. FARO/15008 queda intacto.

No se ejecutó la activación ni se modificó el contenedor activo. El procedimiento requiere concretar el mecanismo autorizado de secretos/TLS y verificar HTTP en la candidata antes del cambio de puerto.

### Rutas comprobadas por metadatos

- SPEC06 conserva GET/POST de viajes, GET de jornadas y GET de eventos por jornada.
- T014 expone GET `api/rutto/mobile/jornada/actual` y POST `api/rutto/mobile/jornadas/{jornadaId:long}/actions`.
- La comprobación se ejecutó con .NET 8.0.34 en Linux ARM64. No se realizaron solicitudes HTTP a la aplicación. La validación HTTP y la prueba Samsung quedan pendientes de la licencia y la activación DEV autorizada.

## Actualización — Release y activación DEV

PO confirmó licencia Community vigente. `dotnet publish -c Release` con `SixLaborsLicenseFile` apuntando al archivo privado aprobado terminó con código 0. La tarea `SixLabors_ValidateLicense` se ejecuta antes de compilar y falla en Release si la validación falla. No hubo advertencias de licencia. No se copió la licencia al repositorio ni al contenedor. Persisten advertencias de nulabilidad CS8601/02/03 y CS8620.

DLL Release SHA256 `18c3863f83cb5f9654f33deaf31209e75deb93796f3baf6c693c1170a752ba94`. En un contenedor aislado, sin red, el smoke HTTP obtuvo Swagger 200, rutas SPEC06/T014 presentes y 401 sin autenticación en Viajes, Jornadas y GET Mobile. Se retiró el contenedor de verificación.

Activación realizada en `mantarraya-dev-2`, `127.0.0.1:15010`. El contenedor original se conserva detenido como `mantarraya-dev-2-spec06-rollback` (ID `a26cc253580b`), con su DLL SHA256 `6ca6450bbf36060ba0a8e032db32cd5c92998573eb600500267247677a9f5e65`. Se conservaron configuración efectiva, variables, claves de protección, redes `marvirtual-dev` y `rutto-api-dev-net` y mapeo de puerto. La candidata activa tiene el hash Release indicado. Se comprobó igualdad de variables y redes sin imprimir valores. Swagger por 15010 respondió 200 y GET Mobile sin autenticación 401. No se ejecutó migración 004 ni se realizaron escrituras de negocio. FARO y producción permanecieron intactos.

El procedimiento reversible está en la copia privada `~/.codex/rutto-spec09-preflight-xszdwf74/cutover.py`. Para rollback, detener la candidata activa, renombrarla a un nombre libre, renombrar `mantarraya-dev-2-spec06-rollback` a `mantarraya-dev-2`, arrancar el original y verificar hash, redes, puerto y smoke SPEC06. Conservar la candidata detenida para diagnóstico. No eliminar el original.

## Entrega para TRIBU Windows

La candidata DEV está activa en `http://127.0.0.1:15010` en el Mac. Swagger 200 y GET Mobile 401 sin sesión verificados. Para QA Samsung autenticado, usar el acceso DEV autorizado y datos sintéticos según SPEC09. Verificar GET de jornada actual y transiciones T014 con los fixtures autorizados. Registrar evidencias sin tokens ni secretos. iPhone queda para PO. La integración sigue pendiente de QA Samsung; el 401 no acredita flujo autenticado.

## T014 revisión 2 — activación DEV

El catálogo DEV mostró dos aplicaciones activas distintas, RUTTO y RUTTOAPP. El SP existente `Mobile_RequireOperator` exige el ID de RUTTO. El delta recibido validaba el ID como RUTTO, mientras el token comunicado por Windows identifica RUTTOAPP. La revisión local valida el ID/rol activo de RUTTOAPP y exige también membresía y rol Operador activos en RUTTO. Resuelve la compañía por vínculo activo único de Operador y RUTTO y pasa el ID canónico a los procedimientos existentes. No acepta compañía del cliente ni amplía roles o pantallas.

Se creó únicamente `RUTTO.Mobile_ResolveCompanyForOperator` en `MarVirtualDb_Dev`, dentro de una transacción con bloqueo y comprobación de ausencia previa. Windows no lo había instalado al verificar. Pruebas negativas 52001 y 52002 pasaron. Definición SQL aplicada SHA256 UTF8 `b914888baa6952552c1ba614959967e63a961b922b8e3cfae88c9895b58150bd`. SQL versionado local `T014-mobile-resolve-v2.sql`. No se modificaron filas ni migración 004. En la consulta agregada no se encontraron coincidencias de operador con todos los vínculos requeridos; se necesita verificar el usuario sintético autorizado con Samsung antes de declarar PASS.

Release validado con licencia. DLL activa SHA256 `bd22c1eb95c3ab9895be2e4e014424c42e664eabb4dd047c222b7682f600504c`. Swagger 200 y rutas SPEC06/T014 presentes; GET sin autenticación 401. El primer intento de corte falló antes de detener el original por una ruta local del probe ausente. Se corrigió y completó el corte. Variables y redes conservadas. Rollback inmediato `mantarraya-dev-2-spec09-rev1-rollback`, original SPEC06 `mantarraya-dev-2-spec06-rollback`, ambos detenidos. La reversión de la API sigue el procedimiento anterior. Para retirar el nuevo SP, comprobar primero su definición contra el hash registrado y que ninguna candidata lo use; se creó sin definición previa.

### TRIBU Windows

API DEV actualizada en `http://127.0.0.1:15010`. Verificar en Samsung el login RUTTOAPP y GET de jornada actual con el operador sintético autorizado, seguido de transiciones permitidas según fixtures y cleanup aprobados. Confirmar rechazo de aplicación/rol incorrectos y de vínculo ausente o ambiguo. Registrar resultados sin tokens. Falta QA autenticado; iPhone queda para PO.

## Runbook y corrección de acceso móvil v3

Consultar [Runbook DEV RUTTO v1.0](RUNBOOK-DEV-RUTTO-v1.0.md) y [handoff de proyecto](HANDOFF.md).

La revisión de dependencias encontró que Mobile_RequireOperator exigía la aplicación web RUTTO, mientras el token móvil identifica RUTTOAPP. La comprobación agregada no encontró un operador con ambas membresías. Se aplicó [v3](T014-mobile-access-v3.sql) exclusivamente a los dos procedimientos móviles en MarVirtualDb_Dev. Ahora se valida rol móvil y vínculo único activo a compañía sin otorgar acceso web. [Rollback](T014-mobile-access-rollback-v3.sql) conserva las definiciones previas. Negativos SQL 52001/52002 PASS. La DLL rev.2 no cambió. Swagger 200 y GET protegido 401 sin sesión. QA positiva/negativa autenticada independiente pendiente en Windows. No se alteraron filas ni migración 004, FARO o producción.
