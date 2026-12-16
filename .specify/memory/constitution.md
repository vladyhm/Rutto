<!-- Sync Impact Report
Version change: 1.0.0 → 1.1.0
Modified principles: none
Added principle: VI. Lógica de negocio primero en DB
Added guidance: data access boundary and DEV/SDD workflow
Removed sections: none
Follow-up: remove this scratch report before committing the amendment.
-->

# Constitución de RUTTO

## Principios Fundamentales

### I. Alcance primero

El PO aprueba SPEC, criterios, entorno y límites. No promover desarrollo sin diseño comprobable por criterio. Toda SPEC registra su nivel antes de planificar.

### II. Responsabilidad y evidencia

Coordinator concilia y despacha; Developer implementa y verifica técnicamente; Tester dicta QA con ejecución propia en L2/L3. Ni el smoke ni la confirmación manual del PO equivalen a QA independiente.

### III. Autonomía dentro de DEV

Trabajar con datos sintéticos y vías autorizadas, sin aprobación por cada prueba o dato. No introducir información real, credenciales o cambios de producción. Accesos, infraestructura o destinos de otro proyecto no se heredan.

### IV. Continuidad

Si un caso falla o se bloquea, continuar los independientes. En DEV, acreditar acceso al resultado antes de activar diagnóstico temporal. Conservar resultados parciales y registrar bloqueos sin convertirlos en PASS.

### V. Gobernanza y autorización

El PO decide cambios materiales de alcance, riesgo o destino y el cierre formal. Nunca registrar `CLOSED` sin orden expresa del PO. Registrar cambios a esta Constitución con fecha, motivo y versión.

### VI. Lógica de negocio primero en la base de datos

En funcionalidades que persisten datos, la mayor parte técnicamente posible de la lógica de negocio MUST residir en la base de datos, preferentemente en procedimientos almacenados versionados. Los procedimientos deben ser la autoridad para reglas dependientes de datos, validaciones de dominio, integridad entre entidades, aislamiento por compañía, unicidad, transiciones de estado y atomicidad de escrituras.

Las aplicaciones cliente, incluido Angular, MUST acceder a la DB únicamente a través de la API o un servicio backend autorizado; nunca abrirán conexiones directas a la DB. La API invocará procedimientos almacenados para las lecturas y escrituras de negocio y no implementará SQL CRUD inline. La API puede conservar lógica cuando sea propia de autenticación/autorización HTTP, validación estructural de protocolo, orquestación, integración externa, o cuando una regla no pueda implementarse de forma segura o práctica en la DB. Cada excepción debe documentarse con su razón en el plan/contrato de la SPEC. La validación de interfaz mejora la experiencia, pero no sustituye la validación autoritativa de DB/API.

## Restricciones adicionales

- Trabajar únicamente en entornos autorizados. Para DEV, usar credenciales guardadas en SECRET sin exponerlas y datos sintéticos; no asumir permisos, servicios o destinos de otros proyectos.
- Ninguna escritura ni despliegue en producción sin autorización explícita del PO.
- Toda escritura persistente debe tener preflight, límites de destino y reversión adecuados al nivel de riesgo.

## Flujo de desarrollo

- Aplicar el flujo SDD descrito en [WORKFLOW](../../handoffs/WORKFLOW.md) y [SDD_BLOCKS](../../handoffs/SDD_BLOCKS.md).
- Los estados son `DRAFT → READY_FOR_DEV → IN_DEVELOPMENT`; L2/L3 requieren QA independiente antes de `READY_TO_CLOSE`.
- Mantener el estado operativo y la tabla global en `handoffs/<SPEC>/CURRENT_TASK.md`; no inferir una SPEC activa si ese handoff no existe.
- Verificar límites de compañía en la frontera de API y en los procedimientos de DB, con pruebas sintéticas.

## Gobernanza

Esta Constitución es la autoridad para las prácticas de RUTTO y prevalece sobre guías subordinadas. El PO aprueba enmiendas; cada cambio registra fecha, motivo y versión semántica. Una nueva obligación o principio incrementa MINOR; una modificación incompatible incrementa MAJOR; una aclaración sin cambio de obligación incrementa PATCH. Coordinator verifica el cumplimiento al analizar SPEC/plan/tareas y al conciliar la evidencia. Los detalles operativos viven en [WORKFLOW](../../handoffs/WORKFLOW.md) y [SDD_BLOCKS](../../handoffs/SDD_BLOCKS.md).

**Version**: 1.1.0 | **Ratified**: 2026-12-09 | **Last Amended**: 2026-12-12
