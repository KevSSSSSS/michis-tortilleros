class_name Michi
extends Node3D
## Un michi que amasa la bola de masa que tiene enfrente cuando le haces clic.

signal amasado

const BAJADA_PATA := 0.16

@onready var _cuerpo: Node3D = $Cuerpo
@onready var _cola: Node3D = $Cuerpo/Cola
@onready var _patas: Array[Node3D] = [$PataIzq, $PataDer]
@onready var _masa: Node3D = $Masa
@onready var _sonido: AudioStreamPlayer = $Sonido

var _turno := 0
var _tiempo := 0.0
var _altura_patas := 0.0
var _tween: Tween


func _ready() -> void:
	_altura_patas = _patas[0].position.y
	_sonido.stream = _crear_sonido_masa()
	$AreaClic.input_event.connect(_al_tocar)
	$AreaClic.mouse_entered.connect(Input.set_default_cursor_shape.bind(Input.CURSOR_POINTING_HAND))
	$AreaClic.mouse_exited.connect(Input.set_default_cursor_shape.bind(Input.CURSOR_ARROW))


func _process(delta: float) -> void:
	_tiempo += delta
	_cola.rotation.z = sin(_tiempo * 2.0) * 0.25


func amasar() -> void:
	var pata := _patas[_turno]
	var lado := -1.0 if _turno == 0 else 1.0
	_turno = 1 - _turno

	# Con clics muy rápidos se corta la animación anterior y todo vuelve a su lugar.
	if _tween:
		_tween.kill()
	for p in _patas:
		p.position.y = _altura_patas

	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(pata, "position:y", _altura_patas - BAJADA_PATA, 0.07)
	_tween.tween_property(_masa, "scale", Vector3(1.18, 0.7, 1.18), 0.07)
	_tween.tween_property(_masa, "rotation:z", -lado * 0.12, 0.07)
	_tween.tween_property(_cuerpo, "scale", Vector3(1.04, 0.95, 1.04), 0.07)
	_tween.tween_property(_cuerpo, "rotation:z", -lado * 0.06, 0.07)

	_tween.chain().tween_property(pata, "position:y", _altura_patas, 0.14)
	_tween.tween_property(_masa, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_masa, "rotation:z", 0.0, 0.2)
	_tween.tween_property(_cuerpo, "scale", Vector3.ONE, 0.2)
	_tween.tween_property(_cuerpo, "rotation:z", 0.0, 0.2)

	_sonido.pitch_scale = randf_range(0.85, 1.15)
	_sonido.play()
	amasado.emit()


func _al_tocar(_camara: Node, evento: InputEvent, _pos: Vector3, _normal: Vector3, _forma: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		amasar()


## Sonido provisional de masa (ruido grave y suave) hasta tener grabaciones reales.
func _crear_sonido_masa() -> AudioStreamWAV:
	var frecuencia := 22050
	var muestras := int(frecuencia * 0.16)
	var datos := PackedByteArray()
	datos.resize(muestras * 2)
	var suave := 0.0
	for i in muestras:
		var t := float(i) / muestras
		suave = lerpf(suave, randf_range(-1.0, 1.0), lerpf(0.12, 0.03, t))
		var volumen := sin(PI * sqrt(t))
		datos.encode_s16(i * 2, int(clampf(suave * volumen * 2.0, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = frecuencia
	wav.data = datos
	return wav
