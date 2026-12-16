# Seguimiento — SPEC 01

Estado formal **CLOSED** · Nivel **L3** · Corte 2026-12-09, America/Mexico_City  
Chat Codex vigente de Tribu 01 · Alcance solicitado: creación de tablas y vínculo operador–cuenta.  
Destino DEV confirmado desde macOS en `tcp:127.0.0.1,1433`. Base efectiva coincide con SECRET. Candidata aplicada en DEV. Se verificaron siete tablas y 16 FK por catálogo.  
Fuente: [SPEC 01](../../specs/001-tablas-multicompania/spec.md).

| Referencia | Siguiente acción | Responsable | Estado del trabajo | Dependencia y condición de salida | Evidencia y siguiente responsable | Acción manual del Product Owner |
| --- | --- | --- | --- | --- | --- | --- |

**Cierre:** El PO ordenó cerrar el SPEC 01. Coordinator concilió T001–T010, DEV_REPORT, TEST_REPORT y QA_COVERAGE. Cierre formal registrado.

## Historial

- 2026-12-09 · Coordinator registró el modelo solicitado y clasificó el trabajo como L3.
- 2026-12-09 · El PO identificó SECRET como fuente del destino. Coordinator preparó el plan y las tareas provisionales.
- 2026-12-09 · El PO confirmó un máximo de un operador por cuenta y compañía. T001 completada.
- 2026-12-09 · PO autorizó desarrollo. Coordinator y Developer confirmaron que el puerto local 11433 no estaba escuchando. La apertura con verificación estricta devolvió código SSH 255 y fallo de verificación de la clave del host. Se preparó `db/preflight/001_rutto_security.sql` sin ejecutarlo.
- 2026-12-09 · El PO autorizó el puerto local directo 1433. Developer confirmó Darwin y ejecutó el preflight de solo lectura con salida exitosa. `security.GeneralCompanies.Id` es `uniqueidentifier NOT NULL`, PK activa de una columna. El catálogo mostró `security.Users.CompanyId` con FK a `REFA.Companies.id`. El preflight no acreditó una clave de pertenencia con `security.GeneralCompanies`.
- 2026-12-09 · El PO excluyó la comprobación de pertenencia cuenta–compañía de este SPEC. T002 completada.
- 2026-12-09 · PO autorizó proceder. Coordinator verificó permisos efectivos de creación y REFERENCES. El cliente corrigió el error 15600 de SESSION_CONTEXT enlazando el destino en el lote. La migración se aplicó en DEV y el catálogo confirmó las siete tablas y 16 FK. Tester verificó que la credencial no acredita permiso para crear otra base en la instancia.
- 2026-12-09 · Developer verificó en DEV las 16 FK activas y confiables, el índice filtrado y las marcas de migración. Coordinator inició un contenedor desechable con credencial sintética para los ensayos de reversión y QA. Developer inició T008 aislado.
- 2026-12-09 · Developer completó T008 con smoke y reversión en DEV aislado. Tester inició QA independiente y registró la primera corrida y el retest del fixture de QA-02.
- 2026-12-09 · Tester registró QA-01–QA-05 PASS en DEV aislado sobre los mismos hashes de migración. Coordinator concilió verificación de catálogo en DEV compartido, smoke y QA aislado. SPEC listo para cierre formal.
- 2026-12-09 · El PO ordenó cerrar el primer SPEC. Coordinator registró CLOSED tras conciliar desarrollo y QA independiente PASS en los cinco casos.
