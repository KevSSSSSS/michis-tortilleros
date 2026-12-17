# Michis Tortilleros

Juego incremental en 3D: los gatos amasan, tú vendes las tortillas.

- Motor: Godot 4.8 (GDScript)
- Escena principal: `escenas/principal.tscn`
- Para jugar: abre `project.godot` en Godot y presiona F5.

## Controles

| Tecla | Acción |
| --- | --- |
| WASD | Caminar (Shift para correr) |
| Espacio | Saltar |
| Clic | Amasar, dar de comer a un michi dormido (mantenerlo), quitar el ovillo, atrapar la tortilla dorada |
| F | Ver la ficha del michi que miras (nivel, manía, especialidad y combinaciones) |
| E o clic derecho | Cargar o colocar al michi, tomar y entregar tortillas, abrir la puerta |
| Tab | Tienda |
| Rueda, Q y R | Girar al michi antes de colocarlo |
| Esc | Soltar el cursor |

## Cómo funciona

- **Empiezas solo:** no hay michis. Amasas tú mismo la masa de la barra, vendes las tortillas y con $30 adoptas tu primer michi en la tienda. Las mesas, las habilidades de michi y los callejeros se abren cuando ya tienes uno.
- Los michis amasan solos, pero solo en mesas. Cada 4 amasados sale una tortilla al plato.
- **Equipo chico:** al principio solo trabajan 3 michis; con mesas, hasta 8. Puedes tener más, pero hay que elegir quién trabaja.
- **Cada michi es único:** tiene nombre, nivel (sube amasando), una manía y, desde el nivel 3, una especialidad (amasador, volteador o vendedor). Su ficha se abre con F.
- **Vecinos:** los michis a menos de 1.3 m trabajan juntos y se combinan: naranja con naranja arma el caos, siamés con negro hace yin y yang, el gris anima a sus vecinos y El Patrón los apura.
- Las tortillas se llevan del plato al carrito de la plaza, donde te pagan.
- Al entregar brotan monedas que rebotan y vuelan hacia ti.
- Cada color de michi tiene su precio y su habilidad:

| Michi | Rareza | Cuántos | Habilidad |
| --- | --- | --- | --- |
| Naranja | Común | 3 | Carrera loca: cada 25 segundos amasa x4 por un rato. Con otro naranja al lado, caos: +30% |
| Gris | Común | 3 | Tranquilo: ni él ni sus vecinos se distraen, y los anima +15% |
| Siamés | Raro | 2 | Cada 8 amasados aplasta varias tortillas de golpe. Junto a un negro: +25% los dos |
| Negro | Épico | 1 | Dormilón: amasa x3 pero se echa siestas. Más tortillas doradas |
| Blanco | Legendario | 1 | El Patrón: sus vecinos amasan +40% |

Que sea raro no lo hace más fuerte: le da una mecánica distinta. El negro y el blanco no se venden, hay que despertarlos.

- **Callejeros:** en el callejón de la plaza duermen 10 michis. Mantén clic con tortillas en las manos para despertarlos y se van a tu cocina. Los raros piden más y se ven marcados desde lejos.
- **Cariño:** si ya tienes todos los de esa raza, el callejero se vuelve cariño: +10% para todos los de su raza. El cariño no se pierde con la siesta.
- **Zonas:** el mercado (14 callejeros, con un legendario) y la fábrica (18) se abren pagando en su reja. Despertar a toda una zona sube el precio de todo x1.5.
- **Montañas:** las tortillas que no vendes se apilan de verdad y pueden inundar la cocina.

- **Modo ronroneo:** al llenar de clics a un michi, trabaja x3 por 8 segundos.
- **Tortilla dorada:** aparece más o menos cada minuto y da un premio si la atrapas.
- **Ovillo:** con 2 michis o más, a veces uno se distrae hasta que le quitas el ovillo.
- **La Siesta:** reinicia la ronda a cambio de bigotes dorados, que suben las ganancias para siempre.

Los precios están en `datos/razas/` (michis), `datos/zonas/` (callejeros y rejas) y `datos/mejoras/` (lo demás) y se editan desde el inspector. Las demás reglas están en `scripts/partida.gd`.
La partida se guarda sola en `user://partida_nueva.json` (en Windows, `%APPDATA%/Godot/app_userdata/Michis Tortilleros`). Para empezar de cero, borra ese archivo. El `partida.json` de antes (la versión que empezaba con un michi regalado) se queda ahí sin tocar.

## Herramientas

Las mallas del michi y los sonidos se generan con Python y numpy. Para cambiarlos, edita el script y vuelve a correrlo:

- `python herramientas/modelar_michi.py` crea `modelos/`
- `python herramientas/sintetizar_audio.py` crea `audio/`
- `python herramientas/dibujar_iconos.py` crea los iconos planos de `iconos/`
- `godot --path . --script herramientas/renderizar_iconos.gd` retrata michis, moneda y mesas para `iconos/`
- `godot --headless --path . --script herramientas/simular_partida.gd -- --partida=user://simulacion.json` juega tres rondas con las fórmulas reales, para revisar el balance (con `SIM_DETALLE=1` muestra el avance cada 5 minutos)

## El pueblo

El taller de tortillas (piso de tablas, barra con horno de piedra, focos colgados) da a una plaza con fuente, bancas, árboles y casitas. Desde la plaza salen el callejón (al norte, sigue hacia el mercado) y la fábrica de ladrillo (al sur). Alrededor hay colinas, un bosque de pinos, el volcán y la luna.
