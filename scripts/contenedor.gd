class_name Contenedor
extends Node3D
## El contenedor de afuera: aquí se entregan las tortillas y te pagan.

signal entregado(pago: float, donde: Vector3)

const MAX_VOLANDO := 12

@onready var _sonido: AudioStreamPlayer3D = $Sonido
@onready var _boca: Marker3D = $Boca


func aviso(jugador: Jugador) -> String:
	if jugador.cargado:
		return "¡Al michi no!"
	if not Partida.lleva_algo():
		return "Trae tortillas para venderlas"
	return "[E] Entregar %s tortillas por %s" % [Numeros.texto(ceilf(Partida.en_manos)), Numeros.dinero(Partida.valor_manos * Partida.precio_tortilla())]


func clic(jugador: Jugador) -> void:
	usar(jugador)


func usar(jugador: Jugador) -> void:
	if jugador.cargado or not Partida.lleva_algo():
		return
	_volar(jugador.lugar_manos(), ceili(minf(Partida.en_manos, MAX_VOLANDO)))
	var pago := Partida.entregar()
	_sonido.play()
	entregado.emit(pago, _boca.global_position)


func _volar(origen: Vector3, cuantas: int) -> void:
	for i in cuantas:
		var tortilla := Tortilla.solo_malla(Partida.tinte_manos())
		add_child(tortilla)
		tortilla.global_position = origen
		var destino := _boca.global_position + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.4, 0.4))
		var mover := func(t: float) -> void:
			tortilla.global_position = origen.lerp(destino, t) + Vector3.UP * sin(t * PI) * 0.45
			tortilla.rotation = Vector3(t * 3.0, t * 5.0 + i, 0.0)
		mover.call(0.0)
		var t := create_tween()
		t.tween_method(mover, 0.0, 1.0, 0.45).set_delay(i * 0.035)
		t.tween_callback(tortilla.queue_free)
