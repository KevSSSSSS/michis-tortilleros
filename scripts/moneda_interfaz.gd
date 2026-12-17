class_name MonedaInterfaz
extends SubViewportContainer
## La moneda 3D que gira en el marcador y en la tienda.

var _salto := Resorte.new(4.0, 0.35)

@onready var _malla: Node3D = $Estudio/Moneda


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_malla.rotation.y += delta * 2.2
	_malla.scale = Vector3.ONE * clampf(1.0 + _salto.avanzar(delta).y, 0.7, 1.35)


func saltar() -> void:
	_salto.empujar(Vector3(0.0, 6.0, 0.0))
