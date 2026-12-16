# Contrato API — Catálogos RUTTO

Estado: propuesta normativa para SPEC04. Base URL de desarrollo: `http://127.0.0.1:15010`. Prefijo: `/api`. Swagger: definición seleccionable `RAG-RUTTO`.

## Seguridad

- Todas las operaciones requieren bearer token válido de la aplicación RUTTO y rol `Administrador` (comparación case-insensitive).
- `Operador` y cualquier otro rol reciben `403` para los recursos de este contrato; la aplicación web bloquea sus rutas protegidas.
- La compañía y el usuario se obtienen del token validado y del vínculo activo de seguridad. El contrato no acepta `CompanyId`, `UserId`, `ApplicationId` ni claves sustitutas de autorización.
- Nunca devolver ni registrar tokens, connection strings o identificadores de compañías que no pertenezcan al usuario.

## Frontera de datos

- Angular solo llama esta API; nunca se conecta a SQL Server.
- Cada lectura/escritura descrita aquí se ejecuta en la API mediante un procedimiento almacenado versionado en `db/procedures/rutto/catalogos/`, invocado con `CommandType.StoredProcedure`.
- No se permite SQL CRUD inline en controller/repository. Los procedimientos aplican como autoridad las reglas de negocio persistentes: compañía, validación de dominio, unicidad, referencias, bajas/reactivaciones y atomicidad.
- La API conserva autenticación/autorización HTTP, validación de forma/tipo de payload y mapeo de códigos de resultado de DB a respuestas HTTP seguras.
- Los parámetros de compañía y entidad se enlazan como parámetros tipados; la compañía proviene exclusivamente del contexto autenticado y nunca del JSON de entrada. La API no construye SQL concatenando valores del cliente.

## Recursos

Las cuatro colecciones usan el mismo ciclo REST. `{id}` es un entero positivo de 64 bits serializado como string JSON para preservar precisión.

| Verbo | Ruta | Resultado |
|---|---|---|
| GET | `/api/rutto/catalogos/operadores?search={texto}&estado=all\|activo\|inactivo` | Lista del tenant filtrable; `estado` opcional, default `all`. |
| POST | `/api/rutto/catalogos/operadores` | Alta activa; `201` y DTO creado. |
| PUT | `/api/rutto/catalogos/operadores/{id}` | Actualiza datos permitidos y/o reactiva; código puede cambiar si es único. `200` y DTO actualizado. |
| DELETE | `/api/rutto/catalogos/operadores/{id}` | Baja lógica; `204`, fila conservada con estado inactivo. |

Repetir la colección anterior sustituyendo `operadores` por `unidades`, `ubicaciones` o `rutas`. No se expone eliminación física.

### Payloads

```json
{
  "codigoOperador": "OP-043",
  "nombreCompleto": "Operador Sintetico 043",
  "telefono": "+52 81 0000 0000"
}
```

```json
{
  "codigoOperador": "OP-043-A",
  "nombreCompleto": "Operador Sintetico Editado",
  "telefono": null,
  "activo": true
}
```

```json
{
  "codigoUnidad": "UNI-108",
  "placas": "45-AM-8N",
  "marca": "Kenworth",
  "modelo": "T680 · 2024"
}
```

```json
{
  "nombre": "Cedis Guadalupe Sintetico",
  "tipo": "Origen / Patio",
  "latitud": 25.6768,
  "longitud": -100.2565
}
```

Los IDs de origen y destino pertenecen a la compañía del token.

```json
{
  "codigoRuta": "RUT-043",
  "origenUbicacionId": "6",
  "destinoUbicacionId": "2",
  "distanciaEstimadaKm": 86.4,
  "duracionEstimadaMinutos": 75
}
```

Las solicitudes de edición de Unidad y Ruta pueden cambiar el código si continúa único en la compañía; Ubicación no acepta una clave, pues su presentación se deriva del ID. Actualizaciones reciben su campo booleano de estado para permitir reactivación. La baja se realiza solo mediante `DELETE` lógico.

### DTO de lista/respuesta

```json
{
  "id": "42",
  "codigo": "OP-042",
  "nombreCompleto": "Roberto Hernandez",
  "telefono": "+52 81 0000 0000",
  "activo": true
}
```

- Operadores: `id`, `codigo`, `nombreCompleto`, `telefono`, `activo`.
- Unidades: `id`, `codigo`, `placas`, `marca`, `modelo`, `activa`.
- Ubicaciones: `id`, `clave` calculada `UBI-{id:D2}`, `nombre`, `tipo`, `latitud`, `longitud`, `activa`.
- Rutas: `id`, `codigo`, `origenUbicacionId`, `origenNombre`, `destinoUbicacionId`, `destinoNombre`, `distanciaEstimadaKm`, `duracionEstimadaMinutos`, `activa`.
- Toda lista devuelve `{ "items": [], "total": 0 }` y nunca incluye `CompanyId` ni `UserId`.

## Validación y errores

- `400 INVALID_REQUEST`: formato, longitud, rango, coordenadas o relación inválidos.
- `401`: token ausente, inválido o expirado.
- `403`: rol distinto de ADMINISTRADOR, aplicación no autorizada o compañía sin vínculo.
- `404 NOT_FOUND`: ID inexistente o fuera del tenant; ambas condiciones tienen la misma respuesta y no revelan existencia ajena.
- `409 DUPLICATE_CODE`: código repetido dentro de la misma compañía.
- `409 IN_USE`: intento de dar de baja una Ubicación usada por una Ruta activa.
- `503 UNAVAILABLE`: DB/API dependencia indisponible.
- Respuesta de error: `{ "code": "...", "message": "..." }` con mensaje seguro, sin detalle SQL ni datos de otro tenant.

## Comportamiento del listado

- Orden estable por código y luego ID; paginación no se agrega a v1 (los datos se limitan por compañía y el alcance no pidió paginación). El límite de volumen se revisa en QA/plan si el preflight detecta un catálogo grande.
- Search insensible a mayúsculas/minúsculas según collation efectiva y busca por código, nombre, teléfono/placas o nombre de ubicación de forma acotada al recurso.
- `DELETE` cambia únicamente el flag activo. Las FK e historial permanecen. Listados de catálogos conservan inactivos para consulta/edición; dropdowns futuros de operaciones los filtran.
