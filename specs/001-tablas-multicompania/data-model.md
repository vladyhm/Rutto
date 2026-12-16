# Modelo de datos · SPEC 01

Los nombres y atributos de las siete entidades están en [Entidades del SPEC](spec.md#entidades). Cada ID propio conserva su papel de PK según el diagrama. Las tablas referenciadas por otra tabla RUTTO exponen una clave candidata compuesta que incluye CompanyId y su ID, según [contrato](contracts/schema.md).

Son obligatorios CompanyId, los identificadores propios y las FK operativas del diagrama, salvo ViajeId en EventoJornada y el vínculo de cuenta en Operador. Latitud y Longitud de EventoJornada admiten ausencia. En el diseño provisional, FinEn y los tiempos reales de Viaje admiten ausencia para representar operación en curso. CompanyId es `uniqueidentifier NOT NULL` y la clave de cuenta de Operador es `uniqueidentifier NULL`. Los demás dominios se fijarán al cerrar el diseño. El SPEC no define catálogos ni transiciones de estados.

## Dominios para la migración inicial

IDs propios `bigint IDENTITY`. Códigos `nvarchar(50)`, nombres `nvarchar(200)`, teléfono y placas `nvarchar(32)`, marca y modelo `nvarchar(100)`, tipo y estado `nvarchar(50)`, observación `nvarchar(1000)`. Marcas de actividad `bit`. Fechas `datetime2(3)`, en UTC por contrato. Coordenadas `decimal(9,6)`, distancia `decimal(12,3)`, duración en minutos `int`. Son opcionales Teléfono, Marca, Modelo, estimaciones de Ruta, fin de Jornada, tiempos reales de Viaje, Observación y los campos indicados como opcionales arriba. Los demás campos del diagrama son obligatorios. Se conservan estados como texto para que el SPEC no introduzca un catálogo.
