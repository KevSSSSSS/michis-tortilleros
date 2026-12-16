extends Node3D
## Escena principal: cuenta los amasados y los convierte en tortillas.

const AMASADOS_POR_TORTILLA := 4
const MAX_TORTILLAS_VISIBLES := 20
const GROSOR_TORTILLA := 0.022
const RADIO_PILA := 0.22
const DESVIO_MAX := 0.03

@export var escena_tortilla: PackedScene

var tortillas := 0
var _amasados := 0

@onready var _michi: Michi = $Michi
@onready var _pila: Node3D = $Plato/Pila
@onready var _jugador: Jugador = $Jugador
@onready var _contador: Label = %Contador
@onready var _progreso: ProgressBar = %Progreso


func _ready() -> void:
	_progreso.max_value = AMASADOS_POR_TORTILLA
	_michi.amasado.connect(_al_amasar)
	_jugador.aviso_cambiado.connect(%Aviso.set_text)
	_jugador.activo_cambiado.connect(_al_activar)
	_actualizar_interfaz()


func _al_activar(activo: bool) -> void:
	%Pausa.visible = not activo
	%Mira.visible = activo


func _al_amasar() -> void:
	_amasados += 1
	if _amasados >= AMASADOS_POR_TORTILLA:
		_amasados = 0
		tortillas += 1
		_lanzar_tortilla()
	_actualizar_interfaz()


## La tortilla sale de la masa y cae por física sobre la pila del plato.
func _lanzar_tortilla() -> void:
	# Con la pila llena se quita la de abajo y las demás bajan un lugar.
	if _pila.get_child_count() >= MAX_TORTILLAS_VISIBLES:
		_pila.get_child(0).free()
		var lugar := 0
		for otra: Tortilla in _pila.get_children():
			if not otra.freeze:
				otra.sleeping = false # Todavía tiene física: cae sola.
				continue
			var desvio := Vector2(otra.position.x, otra.position.z)
			if desvio.length() < RADIO_PILA:
				desvio = desvio.limit_length(DESVIO_MAX)
				otra.position = Vector3(desvio.x, lugar * GROSOR_TORTILLA, desvio.y)
				lugar += 1
	var tortilla: Tortilla = escena_tortilla.instantiate()
	_pila.add_child(tortilla)
	var origen: Vector3 = _michi.get_node("Masa").global_position + Vector3.UP * 0.2
	var destino := _pila.global_position + Vector3(randf_range(-0.012, 0.012), 0.0, randf_range(-0.012, 0.012))
	destino.y += _pila.get_child_count() * GROSOR_TORTILLA
	# Entre más lejos está el michi, más alto y largo es el vuelo.
	tortilla.lanzar(origen, destino, clampf(0.4 + origen.distance_to(destino) * 0.14, 0.5, 1.0))


func _actualizar_interfaz() -> void:
	_contador.text = "%d %s" % [tortillas, "tortilla" if tortillas == 1 else "tortillas"]
	_progreso.value = _amasados
