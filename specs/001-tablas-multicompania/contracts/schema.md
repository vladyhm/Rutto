# Contrato de integridad del esquema

| Origen | Destino | Regla |
| --- | --- | --- |
| Las siete tablas, CompanyId | security.GeneralCompanies, Id | Obligatoria |
| Operador, clave de cuenta | security.Users, Id | Opcional. Una cuenta puede vincularse como máximo a un operador por compañía |
| Ruta, CompanyId y OrigenUbicacionId | Ubicacion, CompanyId y UbicacionId | Obligatoria |
| Ruta, CompanyId y DestinoUbicacionId | Ubicacion, CompanyId y UbicacionId | Obligatoria |
| Jornada, CompanyId y OperadorId | Operador, CompanyId y OperadorId | Obligatoria |
| Jornada, CompanyId y UnidadId | Unidad, CompanyId y UnidadId | Obligatoria |
| Viaje, CompanyId y JornadaId | Jornada, CompanyId y JornadaId | Obligatoria |
| Viaje, CompanyId y RutaId | Ruta, CompanyId y RutaId | Obligatoria |
| EventoJornada, CompanyId y JornadaId | Jornada, CompanyId y JornadaId | Obligatoria |
| EventoJornada, CompanyId, JornadaId y ViajeId | Viaje, CompanyId, JornadaId y ViajeId | Exigible cuando ViajeId tiene valor |

El borrador usa acciones referenciales sin cascada. Confirmar las claves únicas de destino antes de escribir el DDL.
