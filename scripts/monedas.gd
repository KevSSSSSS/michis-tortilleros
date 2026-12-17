class_name Monedas
extends Node3D
## Fuente de monedas: brotan, rebotan en el piso y vuelan hacia el jugador.

signal cobrada(valor: float)

const MALLA := preload("res://modelos/moneda.obj")
const ORO := preload("res://datos/oro.tres")
const MIN_MONEDAS := 4
const MAX_MONEDAS := 28
const RADIO := 0.1
const GRAVEDAD := 11.0
const ENTRE_BROTES := 0.028
const EN_EL_AIRE := 1.05 ## Segundos antes de volar al jugador.
const VUELO := 0.38

@export var jugador: Jugador

var _monedas: Array[Moneda] = []
var _racha := 0
var _ultimo_cobro := 0.0

@onready var _rebote: AudioStreamPlayer3D = $Rebote
@onready var _cobro: AudioStreamPlayer = $Cobro


class Moneda:
	var malla: MeshInstance3D
	var velocidad: Vector3
	var giro: Vector3
	var edad: float ## Negativa mientras espera su turno para brotar.
	var iman := -1.0 ## Avance del vuelo al jugador, de 0 a 1.
	var desde: Vector3
	var valor: float


## Reparte `pago` entre varias monedas; entre más dinero, más brotan.
func brotar(origen: Vector3, pago: float) -> void:
	var cuantas := clampi(int(MIN_MONEDAS + 4.0 * log(maxf(pago, 1.0))), MIN_MONEDAS, MAX_MONEDAS)
	var al_jugador := jugador.global_position - origen
	al_jugador.y = 0.0
	for i in cuantas:
		var m := Moneda.new()
		m.malla = MeshInstance3D.new()
		m.malla.mesh = MALLA
		m.malla.material_override = ORO
		m.malla.hide()
		add_child(m.malla)
		m.malla.global_position = origen + Vector3(randf_range(-0.15, 0.15), 0.1, randf_range(-0.25, 0.25))
		m.malla.rotation = Vector3(randf(), randf(), randf()) * TAU
		var lado := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * 1.1
		m.velocidad = al_jugador.limit_length(1.2) * randf_range(0.6, 1.4) + lado + Vector3.UP * randf_range(3.2, 4.9)
		m.giro = Vector3(randf_range(-14.0, 14.0), randf_range(-9.0, 9.0), 0.0)
		m.edad = -i * ENTRE_BROTES
		m.valor = pago / cuantas
		_monedas.append(m)


func _physics_process(delta: float) -> void:
	_ultimo_cobro += delta
	if _monedas.is_empty():
		return
	var meta := jugador.lugar_manos()
	for m: Moneda in _monedas.duplicate():
		m.edad += delta
		if m.edad < 0.0:
			continue
		m.malla.show()
		m.malla.rotation += m.giro * delta
		if m.edad < EN_EL_AIRE:
			_caer(m, delta)
			continue
		if m.iman < 0.0:
			m.iman = 0.0
			m.desde = m.malla.global_position
		m.iman += delta / VUELO
		var t := minf(m.iman, 1.0)
		# Acelera hacia ti y se encoge al llegar.
		m.malla.global_position = m.desde.lerp(meta, t * t) + Vector3.UP * sin(t * PI) * 0.25
		m.malla.scale = Vector3.ONE * lerpf(1.0, 0.45, t * t)
		if t >= 1.0:
			_cobrar(m)


func _caer(m: Moneda, delta: float) -> void:
	m.velocidad.y -= GRAVEDAD * delta
	var antes := m.malla.global_position
	var paso := m.velocidad * delta
	var rayo := PhysicsRayQueryParameters3D.create(antes, antes + paso + m.velocidad.normalized() * RADIO, Jugador.CAPA_MUNDO)
	var golpe := get_world_3d().direct_space_state.intersect_ray(rayo)
	if golpe.is_empty():
		m.malla.global_position = antes + paso
		return
	# Rebota en lo que encuentre: piso, mesas o paredes.
	var fuerza := m.velocidad.length()
	m.malla.global_position = golpe.position + golpe.normal * RADIO
	m.velocidad = m.velocidad.bounce(golpe.normal) * 0.55
	m.giro *= 0.7
	if fuerza > 1.2:
		_rebote.global_position = golpe.position
		_rebote.pitch_scale = randf_range(0.85, 1.25)
		_rebote.play()


## Cada moneda seguida suena un poco más aguda que la anterior.
func _cobrar(m: Moneda) -> void:
	_racha = _racha + 1 if _ultimo_cobro < 0.3 else 0
	_ultimo_cobro = 0.0
	_cobro.pitch_scale = pow(2.0, mini(_racha, 24) / 24.0)
	_cobro.play()
	cobrada.emit(m.valor)
	m.malla.queue_free()
	_monedas.erase(m)
