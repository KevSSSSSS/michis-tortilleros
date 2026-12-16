class_name Michi
extends Node3D
## Un michi que amasa la masa que tiene enfrente cuando le haces clic.
## Todo el movimiento secundario (cuerpo, cabeza, cola) sale de resortes.

signal amasado

const HOMBRO := Vector3(0.23, 0.66, 0.16)
const CUELLO := Vector3(0.0, 1.22, 0.14)
const LARGO_BRAZO := 0.63
const GROSOR_PATA := 0.075
const HUNDIDO := 0.17
const GUSTO_POR_CLIC := 0.14
const INCLINACION := -0.16

var gusto := 0.0 ## De 0 a 1: qué tan contento está. Sube con clics y baja solo.

var _turno := 0
var _tiempo := 0.0
var _parpadeo := 0.0
var _hasta_parpadeo := 2.0
var _contento := false
var _ojos_felices := 0.0
var _presion: Array[float] = [0.0, 0.0]
var _puntos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _huella: Array[int] = [-1, -1]
var _tweens: Array[Tween] = [null, null]

var _cuerpo_aplaste := Resorte.new(3.4, 0.28)
var _cuerpo_giro := Resorte.new(2.6, 0.35)
var _cabeza_pos := Resorte.new(3.0, 0.30)
var _cabeza_giro := Resorte.new(1.8, 0.55)
var _cola_giro := Resorte.new(1.1, 0.30)

@onready var _cuerpo: Node3D = $Cuerpo
@onready var _cabeza: Node3D = $Cabeza
@onready var _brazos: Array[Node3D] = [$BrazoIzq, $BrazoDer]
@onready var _masa: Masa = $Masa
@onready var _ojo: ShaderMaterial = $Cabeza/OjoIzq.material_override
@onready var _cola: ShaderMaterial = $Cuerpo/Cola.material_override
@onready var _sonido: SonidoMichi = $Sonido


func _ready() -> void:
	for lado in 2:
		_puntos[lado] = _punto_de_pata(lado, false)
	$AreaClic.input_event.connect(_al_tocar)
	$AreaClic.mouse_entered.connect(Input.set_default_cursor_shape.bind(Input.CURSOR_POINTING_HAND))
	$AreaClic.mouse_exited.connect(Input.set_default_cursor_shape.bind(Input.CURSOR_ARROW))


