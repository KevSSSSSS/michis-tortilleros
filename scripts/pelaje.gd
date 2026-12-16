@tool
class_name Pelaje
extends MeshInstance3D
## Dibuja el pelo: repite la malla en varias capas con un solo MultiMesh.

const CAPAS := 14


func _ready() -> void:
	var capas := MultiMesh.new()
	capas.transform_format = MultiMesh.TRANSFORM_3D
	capas.mesh = mesh
	capas.instance_count = CAPAS
	for i in CAPAS:
		capas.set_instance_transform(i, Transform3D.IDENTITY)
	var pelo := MultiMeshInstance3D.new()
	pelo.multimesh = capas
	pelo.material_override = material_override
	pelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pelo, false, Node.INTERNAL_MODE_FRONT)
