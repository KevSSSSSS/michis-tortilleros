# Michis Tortilleros

Juego incremental en 3D: los gatos amasan, tú vendes las tortillas.

- Motor: Godot 4.8 (GDScript)
- Escena principal: `escenas/principal.tscn`
- Para jugar: abre `project.godot` en Godot y presiona F5.

## Controles

| Tecla | Acción |
| --- | --- |
| WASD | Caminar (Shift para correr) |
| Clic | Amasar, o colocar al michi si lo llevas |
| E o clic derecho | Cargar o colocar al michi |
| Rueda, Q y R | Girar al michi antes de colocarlo |
| Esc | Soltar el cursor |

## Herramientas

Las mallas del michi y los sonidos se generan con Python y numpy. Para cambiarlos, edita el script y vuelve a correrlo:

- `python herramientas/modelar_michi.py` crea `modelos/`
- `python herramientas/sintetizar_audio.py` crea `audio/`