func amasar() -> void:
	var lado := _turno
	_turno = 1 - _turno
	var signo := -1.0 if lado == 0 else 1.0
	gusto = minf(gusto + GUSTO_POR_CLIC, 1.0)

	_puntos[lado] = _punto_de_pata(lado, true)
	_huella[lado] = _masa.nueva_huella(_puntos[lado])
	if _tweens[lado]:
		_tweens[lado].kill()
	var t := create_tween()
	_tweens[lado] = t
	t.tween_method(_presionar.bind(lado), _presion[lado], 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.07)
	t.tween_callback(_sonido.soltar.bind(lado))
	t.tween_method(_presionar.bind(lado), 1.0, 0.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_cuerpo_aplaste.empujar(Vector3(0.0, -1.1, 0.0))
	_cuerpo_giro.empujar(Vector3(0.55, 0.0, -signo * 1.0))
	_cabeza_pos.empujar(Vector3(signo * 0.25, -0.9, 0.35))
	_cabeza_giro.empujar(Vector3(0.9, 0.0, -signo * 1.1))
	_cola_giro.empujar(Vector3(signo * 2.5, 0.0, 1.0))
	_sonido.amasar(lado)
	amasado.emit()


func _process(delta: float) -> void:
	_tiempo += delta
	gusto = move_toward(gusto, 0.0, delta * 0.16)
	_sonido.ronronear(gusto)

	# Cuerpo: respira, se aplasta y se ladea conservando el volumen.
	var respiro := sin(_tiempo * 2.1) * 0.012
	var alto := clampf(1.0 + _cuerpo_aplaste.avanzar(delta).y + respiro, 0.8, 1.2)
	var ancho := 1.0 / sqrt(alto)
	var giro := _cuerpo_giro.avanzar(delta)
	_cuerpo.basis = Basis.from_euler(giro) * Basis.from_scale(Vector3(ancho, alto, ancho))

	# Cabeza: sigue al cuerpo con retraso y mira hacia el cursor.
	var mira := _mirar_cursor()
	_cabeza_giro.meta = Vector3(INCLINACION - mira.y * 0.25 + gusto * 0.10, mira.x * 0.45, sin(_tiempo * 0.7) * 0.04)
	_cabeza.position = _cuerpo.transform * CUELLO + _cabeza_pos.avanzar(delta)
	_cabeza.rotation = _cabeza_giro.avanzar(delta)
	_ojo.set_shader_parameter("mirada", mira * Vector2(0.16, 0.12))
	_ojo.set_shader_parameter("cerrado", _cerrar_ojos(delta))

	# Cola: vaivén lento, más vivo cuando está contento.
	_cola_giro.meta = Vector3(sin(_tiempo * (1.3 + gusto)) * 0.7, 0.0, sin(_tiempo * 0.8) * 0.3)
	var cola := _cola_giro.avanzar(delta)
	_cola.set_shader_parameter("curva", Vector2(cola.x, cola.z))

	for lado in 2:
		_mover_brazo(lado)


func _presionar(cantidad: float, lado: int) -> void:
	_presion[lado] = cantidad
	if _huella[lado] >= 0:
		_masa.hundir(_huella[lado], cantidad * HUNDIDO)


func _punto_de_pata(lado: int, al_azar: bool) -> Vector3:
	var signo := -1.0 if lado == 0 else 1.0
	var punto := Vector3(signo * 0.19, 0.0, -0.10)
	if al_azar:
		punto += Vector3(randf_range(-0.04, 0.06) * signo, 0.0, randf_range(-0.05, 0.09))
	return punto


## El brazo va del hombro a la pata y se estira un poco si hace falta.
func _mover_brazo(lado: int) -> void:
	var signo := -1.0 if lado == 0 else 1.0
	var hombro := _cuerpo.transform * Vector3(HOMBRO.x * signo, HOMBRO.y, HOMBRO.z)
	var punto := _puntos[lado]
	var alto := _masa.altura(punto) + GROSOR_PATA + lerpf(0.05, -HUNDIDO * 0.9, _presion[lado])
	var pata := _masa.position + Vector3(punto.x, alto, punto.z)
	var hacia := pata - hombro
	var z := hacia.normalized()
	var x := Vector3.UP.cross(z).normalized()
	_brazos[lado].transform = Transform3D(Basis(x, z.cross(x), z * (hacia.length() / LARGO_BRAZO)), hombro)


func _cerrar_ojos(delta: float) -> float:
	_hasta_parpadeo -= delta
	if _hasta_parpadeo <= 0.0:
		_hasta_parpadeo = randf_range(2.0, 5.0)
		_parpadeo = 1.0
	_parpadeo = move_toward(_parpadeo, 0.0, delta * 5.0)
	# Cierra de golpe y abre de golpe: a medias parecería enojado.
	_contento = gusto > (0.2 if _contento else 0.5)
	_ojos_felices = move_toward(_ojos_felices, float(_contento), delta * 5.0)
	return maxf(sin(_parpadeo * PI), _ojos_felices)


## Dirección del cursor respecto a la cabeza, de -1 a 1 en cada eje.
func _mirar_cursor() -> Vector2:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return Vector2.ZERO
	var lejos := get_viewport().get_mouse_position() - camara.unproject_position(_cabeza.global_position)
	return (lejos * Vector2(1.0, -1.0) / (get_viewport().get_visible_rect().size.y * 0.5)).limit_length(1.0)


func _al_tocar(_camara: Node, evento: InputEvent, _pos: Vector3, _normal: Vector3, _forma: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		amasar()
