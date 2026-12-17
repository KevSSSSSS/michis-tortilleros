class_name Jugador
extends CharacterBody3D
## Jugador en primera persona: camina, usa lo que tiene enfrente y carga michis y tortillas.
## Todo lo que se puede usar tiene `aviso(jugador)` y `usar(jugador)`; `clic(jugador)` es opcional.

signal aviso_cambiado(texto: String)
signal activo_cambiado(activo: bool)
signal ficha_pedida(michi: Michi)

const CAPA_MUNDO := 1
const CAPA_JUGADOR := 2
const CAPA_TOCABLE := 4
const CAPA_TORTILLAS := 8

const CAMINAR := 2.4
const CORRER := 4.2
const ACELERACION := 14.0
const SALTO := 4.3 ## Velocidad hacia arriba al saltar: alcanza unos 90 cm.
const ALCANCE := 2.8
const ALTURA_OJOS := 1.6
const INCLINACION_MAX := 1.45
const MAX_EN_MANOS := 10
const RECORRIDOS: Array[float] = [0.0, 0.12, -0.12, 0.24, -0.24]
const PASO_GIRO := PI / 8.0
## Dónde queda el michi respecto a la cámara cuando lo cargas.
const EN_BRAZOS := Vector3(0.36, -1.0, -0.95)
## Espacio que ocupan el michi y su masa, en medidas del michi.
const ESPACIO := Vector3(0.95, 1.55, 1.95)
const CENTRO_ESPACIO := 0.5

@export_range(0.0005, 0.01, 0.0001) var sensibilidad := 0.0022

var activo := false
var cargado: Michi = null

var forma_apuntada := -1 ## Qué forma del cuerpo se mira; así una zona sabe cuál michi es.

var _apuntado: Node = null
var _aviso := ""
var _giro := 0.0
var _lugar := Transform3D.IDENTITY
var _lugar_valido := false
var _lugar_mesa := false
var _cocina_llena := false
var _paso := 0.0
var _vaiven := Resorte.new(1.6, 0.25)

@onready var _camara: Camera3D = $Camara
@onready var _manos: Node3D = $Camara/Manos
@onready var _sonido: AudioStreamPlayer = $Sonido
@onready var _guia: Node3D = $Guia
@onready var _guia_masa: Node3D = $Guia/Masa
@onready var _material_guia: StandardMaterial3D = $Guia/Michi.material_override


func _ready() -> void:
	_guia.top_level = true
	_guia.hide()
	Partida.cambio.connect(_mostrar_manos)
	_mostrar_manos()
	activar.call_deferred(true)


## Entra o sale del juego; al salir se libera el cursor.
func activar(si: bool) -> void:
	si = si and get_window().has_focus() # Sin foco no se atrapa el cursor.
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
		elif _apuntado and _apuntado.has_method(&"clic"):
			_apuntado.clic(self)
	elif evento.is_action_pressed(&"tomar"):
		if cargado and _apuntado is not Puerta:
			_colocar()
		elif _apuntado:
			_apuntado.usar(self)
	elif evento.is_action_pressed(&"ficha") and (cargado or _apuntado is Michi):
		ficha_pedida.emit(cargado if cargado else _apuntado)
	elif cargado and evento.is_action_pressed(&"girar_izquierda"):
		_giro += PASO_GIRO
	elif cargado and evento.is_action_pressed(&"girar_derecha"):
		_giro -= PASO_GIRO


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector(&"izquierda", &"derecha", &"adelante", &"atras") if activo else Vector2.ZERO
	var rapidez := (CORRER if Input.is_action_pressed(&"correr") else CAMINAR) * Partida.velocidad_jugador()
	var meta := global_basis * Vector3(entrada.x, 0.0, entrada.y) * rapidez
	var suave := 1.0 - exp(-ACELERACION * delta)
	velocity.x = lerpf(velocity.x, meta.x, suave)
	velocity.z = lerpf(velocity.z, meta.z, suave)
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif activo and Input.is_action_just_pressed(&"saltar"):
		velocity.y = SALTO
	move_and_slide()

	_apuntado = _buscar_objeto()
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
	elif activo and Input.is_action_pressed(&"amasar") and _apuntado and _apuntado.has_method(&"mantener"):
		_apuntado.mantener(self, delta)


## Lo que se mira puede ser una parte del objeto: sube hasta quien sepa usarse.
func _buscar_objeto() -> Node:
	var golpe := _rayo(CAPA_MUNDO | CAPA_TOCABLE, true)
	var nodo: Node = null if golpe.is_empty() else golpe.collider
	forma_apuntada = golpe.get("shape", -1)
	while nodo and not nodo.has_method(&"usar"):
		nodo = nodo.get_parent()
	return nodo


