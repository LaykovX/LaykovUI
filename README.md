# LaykovUI

Interfaz todo en uno para **World of Warcraft 3.3.5a** (Wrath). Un solo addon con modo de edición (HUD Edit Mode)
donde se mueve, escala y configura cada elemento de la pantalla, con layouts/perfiles que se guardan y se comparten.

## Qué hace

- **HUD Edit Mode** (`/eml`): mueve, escala, bloquea y configura cada elemento. Opciones por elemento (mostrar con el mouse,
  fade con retardo, tamaño, etc.).
- **Layouts / perfiles**: varios layouts guardados, uno por defecto de la cuenta, exportar/importar, ajuste automático
  a la resolución y la escala de UI. Incluye `Default` y `Laykov Profile` (protegidos: lo que se cambia en ellos se guarda
  como un layout nuevo).
- **Barras de acción**: barra principal, barras laterales, de formas/stance y de mascota, con espaciado, tamaño y arte
  configurables, teclas abreviadas y cambio de barra por forma.
- **Marcos de unidad**: jugador, objetivo, foco y compañeros.
- **Marcos de banda y de grupo propios** (estilo raid): ancho, alto, orientación, grupos, colores por aura (con rangos),
  menú de clic derecho y exportar/importar solo estos marcos.
- **Bolsas**: bolsas unificadas con búsqueda, orden y apertura también en combate.
- **Chat**: pestañas, fade, caja de texto del mismo ancho, nombres con color de clase, enlaces y más.
- **Barra de casteo** para jugador, objetivo y foco, con latencia, ticks y una sola barra para "Crear todo" de profesiones.
- **Tooltips** con IDs de hechizo/objeto.
- **DR Tracker** (rendimientos decrecientes) para arena.
- **Botones del minimapa** agrupados con apertura al pasar el mouse.
- **QoL**: dispel/purga de buffs, correo, durabilidad del equipo, botón de salir del vehículo, tracker de objetivos con altura
  ajustable.

## Addons que reemplaza

| Addon | Función |
|---|---|
| ActionBarSaver | Guardar/restaurar las barras de acción |
| Binder | Asignar teclas |
| Bagnon | Bolsas unificadas |
| Genie | Bolsas / ordenar inventario |
| Grid2 | Marcos de banda / sanadores |
| Dominos / Bartender | Barras de acción |
| SnowfallKeyPress | Lanzar al presionar la tecla |
| Prat / Chatter | Mejoras de chat |
| Postal | Correo |
| ClassColorFrames | Marcos con color de clase |
| IDTip | IDs en tooltips |
| DispelThatBuff | Quitar buffs con clic |
| MinimapButtonFrame | Agrupar botones del minimapa |
| Compact Raid Frames | Marcos de banda estilo moderno (`LaykovUI_Compact`; requiere ClassicAPI, que no viene incluido) |

## Contenido del repositorio

- `LaykovUI/`: el addon principal.
- `LaykovUI_Compact/`: marcos compactos de banda/grupo (CUF).

## Instalación

Copiar las carpetas a `World of Warcraft 3.3.5a\Interface\AddOns\` y reiniciar el juego.
Al agregar archivos nuevos hace falta un reinicio completo; con cambios en archivos existentes basta `/reload`.
