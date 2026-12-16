class_name Tortilla
extends RigidBody3D
## Tortilla con física: vuela, cae sobre la pila y se dobla al aterrizar.

const SONIDOS: Array[AudioStream] = [
	preload("res://audio/tortilla_1.wav"), preload("res://audio/tortilla_2.wav"),
	preload("res://audio/tortilla_3.wav"), preload("res://audio/tortilla_4.wav"),
]
const REPOSO := 0.7 ## Segundos tras el primer contacto para quedarse quieta.
const MALLA := preload("res://modelos/tortilla.obj")
const SHADER := preload("res://shaders/tortilla.gdshader")
const LIMITE_ABAJO := -3.0
const TAMANO := Vector3(0.47, 0.65, 0.47)

static var _material: ShaderMaterial

var _flexion := Resorte.new(5.0, 0.16)
var _rapidez := 0.0

@onready var _disco: MeshInstance3D = $Disco
@onready var _forma: CollisionShape3D = $Forma
@onready var _sonido: AudioStreamPlayer3D = $Sonido


## Una tortilla sin física, para adornos y animaciones.
static func solo_malla(tinte := Vector3.ONE) -> MeshInstance3D:
	var disco := MeshInstance3D.new()
	disco.mesh = MALLA
	disco.material_override = _material_comun()
	disco.scale = TAMANO
	disco.set_instance_shader_parameter("semilla", randf() * TAU)
	disco.set_instance_shader_parameter("tinte", tinte)
	return disco


static func _material_comun() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


func _ready() -> void:
	_disco.set_instance_shader_parameter("semilla", randf() * TAU)
	body_entered.connect(_al_chocar)


## Sale de `origen` y cae en `destino` después de `tiempo` segundos.
func lanzar(origen: Vector3, destino: Vector3, tiempo: float) -> void:
	global_position = origen
	var gravedad: Vector3 = get_gravity()
	if gravedad.is_zero_approx():
		gravedad = Vector3.DOWN * float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	linear_velocity = (destino - origen) / tiempo - gravedad * tiempo * 0.5
	angular_velocity = Vector3(randf_range(-0.5, 0.5), randf_range(3.0, 7.0), randf_range(-0.5, 0.5))
	# Crece al salir de la masa y todavía no choca con ella.
	_forma.disabled = true
	_disco.scale = TAMANO * 0.25
	var t := create_tween()
	t.tween_property(_disco, "scale", TAMANO, tiempo * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_forma, "disabled", false, 0.0)


func _physics_process(_delta: float) -> void:
	_rapidez = linear_velocity.length()
	if global_position.y < LIMITE_ABAJO:
		queue_free()


func _process(delta: float) -> void:
	# En el aire la orilla se arrastra; al caer, el resorte la hace vibrar.
	_flexion.meta.y = clampf(-linear_velocity.y * 0.02, -0.05, 0.07)
	_disco.set_instance_shader_parameter("flexion", clampf(_flexion.avanzar(delta).y, -0.06, 0.12))


func _al_chocar(_cuerpo: Node) -> void:
	# Recién hecha se pega un poco a lo que toca; así la pila no se desliza.
	if linear_damp == 0.0:
		linear_damp = 7.0
		linear_velocity *= Vector3(0.15, 1.0, 0.15)
		angular_damp = 10.0
		get_tree().create_timer(REPOSO).timeout.connect(set_freeze_enabled.bind(true))
	if _rapidez < 0.6:
		return
	_flexion.empujar(Vector3.DOWN * minf(_rapidez, 4.0) * 0.5)
	_sonido.volume_db = lerpf(-20.0, -7.0, clampf(_rapidez / 4.0, 0.0, 1.0))
	_sonido.pitch_scale = randf_range(0.93, 1.07)
	_sonido.stream = SONIDOS.pick_random()
	_sonido.play()
