class_name Artesa
extends Area3D
## Tu propia masa en la barra. Al principio no tienes michis: amasas tú.

signal amasada(donde: Vector3)

const HUNDIDO := 0.17

@onready var _masa: Masa = $Masa
@onready var _sonido: AudioStreamPlayer3D = $Sonido


func aviso(_jugador: Jugador) -> String:
	if Partida.total_michis() == 0:
		return "[Clic] Amasar tú mismo: cada %d amasados sale una tortilla" % Partida.AMASADOS_POR_TORTILLA
	return "[Clic] Amasar tú mismo"


func usar(jugador: Jugador) -> void:
	clic(jugador)


func clic(_jugador: Jugador) -> void:
	var punto := Vector3(randf_range(-0.22, 0.22), 0.0, randf_range(-0.15, 0.2))
	var huella := _masa.nueva_huella(punto)
	var t := create_tween()
	t.tween_method(func(p: float) -> void: _masa.hundir(huella, p), 0.0, HUNDIDO, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_sonido.stream = SonidoMichi.MASA.pick_random()
	_sonido.pitch_scale = randf_range(0.9, 1.1)
	_sonido.play()
	amasada.emit(_masa.global_position + Vector3.UP * 0.12)