func manos_ocupadas() -> bool:
	return cargado != null or Partida.lleva_algo()


func lugar_manos() -> Vector3:
	return _manos.global_position


func sonar_tortilla() -> void:
	_sonido.play()


func tomar(michi: Michi) -> void:
	if manos_ocupadas():
		return
	cargado = michi
	_giro = 0.0
	_lugar_valido = false
	michi.cargar()


func _colocar() -> void:
	if not _lugar_valido:
		return
	cargado.colocar(_lugar, _lugar_mesa)
	cargado = null
	_guia.hide()


## Las tortillas que llevas se ven apiladas en tus manos.
func _mostrar_manos() -> void:
	var cuantas := 0
	if Partida.lleva_algo():
		cuantas = clampi(ceili(Partida.en_manos / Partida.capacidad() * MAX_EN_MANOS), 1, MAX_EN_MANOS)
	while _manos.get_child_count() > cuantas:
		_manos.get_child(-1).free()
	while _manos.get_child_count() < cuantas:
		var tortilla := Tortilla.solo_malla(Partida.tinte_manos())
		tortilla.position = Vector3(randf_range(-0.008, 0.008), _manos.get_child_count() * 0.02, randf_range(-0.008, 0.008))
		tortilla.rotation.y = randf() * TAU
		_manos.add_child(tortilla)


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
	_lugar_mesa = not golpe.is_empty() and (golpe.collider as Node).is_in_group(&"mesas")
	# Solo caben unos cuantos trabajando: hay que elegir.
	var en_mesa: bool = _lugar_mesa or (not golpe.is_empty() and golpe.collider.get_parent() is Michi and golpe.collider.get_parent().en_mesa)
	_cocina_llena = en_mesa and Partida.en_mesas >= Partida.lugares()
	if _cocina_llena:
		_guia.hide()
		return
	_guia.visible = not golpe.is_empty() and golpe.normal.y > 0.95
	if not _guia.visible:
		return
	var hacia_mi: Vector3 = global_position - golpe.position
	var escala := cargado.escala
	var rumbo := atan2(hacia_mi.x, hacia_mi.z) + _giro
	var alejar := Vector3(-hacia_mi.x, 0.0, -hacia_mi.z).normalized()
	_lugar = _lugar_en(golpe.position, rumbo, escala)
	var opciones: Array[Transform3D] = []
	for recorre: float in [0.0, 0.1, 0.2, 0.3, -0.1, -0.2]:
		opciones.append(_lugar_en(golpe.position + alejar * recorre, rumbo, escala))
	# Si no cabe de frente a ti, se alinea con la orilla del mueble y busca un hueco cercano.
	var orilla: Basis = (golpe.collider as Node3D).global_basis
	var recto := orilla.get_euler().y
	recto += snappedf(rumbo - recto, PI * 0.5)
	for vuelta: float in [0.0, PI * 0.5, -PI * 0.5]:
		for x: float in RECORRIDOS:
			for z: float in RECORRIDOS:
				opciones.append(_lugar_en(golpe.position + orilla * Vector3(x, 0.0, z), recto + vuelta, escala))
	for opcion in opciones:
		if _cabe(opcion, escala):
			_lugar = opcion
			_lugar_valido = true
			break
	_guia.global_transform = _lugar
	# Verde: trabaja ahí. Amarillo: solo descansa. Rojo: no cabe.
	var color := Color(0.95, 0.3, 0.2, 0.5)
	if _lugar_valido:
		color = Color(0.45, 0.9, 0.4, 0.55) if _lugar_mesa else Color(0.98, 0.8, 0.25, 0.5)
	_material_guia.albedo_color = color
	_guia_masa.visible = _lugar_mesa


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
	if cargado and _apuntado is Puerta:
		texto = _apuntado.aviso(self)
	elif cargado:
		if _cocina_llena:
			texto = "Ya trabajan %d de %d michis. Baja a alguien a descansar o compra otra mesa" % [Partida.en_mesas, Partida.lugares()]
		elif not _lugar_valido:
			texto = "Busca una mesa con espacio"
		elif _lugar_mesa:
			texto = "[E] Ponerlo a trabajar   ·   [Rueda] Girar"
		else:
			texto = "[E] Dejarlo descansar (solo trabaja en mesas)"
	elif _apuntado:
		texto = _apuntado.aviso(self)
	if texto != _aviso:
		_aviso = texto
		aviso_cambiado.emit(texto)
