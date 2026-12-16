# Quickstart de validación — SPEC 04

Validación L3 únicamente en DEV. Ejecutar solo después de implementación y con accesos autorizados. No imprimir valores de SECRET, tokens ni datos reales.

## Preparación

1. Confirmar que `mantarraya-dev-2` corresponde a `http://127.0.0.1:15010` y que Swagger responde. Si no está disponible, registrar `BLOCKED` para integración y no dirigir peticiones a `15008`.
2. Ejecutar en modo de solo lectura el preflight `db/preflight/001_rutto_security.sql` con la configuración autorizada de SECRET. Confirmar la base efectiva sin mostrar credenciales; verificar tablas, columnas, tipos, PK/FK, índices y códigos duplicados que afecten la migración 002.
3. Preparar en DEV datos sintéticos para una compañía RUTTO y otra compañía separada, con un usuario ADMINISTRADOR y un OPERADOR por separado. No utilizar cuentas reales. Registrar claves sintéticas y procedimiento de limpieza en el handoff sin tokens ni secretos.
4. Aplicar la migración únicamente después de verificar destino, estructura, duplicados y rollback. Confirmar que las ubicaciones preexistentes reciben `Activa=true`; el down script debe abortar sin cambiar nada si alguna ubicación fue dada de baja, para no perder su estado.

## Build y contrato

```bash
npm run build --prefix RuttoWeb
dotnet build /Volumes/Proyectos/API_dev/Mantarraya.Auth.Api/Mantarraya.Auth.Api.csproj --configuration Release
```

Se espera build correcto y casos de contrato/seguridad para cuatro recursos. Publicar el API únicamente en `mantarraya-dev-2` después de confirmar que no hay trabajo concurrente en API_dev; no cambiar `mantarraya-dev` ni su puerto 15008. Registrar imagen y rollback saneados.

## Casos L3

| Caso | Identidad/datos | Pasos | Esperado | Evidencia saneada |
|---|---|---|---|---|
| QA-01 Panel estático | ADMINISTRADOR sintético | Abrir `/principal`; inspeccionar red e interactuar con accesos ilustrativos | Panel renderizado con datos falsos; no hay requests a API de negocio ni escrituras | Captura 1440×900 y lista saneada de requests |
| QA-02 Mobile layout | ADMINISTRADOR sintético | Abrir panel y catálogos a 390×844 | No hay scroll/desbordamiento horizontal; modal se puede recorrer y guardar/cancelar | Capturas 390×844 |
| QA-03 Admin y catálogos | ADMINISTRADOR sintético de compañía A | Listar, buscar, crear, editar, dar de baja y reactivar un registro de cada entidad | Operaciones persisten en A, estados visibles, baja es lógica | IDs sintéticos y respuestas sin bearer/company IDs reales |
| QA-04 Operador bloqueado | OPERADOR sintético válido | Completar login y luego solicitar ruta protegida y API | Login no establece sesión web; ruta y endpoints responden acceso denegado; sin refresh token retenido | Resultado y código HTTP saneados |
| QA-05 Aislamiento de compañía | ADMINISTRADOR sintético A y registro sintético B | Intentar listar/editar/desactivar por ID registro B con token A | No se revela ni modifica el registro de B | Resultado API y verificación de estado sin datos reales |
| QA-06 Validación | ADMINISTRADOR sintético | Probar código duplicado por compañía, texto excedido, coordenadas fuera de rango, distancia/duración no positivas, origen/destino ajeno/inactivo y baja de ubicación usada por ruta activa | Respuesta de validación/conflicto; sin cambios parciales | Código de error, ID sintético y antes/después |
| QA-07 Swagger y mapas | Sin credencial de Google Maps | Seleccionar `RAG-RUTTO`; abrir modal Ubicación y revisar red | Aparecen cuatro grupos de endpoints en `RAG-RUTTO`; mapa es informativo, no carga SDK ni realiza llamadas Google | Swagger screenshot y requests externos saneados |
| QA-08 Fallo de servicio | ADMINISTRADOR sintético; API o DB controladamente no disponible en entorno local aislado | Consultar/guardar con dependencia caída, sin interrumpir servicios compartidos | Error recuperable y seguro, ningún dato parcial; el API de Faro no se altera | Código de respuesta/log saneado; prueba solo en entorno aislado |
| QA-09 Frontera API/SP | Revisión de código, sin secretos | Seguir llamadas Angular→API→DB y revisar repositorio/procedimientos | Angular no conecta a DB; repositorio usa solo `CommandType.StoredProcedure`; reglas de dominio/tenant y atomicidad residen en SP; no hay SQL CRUD inline | Lista de llamadas y archivos revisados, sin valores de conexión |

## Reinicio y verificación de persistencia

Tras reiniciar únicamente el proceso aislado de pruebas, volver a cargar cada lista y verificar que altas, cambios, estados inactivos/reactivados y las relaciones Ruta → Ubicación siguen consistentes. No reiniciar `mantarraya-dev` ni el servicio SQL compartido como parte de QA.

## Evidencia y cierre

Developer registra preflight, versión candidata, build, migration/rollback y smoke en `handoffs/04/DEV_REPORT.md`. Tester recibe la candidata, confirma accesos y datos, ejecuta sus propios casos y deja `TEST_REPORT.md` y `QA_COVERAGE.md`. Mantener `PASS`, `FAIL`, `PARTIAL` o `BLOCKED` por caso; PO decide el cierre.
