class_name Resorte
extends RefCounted
## Resorte amortiguado para dar peso y rebote a cualquier valor.

var valor := Vector3.ZERO
var velocidad := Vector3.ZERO
var meta := Vector3.ZERO
var _rigidez: float
var _freno: float


## `frecuencia` en rebotes por segundo; `amortiguacion` 1 no rebota, 0 no se detiene.
func _init(frecuencia: float, amortiguacion: float) -> void:
	var w := TAU * frecuencia
	_rigidez = w * w
	_freno = 2.0 * amortiguacion * w


func avanzar(delta: float) -> Vector3:
	var pasos := ceili(delta * 240.0)
	var dt := minf(delta, 0.1) / maxi(pasos, 1)
	for i in pasos:
		velocidad += ((meta - valor) * _rigidez - velocidad * _freno) * dt
		valor += velocidad * dt
	return valor


func empujar(impulso: Vector3) -> void:
	velocidad += impulso
