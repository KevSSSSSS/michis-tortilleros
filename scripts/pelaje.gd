@tool
class_name Pelaje
extends MeshInstance3D
## Dibuja el pelo: repite la malla en varias capas con un solo MultiMesh.

const CAPAS := 14

var _capas: MultiMesh


func _ready() -> void:
	_capas = MultiMesh.new()
	_capas.transform_format = MultiMesh.TRANSFORM_3D
	_capas.mesh = mesh
	_capas.instance_count = CAPAS
	for i in CAPAS:
		_capas.set_instance_transform(i, Transform3D.IDENTITY)
	var pelo := MultiMeshInstance3D.new()
	pelo.multimesh = _capas
	pelo.material_override = material_override
	pelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pelo, false, Node.INTERNAL_MODE_FRONT)


## De lejos bastan menos capas y el pelo se ve igual de largo.
func usar_capas(cuantas: int) -> void:
	_capas.visible_instance_count = cuantas
	(material_override as ShaderMaterial).set_shader_parameter("capas", cuantas)
