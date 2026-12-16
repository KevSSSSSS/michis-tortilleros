# Michis Tortilleros

Juego incremental en 3D: los gatos amasan, tú vendes las tortillas.

- Motor: Godot 4.8 (GDScript)
- Escena principal: `escenas/principal.tscn`
- Para jugar: abre `project.godot` en Godot y presiona F5.

## Controles

| Tecla | Acción |
| --- | --- |
| WASD | Caminar (Shift para correr) |
| Clic | Amasar, dar de comer a un michi dormido (mantenerlo), quitar el ovillo, atrapar la tortilla dorada |
| E o clic derecho | Cargar o colocar al michi, tomar y entregar tortillas, abrir la puerta |
| Tab | Tienda |
| Rueda, Q y R | Girar al michi antes de colocarlo |
| Esc | Soltar el cursor |

## Cómo funciona

- Los michis amasan solos, pero solo en mesas. Cada 4 amasados sale una tortilla al plato.
- Las tortillas se llevan del plato al contenedor de afuera, donde te pagan.
- Al entregar brotan monedas que rebotan y vuelan hacia ti.
- Cada color de michi tiene su precio y su habilidad:

| Michi | Habilidad |
| --- | --- |
| Naranja | Carrera loca: cada 25 segundos amasa x4 por un rato |
| Gris | Apura a los demás michis |
| Siamés | Cada 8 amasados aplasta varias tortillas de golpe |
| Negro | Más tortillas doradas y con mejor premio |
| Blanco | Las tortillas se venden más caras |

- **Callejeros:** en el callejón del patio duermen 40 michis. Mantén clic con tortillas en las manos para despertarlos: se quedan amasando ahí y su montón crece. Cada tortilla sirve para vender o para despertar a otro.
- **Zonas:** el mercado (80 michis) y la fábrica (120) se abren pagando en su reja. Sus tortillas valen por 5 y por 30. Despertar a toda una zona sube el precio de todo x1.5.
- **Montañas:** las tortillas que no vendes se apilan de verdad y pueden inundar la cocina.

- **Modo ronroneo:** al llenar de clics a un michi, trabaja x3 por 8 segundos.
- **Tortilla dorada:** aparece más o menos cada minuto y da un premio si la atrapas.
- **Ovillo:** con 2 michis o más, a veces uno se distrae hasta que le quitas el ovillo.
- **La Siesta:** reinicia la ronda a cambio de bigotes dorados, que suben las ganancias para siempre.

Los precios están en `datos/razas/` (michis), `datos/zonas/` (callejeros y rejas) y `datos/mejoras/` (lo demás) y se editan desde el inspector. Las demás reglas están en `scripts/partida.gd`.
La partida se guarda sola en `user://partida.json` (en Windows, `%APPDATA%/Godot/app_userdata/Michis Tortilleros`). Para empezar de cero, borra ese archivo.

## Herramientas

Las mallas del michi y los sonidos se generan con Python y numpy. Para cambiarlos, edita el script y vuelve a correrlo:

- `python herramientas/modelar_michi.py` crea `modelos/`
- `python herramientas/sintetizar_audio.py` crea `audio/`
- `python herramientas/dibujar_iconos.py` crea los iconos planos de `iconos/`
- `godot --path . --script herramientas/renderizar_iconos.gd` retrata michis, moneda y mesas para `iconos/`
- `godot --headless --path . --script herramientas/simular_partida.gd -- --partida=user://simulacion.json` juega tres rondas con las fórmulas reales, para revisar el balance
