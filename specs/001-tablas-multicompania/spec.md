# SPEC 01 · Tablas multicompañía de RUTTO

**Fecha** 2026-12-09  
**Estado** CLOSED  
**Nivel** L3 por la integridad multicompañía, la referencia al esquema compartido de seguridad y la migración persistente.

El usuario solicita crear las tablas de RUTTO a partir del modelo E-R adjunto y vincular a los operadores con las cuentas existentes para su futuro acceso a la plataforma. El diagrama aporta las entidades, atributos y relaciones. El vínculo con `security.Users` procede de la solicitud del usuario.

## Aclaraciones

### Sesión 2026-12-09

- El PO indicó usar el destino DEV de `SECRET`. La configuración identifica host y base. Su disponibilidad y los metadatos de seguridad se comprobarán antes del DDL.
- El PO confirmó que una cuenta puede vincularse como máximo a un operador por compañía.

- El PO confirmó que este SPEC no requiere una relación de pertenencia cuenta–compañía. Si se requiere para un flujo futuro, podrá resolverse por aplicación.

## Escenarios y pruebas

1. **Operación por compañía (P1).** Con dos compañías sintéticas, registrar en cada una un operador, una unidad, dos ubicaciones, una ruta, una jornada, un viaje y eventos. Cada relación válida se conserva. Repetir cada relación con un registro de la otra compañía y verificar que se rechace.
2. **Vinculación del operador (P1).** Registrar un operador sin cuenta y vincularlo posteriormente a una cuenta existente. Verificar el rechazo si la cuenta no existe o incumple la cardinalidad aprobada.
3. **Eventos de jornada (P2).** Registrar un evento sin viaje y otro con un viaje de la misma jornada. Rechazar el viaje de otra jornada incluso si pertenece a la misma compañía.

### Casos límite

- Compañía inexistente en cualquiera de las siete tablas.
- Origen y destino de una ruta verificados por separado.
- Coordenadas opcionales y evento sin viaje.
- Fallo a mitad de la creación y reversión en DEV, conservando los objetos compartidos de seguridad.

## Requisitos

- **FR-001.** Crear las siete tablas del modelo en el esquema `RUTTO`.
- **FR-002.** Exigir en cada tabla un `CompanyId` con referencia a `security.GeneralCompanies.Id`.
- **FR-003.** Exigir que cada relación entre registros de RUTTO corresponda a la misma compañía.
- **FR-004.** Permitir el vínculo posterior entre un operador y una cuenta existente de `security.Users`. Una cuenta puede vincularse como máximo a un operador por compañía.
- **FR-005.** Exigir jornada para cada evento. Cuando se indique viaje, exigir que pertenezca a esa jornada.
- **FR-006.** Entregar creación verificable y reversión probada en DEV. Preservar los objetos y registros existentes del esquema compartido `security`.

### Entidades

Todas las tablas tienen `CompanyId` y el identificador propio indicado en el modelo.

| Tabla | Identificador | Atributos y relaciones |
| --- | --- | --- |
| `RUTTO.Operador` | `OperadorId` | `CodigoOperador`, `NombreCompleto`, `Telefono`, `Activo`, vínculo opcional a `security.Users` |
| `RUTTO.Unidad` | `UnidadId` | `CodigoUnidad`, `Placas`, `Marca`, `Modelo`, `Activa` |
| `RUTTO.Ubicacion` | `UbicacionId` | `Nombre`, `Tipo`, `Latitud`, `Longitud` |
| `RUTTO.Ruta` | `RutaId` | `CodigoRuta`, `OrigenUbicacionId`, `DestinoUbicacionId`, `DistanciaEstimadaKm`, `DuracionEstimadaMinutos`, `Activa` |
| `RUTTO.Jornada` | `JornadaId` | `OperadorId`, `UnidadId`, `InicioEn`, `FinEn`, `Estado` |
| `RUTTO.Viaje` | `ViajeId` | `JornadaId`, `RutaId`, `Estado`, `InicioProgramadoEn`, `FinProgramadoEn`, `InicioRealEn`, `FinRealEn` |
| `RUTTO.EventoJornada` | `EventoId` | `JornadaId`, `ViajeId` opcional, `TipoEvento`, `OcurridoEn`, `RecibidoEn`, `Observacion`, `Latitud` y `Longitud` opcionales |

## Criterios de éxito

- **SC-001.** Las siete tablas aceptan registros válidos para dos compañías sintéticas y rechazan una compañía inexistente.
- **SC-002.** Cada intento de enlazar registros de compañías distintas se rechaza.
- **SC-003.** Un operador puede existir sin cuenta y vincularse al recibir una válida. Se rechazan los vínculos inválidos conforme a FR-004.
- **SC-004.** Se aceptan eventos sin viaje y con viajes de su jornada. Se rechazan los de otra jornada.
- **SC-005.** El fallo parcial y la reversión en DEV preservan los objetos compartidos y sus registros.

## Alcance y dependencias

El alcance es la estructura de datos y su verificación. Autenticación, altas de cuentas, permisos de lectura por compañía, API y pantallas corresponden a entregas posteriores. Las referencias entre entidades operativas comprueban que los registros sean de la misma compañía.

Se propone que el vínculo con la cuenta sea opcional mientras se habilita el acceso de los operadores. El preflight confirmó las claves compartidas en DEV.
