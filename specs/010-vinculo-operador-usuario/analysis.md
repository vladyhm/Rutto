# Análisis anterior

El análisis vigente del ciclo CLARIFY/PLAN/TASK/ANALYZE está en [SDD_ANALYSIS](../../handoffs/10/SDD_ANALYSIS.md).

# Análisis

El modelo propuesto reutiliza las claves de ApplicationUsers y CompanyApplications. La relación explícita evita inferir pertenencia por correo o por habilitación general de una aplicación.

La autorización requiere relación vigente y rol de aplicación. Si un usuario debe tener roles distintos entre compañías de la misma aplicación, hay que revisar el alcance de UserRoles.

El acceso actual web con compañía configurada y la resolución móvil global requieren adaptación. Las asignaciones históricas no se migrarán automáticamente sin validar su alcance.

El PO aprobó el modelo para desarrollo. La candidata y el smoke transaccional están documentados en DEV_REPORT. Falta revisar las asignaciones iniciales, integrar el cliente móvil y ejecutar QA independiente.
