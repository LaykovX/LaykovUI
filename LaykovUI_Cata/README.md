# LaykovUI (Cataclysm 4.3.4, standalone)

Recreación del **HUD Edit Mode** de retail para el cliente 4.3.4 (Interface 40300). Versión standalone: no incluye PvP Raid Frames (Laykov_Frames) ni Arena Frames (sArena). Backport de LaykovUI 3.3.5, sin probar en el juego.

## Instalación
Copia la carpeta `LaykovUI` a `World of Warcraft\Interface\AddOns\` y haz `/reload`.

## Uso
- `/lui` (o `/editmode`, `/laykov`) abre/cierra el modo edición. También hay un botón en el menú de ESC.
- `/eml keybind` activa **Quick Keybind Mode**: pasa el ratón sobre un botón y pulsa una tecla (ESC sobre un botón borra su atajo; ESC sin botón sale).
- `/eml layout [nombre]` lista / cambia de layout.

## Funciones
- **Layouts**: nueva, duplicar, renombrar, eliminar, **exportar / importar** (cadena `EML1:...`), y **layout default de toda la cuenta** (cada personaje la sigue salvo que elijas otra).
- **Grid Mode**: cuadrícula con cruz central, tamaño ajustable, imán a la cuadrícula, imán a otros elementos y bordes/centro de pantalla, guías y lectura de coordenadas al arrastrar. X/Y exactos y flechas de empuje (Shift = 10 px).
- **Por elemento**: escala, opacidad, fade (opacidad al estar inactivo, visible en combate / al pasar el ratón), ocultar, restablecer.
- **Unit Frames** (jugador, objetivo, foco, ToT, mascota, grupo): color de clase en la barra de vida y en el nombre, texto de vida y de maná (`24K`, `100%`, `24K - 100%`, `24K / 30K`, `-6K`, `24K (100%)`…), abreviar números, tamaño de texto.
- **Barras de acción estilo retail**: marco redondeado oscuro, hueco vacío, resaltado/pulsado/marcado, textos, arte clásico oculto. Barras inferiores/derechas con orientación, filas/columnas y separación.
- **Chat**: caja de texto debajo / encima / libre (arrastrable), skin pulida, ancho y fuente.
- **Quick Keybind Mode**.
- Revertir cambios / Guardar (con aviso de cambios sin guardar).

## Limitaciones
- Los frames seguros (unit frames, barras) no se pueden mover en combate (límite de Blizzard); los cambios pendientes se aplican al salir de combate.
- "Restablecer" devuelve la posición original, pero un frame gestionado por Blizzard queda sin gestionar hasta `/reload`.
- Desactivar el estilo retail del todo requiere `/reload`.
- No existen en 3.3.5 y por eso no se incluyen: Cooldown Manager, Raid Frames, Boss Warnings, Personal Resource Display, etc.
- No se ha podido probar dentro del juego en esta sesión: revisa errores con `/console scriptErrors 1`.
