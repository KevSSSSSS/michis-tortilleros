class_name Jugador
extends CharacterBody3D
## Jugador en primera persona: camina, hace amasar al michi y lo lleva de un lado a otro.

signal aviso_cambiado(texto: String)
signal activo_cambiado(activo: bool)

const CAPA_MUNDO := 1
const CAPA_JUGADOR := 2
const CAPA_TOCABLE := 4
const CAPA_TORTILLAS := 8

const CAMINAR := 2.4
const CORRER := 4.2
const ACELERACION := 14.0
const ALCANCE := 2.8
const ALTURA_OJOS := 1.6
const INCLINACION_MAX := 1.45
const PASO_GIRO := PI / 8.0
## Dónde queda el michi respecto a la cámara cuando lo cargas.
const EN_BRAZOS := Vector3(0.36, -1.0, -0.95)
## Espacio que ocupan el michi y su masa, en medidas del michi.
const ESPACIO := Vector3(0.95, 1.55, 1.95)
const CENTRO_ESPACIO := 0.5

@export_range(0.0005, 0.01, 0.0001) var sensibilidad := 0.0022

var activo := false
var cargado: Michi = null

var _apuntado: Michi = null
var _aviso := ""
var _giro := 0.0
var _lugar := Transform3D.IDENTITY
var _lugar_valido := false
var _paso := 0.0
var _vaiven := Resorte.new(1.6, 0.25)

@onready var _camara: Camera3D = $Camara
@onready var _guia: Node3D = $Guia
@onready var _material_guia: StandardMaterial3D = $Guia/Michi.material_override


func _ready() -> void:
	_guia.top_level = true
	_guia.hide()
	activar.call_deferred(get_window().has_focus())


## Entra o sale del juego; al salir se libera el cursor.
func activar(si: bool) -> void:
	activo = si
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if si else Input.MOUSE_MODE_VISIBLE
	activo_cambiado.emit(si)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and activo:
		activar(false)


func _unhandled_input(evento: InputEvent) -> void:
	if not activo:
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			activar(true)
		return
	if evento is InputEventMouseMotion:
		rotate_y(-evento.relative.x * sensibilidad)
		_camara.rotation.x = clampf(_camara.rotation.x - evento.relative.y * sensibilidad, -INCLINACION_MAX, INCLINACION_MAX)
	elif evento.is_action_pressed(&"ui_cancel"):
		activar(false)
	elif evento.is_action_pressed(&"amasar"):
		if cargado:
			_colocar()
		elif _apuntado:
			_apuntado.amasar()
	elif evento.is_action_pressed(&"tomar"):
		if cargado:
			_colocar()
		elif _apuntado:
			_tomar(_apuntado)
	elif cargado and evento.is_action_pressed(&"girar_izquierda"):
		_giro += PASO_GIRO
	elif cargado and evento.is_action_pressed(&"girar_derecha"):
		_giro -= PASO_GIRO


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector(&"izquierda", &"derecha", &"adelante", &"atras") if activo else Vector2.ZERO
	var rapidez := CORRER if Input.is_action_pressed(&"correr") else CAMINAR
	var meta := global_basis * Vector3(entrada.x, 0.0, entrada.y) * rapidez
	var suave := 1.0 - exp(-ACELERACION * delta)
	velocity.x = lerpf(velocity.x, meta.x, suave)
	velocity.z = lerpf(velocity.z, meta.z, suave)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

	_apuntado = null if cargado else _buscar_michi()
	if cargado:
		_buscar_lugar()
	_actualizar_aviso()


func _process(delta: float) -> void:
	# Balanceo suave de la cabeza al caminar.
	var rapidez := Vector2(velocity.x, velocity.z).length()
	_paso += rapidez * delta * 4.2
	_camara.position.y = ALTURA_OJOS + sin(_paso) * 0.012 * minf(rapidez, 3.0)
	if cargado:
		_llevar(delta)


func _buscar_michi() -> Michi:
	var golpe := _rayo(CAPA_MUNDO | CAPA_TOCABLE, true)
	return null if golpe.is_empty() else (golpe.collider as Node).get_parent() as Michi


func _tomar(michi: Michi) -> void:
	cargado = michi
	_giro = 0.0
	_lugar_valido = false
	michi.cargar()


func _colocar() -> void:
	if not _lugar_valido:
		return
	cargado.colocar(_lugar)
	cargado = null
	_guia.hide()


