extends Node3D
## Escena principal: cuenta los amasados y los convierte en tortillas.

const AMASADOS_POR_TORTILLA := 4
const MAX_TORTILLAS_VISIBLES := 20
const GROSOR_TORTILLA := 0.045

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


## La tortilla sale de la masa y salta a la pila del plato.
func _lanzar_tortilla() -> void:
	var lugar := _pila.get_child_count()
	if lugar >= MAX_TORTILLAS_VISIBLES:
		return
	var tortilla: Node3D = escena_tortilla.instantiate()
	_pila.add_child(tortilla)
	tortilla.rotation.y = randf() * TAU
	var inicio := _pila.to_local(_michi.get_node("Masa").global_position)
	var destino := Vector3(randf_range(-0.03, 0.03), lugar * GROSOR_TORTILLA, randf_range(-0.03, 0.03))
	var volar := func(t: float) -> void:
		tortilla.position = inicio.lerp(destino, t) + Vector3.UP * sin(t * PI) * 0.9
		tortilla.scale = Vector3.ONE * lerpf(0.3, 1.0, t)
	volar.call(0.0)
	tortilla.create_tween().tween_method(volar, 0.0, 1.0, 0.45)


func _actualizar_interfaz() -> void:
	_contador.text = "%d %s" % [tortillas, "tortilla" if tortillas == 1 else "tortillas"]
	_progreso.value = _amasados
