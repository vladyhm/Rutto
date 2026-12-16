# RuttoWeb · Autenticación RUTTO

Login de RUTTO basado en el cover de la plantilla Angular aprobada. En DEV conecta el acceso por usuario/contraseña y Google con los endpoints Auth existentes, y dirige a la ruta protegida `Principal`, inicialmente vacía.

La configuración pública DEV está en `src/environments/environment.ts`. El ID público de Google está autorizado para `http://localhost:4200`. Las credenciales privadas permanecen fuera de Angular.

## Ejecución

Desde esta carpeta, inicia el servidor de desarrollo:

```bash
npm start
```

La API se configura en `src/environments/environment.ts`; la autenticación requiere que API_DEV esté disponible. No ejecutar este build como validación de producción.