## El michi sigue a la cámara con retraso y se columpia, siempre viendo hacia ti.
func _llevar(delta: float) -> void:
	var plano := Basis(Vector3.UP, global_rotation.y)
	var meta := _camara.global_position + plano * EN_BRAZOS
	var antes := cargado.global_position
	var pos := antes.lerp(meta, 1.0 - exp(-14.0 * delta))
	var jalon := plano.inverse() * (pos - antes) / maxf(delta, 0.001)
	_vaiven.meta = Vector3(clampf(jalon.z * 0.10, -0.4, 0.4), 0.0, clampf(jalon.x * 0.10, -0.4, 0.4))
	var columpio := _vaiven.avanzar(delta)
	var rumbo := lerp_angle(cargado.global_rotation.y, global_rotation.y - 0.35, 1.0 - exp(-10.0 * delta))
	var base := Basis(Vector3.UP, rumbo) * Basis.from_euler(columpio)
	cargado.global_transform = Transform3D(base.scaled(Vector3.ONE * cargado.escala), pos)


## Busca dónde cabe el michi con su masa cerca de donde miras.
func _buscar_lugar() -> void:
	_lugar_valido = false
	var golpe := _rayo(CAPA_MUNDO, false)
	_guia.visible = not golpe.is_empty() and golpe.normal.y > 0.95
	if not _guia.visible:
		return
	var hacia_mi: Vector3 = global_position - golpe.position
	var escala := cargado.escala
	var rumbo := atan2(hacia_mi.x, hacia_mi.z) + _giro
	var alejar := Vector3(-hacia_mi.x, 0.0, -hacia_mi.z).normalized()
	_lugar = _lugar_en(golpe.position, rumbo, escala)
	# Si no cabe de frente prueba de lado, y en las orillas lo recorre un poco.
	for vuelta: float in [0.0, PI * 0.5, -PI * 0.5]:
		for recorre: float in [0.0, 0.1, 0.2, 0.3, -0.1, -0.2]:
			var prueba := _lugar_en(golpe.position + alejar * recorre, rumbo + vuelta, escala)
			if _cabe(prueba, escala):
				_lugar = prueba
				_lugar_valido = true
				break
		if _lugar_valido:
			break
	_guia.global_transform = _lugar
	_material_guia.albedo_color = Color(0.45, 0.9, 0.4, 0.55) if _lugar_valido else Color(0.95, 0.3, 0.2, 0.5)


## Posición del michi para que él y su masa queden centrados en `punto`.
func _lugar_en(punto: Vector3, rumbo: float, escala: float) -> Transform3D:
	var base := Basis(Vector3.UP, rumbo)
	return Transform3D(base.scaled(Vector3.ONE * escala), punto - base.z * CENTRO_ESPACIO * escala)


func _cabe(lugar: Transform3D, escala: float) -> bool:
	var espacio := get_world_3d().direct_space_state
	# Las cuatro esquinas necesitan apoyo a la misma altura.
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.4, 1.4]:
			var punto := lugar * Vector3(x, 0.0, z)
			var rayo := PhysicsRayQueryParameters3D.create(punto + Vector3.UP * 0.02, punto + Vector3.DOWN * 0.02, CAPA_MUNDO)
			rayo.hit_from_inside = true
			var apoyo := espacio.intersect_ray(rayo)
			if apoyo.is_empty() or apoyo.normal.y < 0.95:
				return false
	var caja := BoxShape3D.new()
	caja.size = ESPACIO * escala
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = caja
	var centro := lugar * Vector3(0.0, ESPACIO.y * 0.5, CENTRO_ESPACIO) + Vector3.UP * 0.025
	consulta.transform = Transform3D(lugar.basis.orthonormalized(), centro)
	consulta.collision_mask = CAPA_MUNDO | CAPA_JUGADOR | CAPA_TORTILLAS
	return espacio.intersect_shape(consulta, 1).is_empty()


func _rayo(mascara: int, areas: bool) -> Dictionary:
	var desde := _camara.global_position
	var rayo := PhysicsRayQueryParameters3D.create(desde, desde - _camara.global_basis.z * ALCANCE, mascara)
	rayo.collide_with_areas = areas
	return get_world_3d().direct_space_state.intersect_ray(rayo)


func _actualizar_aviso() -> void:
	var texto := ""
	if cargado:
		texto = "[E] Colocar   ·   [Rueda] Girar" if _lugar_valido else "Busca un lugar plano y libre"
	elif _apuntado:
		texto = "[Clic] Amasar   ·   [E] Cargar al michi"
	if texto != _aviso:
		_aviso = texto
		aviso_cambiado.emit(texto)
