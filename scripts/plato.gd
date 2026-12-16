class_name Plato
extends Node3D
## El plato donde caen las tortillas. Muestra hasta 20; las demás caen al piso (ver Inundacion).

const MAX_VISIBLES := 20
const GROSOR := 0.022
const DESVIO_MAX := 0.03
const ENTRE_VUELOS := 0.3

@export var escena_tortilla: PackedScene

var _ultimo_vuelo := 0.0

@onready var _pila: Node3D = $Pila


func _ready() -> void:
	# Al cargar una partida la pila aparece ya servida.
	for i in int(minf(Partida.en_plato, MAX_VISIBLES)):
		var tortilla: Tortilla = escena_tortilla.instantiate()
		_pila.add_child(tortilla)
		tortilla.position = Vector3(randf_range(-0.015, 0.015), i * GROSOR, randf_range(-0.015, 0.015))
		tortilla.rotation.y = randf() * TAU
		tortilla.freeze = true


func aviso(jugador: Jugador) -> String:
	if Partida.en_plato < 1.0:
		return "El plato está vacío"
	if jugador.cargado:
		return "Suelta al michi para tomar tortillas"
	if Partida.en_manos >= Partida.capacidad():
		return "Ya no te caben más: llévalas al contenedor"
	return "[E] Tomar tortillas (%s)" % Numeros.texto(Partida.en_plato)


func usar(jugador: Jugador) -> void:
	if jugador.cargado or Partida.tomar_de(Partida.COCINA) <= 0.0:
		return
	jugador.sonar_tortilla()
	ajustar()


## Quita de arriba las tortillas visibles que ya no están en el plato.
func ajustar() -> void:
	var visibles := _pila.get_children()
	while visibles.size() > int(Partida.en_plato):
		(visibles.pop_back() as Node).queue_free()


## Una tortilla sale de `origen` y cae por física sobre la pila.
func lanzar_desde(origen: Vector3) -> void:
	# Con mucha producción no hace falta ver volar cada una.
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - _ultimo_vuelo < ENTRE_VUELOS:
		return
	_ultimo_vuelo = ahora
	if _pila.get_child_count() >= MAX_VISIBLES:
		_quitar_de_abajo()
	var tortilla: Tortilla = escena_tortilla.instantiate()
	_pila.add_child(tortilla)
	var destino := _pila.global_position + Vector3(randf_range(-0.012, 0.012), 0.0, randf_range(-0.012, 0.012))
	destino.y += _pila.get_child_count() * GROSOR
	# Entre más lejos está el michi, más alto y largo es el vuelo.
	tortilla.lanzar(origen, destino, clampf(0.4 + origen.distance_to(destino) * 0.14, 0.5, 1.0))


## Con la pila llena sale la de abajo y las demás bajan un lugar.
func _quitar_de_abajo() -> void:
	_pila.get_child(0).free()
	var lugar := 0
	for otra: Tortilla in _pila.get_children():
		if not otra.freeze:
			otra.sleeping = false # Todavía tiene física: cae sola.
			continue
		var desvio := Vector2(otra.position.x, otra.position.z).limit_length(DESVIO_MAX)
		otra.transform = Transform3D(Basis(Vector3.UP, otra.rotation.y), Vector3(desvio.x, lugar * GROSOR, desvio.y))
		lugar += 1
