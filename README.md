# Michis Tortilleros

Juego incremental en 3D: los gatos amasan, tú vendes las tortillas.

- Motor: Godot 4.8 (GDScript)
- Escena principal: `escenas/principal.tscn`
- Para jugar: abre `project.godot` en Godot y presiona F5.

## Controles

| Tecla | Acción |
| --- | --- |
| WASD | Caminar (Shift para correr) |
| Clic | Amasar, quitar el ovillo, atrapar la tortilla dorada |
| E o clic derecho | Cargar o colocar al michi, tomar y entregar tortillas, abrir la puerta |
| Tab | Tienda |
| Rueda, Q y R | Girar al michi antes de colocarlo |
| Esc | Soltar el cursor |

## Cómo funciona

- Los michis amasan solos, pero solo en mesas. Cada 4 amasados sale una tortilla al plato.
- Las tortillas se llevan del plato al contenedor de afuera, donde te pagan.
- **Modo ronroneo:** al llenar de clics a un michi, trabaja x3 por 8 segundos.
- **Tortilla dorada:** aparece cada 35 a 60 segundos y da un premio si la atrapas.
- **Ovillo:** con 2 michis o más, a veces uno se distrae hasta que le quitas el ovillo.
- **La Siesta:** reinicia la ronda a cambio de bigotes dorados, que suben las ganancias para siempre.

Los precios de la tienda están en `datos/mejoras/` y se editan desde el inspector. Las demás reglas están en `scripts/partida.gd`.
La partida se guarda sola en `user://partida.json` (en Windows, `%APPDATA%/Godot/app_userdata/Michis Tortilleros`). Para empezar de cero, borra ese archivo.

## Herramientas

Las mallas del michi y los sonidos se generan con Python y numpy. Para cambiarlos, edita el script y vuelve a correrlo:

- `python herramientas/modelar_michi.py` crea `modelos/`
- `python herramientas/sintetizar_audio.py` crea `audio/`
