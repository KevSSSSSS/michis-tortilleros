class_name Puerta
extends Node3D
## Puerta con bisagra: se abre hacia afuera con E o clic.

const ABIERTA := -1.85

var _esta_abierta := false
var _tween: Tween

@onready var _hoja: Node3D = $Hoja
@onready var _forma: CollisionShape3D = $Hoja/Cuerpo/Forma
@onready var _sonido: AudioStreamPlayer3D = $Sonido


func aviso(_jugador: Jugador) -> String:
	return "[E] Cerrar la puerta" if _esta_abierta else "[E] Abrir la puerta"


func clic(jugador: Jugador) -> void:
	usar(jugador)


func usar(_jugador: Jugador) -> void:
	_esta_abierta = not _esta_abierta
	_sonido.pitch_scale = 1.0 if _esta_abierta else 0.88
	_sonido.play()
	if _tween:
		_tween.kill()
	# Mientras gira no choca, para no empujar a nadie.
	_forma.set_deferred("disabled", true)
	_tween = create_tween()
	_tween.tween_property(_hoja, "rotation:y", ABIERTA if _esta_abierta else 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_forma, "disabled", false, 0.0)
