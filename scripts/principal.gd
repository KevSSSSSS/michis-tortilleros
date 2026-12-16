extends Node3D
## Escena principal: cuenta los amasados y los convierte en tortillas.

const AMASADOS_POR_TORTILLA := 4
const MAX_TORTILLAS_VISIBLES := 20
const GROSOR_TORTILLA := 0.036

@export var escena_tortilla: PackedScene

var tortillas := 0
var _amasados := 0

@onready var _michi: Michi = $Michi
@onready var _pila: Node3D = $Plato/Pila
@onready var _contador: Label = %Contador
@onready var _progreso: ProgressBar = %Progreso


func _ready() -> void:
	_progreso.max_value = AMASADOS_POR_TORTILLA
	_michi.amasado.connect(_al_amasar)
	_actualizar_interfaz()


func _al_amasar() -> void:
	_amasados += 1
	if _amasados >= AMASADOS_POR_TORTILLA:
		_amasados = 0
		tortillas += 1
		_lanzar_tortilla()
	_actualizar_interfaz()


## La tortilla sale de la masa y cae por física sobre la pila del plato.
func _lanzar_tortilla() -> void:
	# Con la pila llena se quita la de abajo y las demás se acomodan solas.
	if _pila.get_child_count() >= MAX_TORTILLAS_VISIBLES:
		_pila.get_child(0).free()
		for otra: Tortilla in _pila.get_children():
			otra.sleeping = false
	var tortilla: Tortilla = escena_tortilla.instantiate()
	_pila.add_child(tortilla)
	var origen: Vector3 = _michi.get_node("Masa").global_position + Vector3.UP * 0.45
	var destino := _pila.global_position + Vector3(randf_range(-0.03, 0.03), 0.0, randf_range(-0.03, 0.03))
	destino.y += _pila.get_child_count() * GROSOR_TORTILLA
	tortilla.lanzar(origen, destino, 0.6)


func _actualizar_interfaz() -> void:
	_contador.text = "%d %s" % [tortillas, "tortilla" if tortillas == 1 else "tortillas"]
	_progreso.value = _amasados
