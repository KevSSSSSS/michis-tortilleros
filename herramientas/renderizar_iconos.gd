extends SceneTree
## Saca los iconos de michis, moneda y mesas de los modelos 3D del juego.
## Uso: godot --path . --script herramientas/renderizar_iconos.gd

const LADO := 256
const SALIDA := "res://iconos/"


func _initialize() -> void:
	for raza in 5:
		var michi: Node3D = load("res://escenas/michi.tscn").instantiate()
		michi.raza = raza
		michi.gusto = 0.0
		await _retratar(michi, "michi_%d" % raza, Vector3(0.25, 1.36, 2.6), Vector3(0.0, 1.25, 0.1), 1.45)
	await _retratar(_moneda(), "moneda", Vector3(0.1, 0.06, 0.6), Vector3.ZERO, 0.235)
	for conjunto: Array in [["mesa", false], ["mantel", true]]:
		var mesa: Node3D = load("res://escenas/mesa.tscn").instantiate()
		mesa.get_node("Mantel").visible = conjunto[1]
		await _retratar(mesa, conjunto[0], Vector3(1.3, 1.9, 2.2), Vector3(0.0, 0.42, 0.0), 1.75)
	quit()


func _moneda() -> Node3D:
	var moneda := MeshInstance3D.new()
	moneda.mesh = load("res://modelos/moneda.obj")
	moneda.material_override = load("res://datos/oro.tres")
	return moneda


func _retratar(que: Node3D, nombre: String, desde: Vector3, hacia: Vector3, alto: float) -> void:
	var estudio: SubViewport = load("res://escenas/estudio.tscn").instantiate()
	estudio.size = Vector2i(LADO, LADO) * 2
	root.add_child(estudio)
	estudio.add_child(que)
	var camara: Camera3D = estudio.get_node("Camara")
	camara.size = alto
	camara.look_at_from_position(desde, hacia)
	# Espera a que se acomoden los resortes del michi y parpadee.
	await create_timer(0.6).timeout
	var imagen := estudio.get_texture().get_image()
	imagen.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	imagen.save_png(SALIDA + nombre + ".png")
	estudio.free()
