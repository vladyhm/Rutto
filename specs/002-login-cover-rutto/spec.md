# SPEC 02 · Diseño del login de RUTTO

**Feature Branch** `002-login-cover-rutto`  
**Created** 2026-12-10  
**Status** CLOSED · 2026-12-10

## Contexto

Diseñar únicamente la vista de inicio de sesión de RUTTO usando la pantalla `login-cover` de la plantilla Angular aprobada en `/Volumes/Proyectos/Plantilla/angular`. Personalizarla con los colores establecidos en el nodo de login de Figma. La aplicación conservará la estructura de la plantilla. No se añadirán patrones, componentes ni objetos ajenos a esa estructura sin instrucción del PO.

## Clarify

La solicitud especifica la plantilla, la pantalla, la paleta, la opción social que permanece y el límite funcional. No quedan aclaraciones críticas para planificar. Los controles se representan para el diseño y no autentican ni navegan.

## Escenarios y pruebas

### US1 · Presentar el login de RUTTO (P1)

Una persona que visita la aplicación ve una pantalla de login derivada del layout `login-cover`, personalizada con la identidad de RUTTO.

**Prueba independiente**: ejecutar RuttoWeb y cotejar la pantalla con la vista de login de la plantilla y el nodo aprobado de Figma en escritorio y móvil.

**Aceptación**

1. Se conserva la composición base de dos paneles de `login-cover`, adaptada a pantallas pequeñas.
2. El panel izquierdo reproduce la composición aprobada en Figma: logo arriba, título y descripción alineados a la izquierda y beneficios en la parte inferior, sin recuadro alrededor del texto.
3. El panel izquierdo usa el degradado aprobado en Figma, incluido su ángulo y paradas.
4. Los encabezados y textos usan los colores aprobados de Figma.
5. El botón principal usa el degradado aprobado en Figma.
6. Entre los accesos sociales permanece solo el icono de Google. Se eliminan los iconos de Facebook y Apple.
7. La pantalla no redirige ni abre otra vista al enviar el formulario o activar Google.
8. La distribución responsive se comporta como `login-cover` de la plantilla: panel de marca centrado y visible desde `lg`; en pantallas menores el panel se oculta y el logo pasa sobre el formulario.

### Casos límite

- A 390 px de ancho el formulario permanece visible y utilizable, con el panel lateral adaptado siguiendo el comportamiento del cover.
- A 1440 px de ancho se mantienen los dos paneles y su jerarquía visual.
- No se muestran elementos de navegación a recuperación de contraseña, registro u otras vistas.

## Requisitos funcionales

- **FR-001**: RuttoWeb debe presentar una sola pantalla de inicio de sesión basada en el layout `login-cover` de la plantilla aprobada.
- **FR-002**: El panel lateral, los textos y el botón principal deben aplicar los colores del nodo de login aprobado en Figma.
- **FR-003**: La zona de acceso social debe conservar únicamente el icono de Google y retirar los iconos de Facebook y Apple.
- **FR-004**: El diseño debe reutilizar la estructura, assets y convenciones ya presentes en la plantilla. Cualquier patrón u objeto nuevo requiere indicación del PO.
- **FR-005**: En este SPEC los controles son únicamente visuales. No implementan autenticación, enlaces externos, navegación ni redirección.
- **FR-006**: La pantalla debe presentarse sin desbordamiento horizontal en anchos de 390 px y 1440 px.

## Referencias visuales aprobadas

Valores leídos del nodo de Figma del login, no estimados desde una captura.

| Elemento | Valor |
| --- | --- |
| Fondo del panel izquierdo | Degradado lineal con paradas `#E0F2FE`, `#E6F7F5` y `#0284C7` al 30% de opacidad en la última parada |
| Ángulo del degradado del panel izquierdo | `120.32585050038857deg` |
| Composición del panel izquierdo | Logo arriba; texto sin contenedor, alineado a la izquierda; beneficios con iconos de confirmación al pie |
| Posición del logo y columna | Logo centrado horizontalmente; columna con padding vertical 48 px y spacer final de 17 px según el nodo 22:6 |
| Comportamiento responsive | Igual a la plantilla `login-cover`: dos paneles centrados en desktop desde 992 px; debajo de ese breakpoint, panel izquierdo oculto y logo encima del formulario |
| Tipografía del panel izquierdo | Inter: título Bold 24/30 px; descripción Regular 14/21 px; beneficios Regular 13/19.5 px |
| Espaciado del panel izquierdo | Padding 48 px 32 px; separación logo/bloque 15 px; separación título/descripción 16 px; beneficios con borde superior, padding-top 17 px y gap 8 px |
| Beneficios | Inter Regular 13/19.5 px, `#075985`; iconos 20 px; tres filas separadas 8 px |
| Efectos del panel | Dos círculos blur 256 px/64 px: `rgba(2,132,199,.25)` arriba a la derecha y `rgba(14,147,132,.25)` abajo a la izquierda |
| Encabezado principal | `#075985` |
| Texto descriptivo del panel | `#374151` |
| Texto principal del formulario | `#075985` |
| Texto secundario | `#6A7486` |
| Texto de labels | `#374151` |
| Botón principal | Degradado lineal `#019DD5`, `#00B5E2` y `#BAEAFF` |
| Tipografía indicada en Figma | Inter, pesos 400, 500 y 700 |

## Criterios de éxito

- **SC-001**: La pantalla conserva el layout `login-cover` y los colores indicados para los cuatro grupos visuales definidos, cotejados con Figma.
- **SC-002**: El botón o espacio social muestra solo Google. Facebook y Apple no aparecen.
- **SC-003**: En viewports de 390 px y 1440 px la pantalla no tiene desbordamiento horizontal.
- **SC-004**: Enviar el formulario y activar Google no cambian la ruta ni inician una solicitud de autenticación.

## Fuera de alcance

Autenticación con Google, API, almacenamiento de sesión, autorización, rutas posteriores al login, recuperación de contraseña, registro, guardias de ruta y dashboards.

## Supuestos

- El logotipo del login será `Imagenes/Rutto.png`. El icono Google se toma del asset correspondiente de la plantilla. No se copian datos de ejemplo que contenga el diseño de referencia.
- El texto y los campos existentes en `login-cover` se conservan salvo enlaces o botones que llevarían a flujos fuera de alcance.
- “Solo Google” se refiere a los proveedores sociales de acceso.
