# Plan · SPEC 02

**Branch** `002-login-cover-rutto` · **Date** 2026-12-10 · **Level** L2 · **Status** complete

## Resumen

Personalizar el diseño de login Angular basado en `login-cover`, conservando el esqueleto de la plantilla aprobada, tomando colores del nodo de Figma, el logo desde `Imagenes/Rutto.png` y manteniendo únicamente el icono Google como opción social. Los controles son visuales y no navegan ni autentican.

## Contexto técnico

- **Lenguaje** TypeScript / HTML / SCSS
- **Dependencias** Angular de la plantilla `/Volumes/Proyectos/Plantilla/angular` (`@angular/core ^22.1.1`)
- **Almacenamiento** No aplica
- **Pruebas** `npm test` y `npm run build` según scripts de plantilla
- **Plataforma** Web de escritorio y móvil
- **Meta de alcance** Una pantalla en `RuttoWeb`
- **Restricciones** Seguir exactamente la plantilla. No crear patrones ni objetos nuevos sin indicación del PO. Sin API, autenticación o rutas posteriores.

## Revisión de constitución

- Respeta la decisión explícita del PO de usar una plantilla y evitar invenciones.
- No introduce persistencia ni acceso a datos.
- La comprobación es visual y estática. No hay datos reales que preparar.

## Decisiones de diseño

1. Usar la estructura de `src/app/features/auth/cover/login` de la plantilla como punto de partida.
2. Sustituir el logo de muestra por `Imagenes/Rutto.png`.
3. Aplicar gradientes y colores especificados en el SPEC con los mismos valores y opacidades leídos de Figma.
4. Mantener los campos de usuario y contraseña, el botón principal y el botón Google como elementos visuales de la composición. Quitar Facebook, Apple, registro, recuperar contraseña y navegación asociada.
5. Desactivar el submit y la acción del botón Google para que no cambien ruta, abran un proveedor ni realicen llamadas.
6. Reutilizar estructura HTML, estilos, librerías y assets existentes. No añadir dependencias, componentes o servicios nuevos para esta pantalla.

## Estructura afectada

```text
RuttoWeb/
└── src/
    ├── app/features/auth/cover/login/  # componente de la plantilla adaptado
    ├── assets/                         # copia controlada de assets requeridos
    └── styles.scss                     # solo si el punto de entrada de plantilla lo requiere
Imagenes/Rutto.png                      # origen del logo RUTTO
```

## Puertas

- Antes de implementación, Coordinator confirma que el contenido visible corresponde a la referencia aprobada y a la plantilla.
- Developer implementa y verifica la vista y ausencia de navegación.
- Tester coteja 390 px y 1440 px y revisa que permanezca solo Google.
