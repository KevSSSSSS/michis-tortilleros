class_name TortillaDorada
extends Area3D
## Premio sorpresa: aparece unos segundos y hay que atraparla.

signal atrapada(donde: Vector3)

const DURACION := 14.0

var _tiempo := 0.0


func _process(delta: float) -> void:
	_tiempo += delta
	$Disco.rotation.y = _tiempo * 2.5
	$Disco.position.y = sin(_tiempo * 2.2) * 0.05
	# Aparece creciendo y parpadea antes de irse.
	var tamano := minf(_tiempo * 3.0, 1.0)
	if _tiempo > DURACION - 3.0:
		tamano *= 0.8 + 0.2 * sin(_tiempo * 14.0)
	$Disco.scale = Vector3.ONE * tamano
	if _tiempo > DURACION:
		queue_free()


func aviso(_jugador: Jugador) -> String:
	return "[Clic] ¡Tortilla dorada!"


func clic(jugador: Jugador) -> void:
	usar(jugador)


func usar(_jugador: Jugador) -> void:
	atrapada.emit(global_position)
	queue_free()
