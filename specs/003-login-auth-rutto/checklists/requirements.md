# Checklist de calidad de requisitos · SPEC 03

**Purpose**: Revisar integridad, seguridad y testabilidad del SPEC antes de planificar.  
**Created**: 2026-12-10  
**Feature**: [spec.md](../spec.md)

## Contenido

- [x] El alcance declara credenciales y Google en DEV, y destino Principal vacío.
- [x] Implementación, aceptación y QA se limitan a DEV; producción queda fuera de alcance.
- [x] La referencia HINEBA y la adaptación Google de MarVirtualPlatform están diferenciadas.
- [x] Roles Administrador y Operador comparten destino; la compañía default la decide el servidor.
- [x] Reutilización de las rutas HTTP Auth existentes confirmada por PO; se requieren adaptaciones internas para RUTTO.
- [x] Recuperación de contraseña quedó fuera del alcance de este SPEC.
- [x] API destino confirmado por PO como API_DEV.
- [x] Bootstrap inicial DEV completado y registrado de forma saneada en el handoff; rol Operador disponible sin asignación durante ese bootstrap.

## Requisitos y seguridad

- [x] Cada método tiene escenarios positivos y negativos verificables.
- [x] Se prohíbe vincular Google solo por coincidencia de email.
- [x] Se requiere validación server-side y sesión interna RUTTO; Google ID token no equivale a permiso RUTTO.
- [x] Principal requiere sesión autorizada y rechaza acceso directo anónimo.
- [x] Compañías elegibles, contexto default ausente y regla de operador/admin están trazados en contrato de backend.
- [x] Contrato de credenciales, Google, refresh/logout y errores está definido y cotejado contra Swagger/API actual.
- [x] Google reutiliza las tablas/procedimientos Auth existentes; no se crean tablas, columnas ni endpoints. Su cobertura se verifica en DEV mediante preflight de solo lectura.
- [x] El preflight de persistencia Google precede su implementación y detiene ese subflujo si faltan garantías requeridas.
- [x] Tareas que modifican archivos compartidos entre credenciales y Google están serializadas.
- [x] Regla de compañía default y política de refresh están definidas: `Auth:RUTTO:DefaultCompanyId` por entorno; casilla controla persistencia del refresh; access token solo en memoria.
- [x] Recuperación de contraseña está marcada fuera de alcance.

## Estado

Bootstrap autorizado DEV completado y diseño L3 documentado. SPEC permanece DRAFT hasta promoción explícita del Coordinator a READY_FOR_DEV tras verificar consistencia; producción queda fuera de alcance.
