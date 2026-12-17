class_name Masa
extends Node3D
## Masa blanda: guarda las huellas de las patas y las va borrando despacio.

const MAX_HUELLAS := 10
const MEDIDAS := Vector3(0.60, 0.40, 0.50)
const RECUPERACION := 0.9 ## Qué tan rápido se borra una huella (por segundo).

var _huellas := PackedVector4Array()
var _siguiente := 0
var _ladeo := Resorte.new(3.2, 0.22)
var _aplaste := Resorte.new(4.0, 0.25)

@onready var _material: ShaderMaterial = $Bola.material_override
@onready var _harina: CPUParticles3D = $Harina


func _ready() -> void:
	_huellas.resize(MAX_HUELLAS)
	_huellas.fill(Vector4(0, 0, 0, 0.2))


func _process(delta: float) -> void:
	for i in MAX_HUELLAS:
		_huellas[i].z *= exp(-RECUPERACION * delta)
	var ladeo := _ladeo.avanzar(delta)
	_material.set_shader_parameter("huellas", _huellas)
	_material.set_shader_parameter("ladeo", Vector2(ladeo.x, ladeo.z))
	_material.set_shader_parameter("aplaste", clampf(_aplaste.avanzar(delta).x, -0.25, 0.35))


## Abre una huella nueva y devuelve su número para irla hundiendo.
func nueva_huella(punto: Vector3) -> int:
	var i := _siguiente
	_siguiente = (_siguiente + 1) % MAX_HUELLAS
	_huellas[i] = Vector4(punto.x, punto.z, 0.0, randf_range(0.15, 0.18))
	_ladeo.empujar(Vector3(-signf(punto.x) * 0.9, 0.0, randf_range(0.2, 0.6)))
	_aplaste.empujar(Vector3(2.2, 0.0, 0.0))
	_harina.position = Vector3(punto.x, MEDIDAS.y, punto.z)
	_harina.restart()
	return i


func hundir(huella: int, profundidad: float) -> void:
	_huellas[huella].z = maxf(_huellas[huella].z, profundidad)


## Altura de la superficie sin huellas en un punto local.
func altura(punto: Vector3) -> float:
	var r := Vector2(punto.x / MEDIDAS.x, punto.z / MEDIDAS.z).length_squared()
	return MEDIDAS.y * sqrt(maxf(1.0 - r, 0.0))
