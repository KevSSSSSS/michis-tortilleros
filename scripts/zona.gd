class_name Zona
extends Node3D
## Un campo de michis callejeros dormidos. Al darles tortillas despiertan,
## se quedan amasando ahí mismo y su montón de tortillas crece.
## La entrada está en el origen y el campo avanza hacia +Z.

signal completada(zona: int)

const DORMIDO := preload("res://modelos/callejero_dormido.obj")
const DESPIERTO := preload("res://modelos/callejero.obj")
const SHADER := preload("res://shaders/callejero.gdshader")
const ESCALA := 0.45
const PASILLO := 1.05 ## Medio ancho libre al centro para caminar.
const ENTRE_FILAS := 1.12
const BOCADO_MINIMO := 5.0 ## Comida por segundo al mantener el clic.
const ENTRE_BOCADOS := 0.07
const MAX_VUELOS_POR_SEGUNDO := 7.0
const DISTANCIA_VUELOS := 22.0
const MAX_TORTILLAS := 2600

@export var indice := 0
@export var ancho := 6.4
@export var largo := 11.5
@export var entre_columnas := 0.72
@export var lugar_monton := Vector3(-1.95, 0.0, 2.1)
@export var radio_monton := 1.0
@export var alto_monton := 1.9
@export var lugar_contenedor := Vector3.ZERO ## Deja libre este punto; cero si no hay.

var datos: DatosZona
var _lugares: Array[Transform3D] = []
var _razas: Array[int] = []
var _comido := {} ## Comida que ya recibió cada michi dormido.
var _brincando := {} ## Michi -> segundos desde que despertó.
var _hasta_bocado := 0.0
var _por_volar := 0.0

@onready var _dormidos: MultiMeshInstance3D = $Dormidos
@onready var _despiertos: MultiMeshInstance3D = $Despiertos
@onready var _cuerpo: StaticBody3D = $Michis
@onready var _monton: Monton = $Monton/Tortillas
@onready var _letrero: Label3D = $Letrero
@onready var _miau: AudioStreamPlayer3D = $Miau


func _ready() -> void:
	datos = Partida.ZONAS[indice]
	_buscar_lugares()
	if _lugares.size() < datos.cupo:
		push_warning("%s: solo caben %d michis de %d" % [datos.nombre, _lugares.size(), datos.cupo])
	_preparar(_dormidos, DORMIDO, true)
	_preparar(_despiertos, DESPIERTO, false)
	for i in _lugares.size():
		_acomodar(i, _despierto(i))
		_agregar_forma(i)
	$Monton.position = lugar_monton
	$Monton/Base.scale = Vector3(radio_monton + 0.2, 1.0, radio_monton + 0.2)
	$Monton/Toma.scale = Vector3(radio_monton, 1.0, radio_monton)
	_monton.preparar(Monton.cerro(radio_monton, alto_monton), Vector3.ZERO, 0.9, MAX_TORTILLAS, datos.tinte)
	Partida.cambio.connect(_actualizar)
	_actualizar()


func _despierto(i: int) -> bool:
	return i in Partida.despiertos[indice]


## Filas alternadas a los dos lados del pasillo, las más cercanas primero.
func _buscar_lugares() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 77 + indice # Siempre el mismo acomodo, para poder guardar quién despertó.
	var por_lado := int((ancho * 0.5 - PASILLO - 0.55) / entre_columnas) + 1
	for fila in int((largo - 1.4) / ENTRE_FILAS):
		for columna in por_lado:
			for lado: float in [-1.0, 1.0]:
				var punto := Vector3(lado * (PASILLO + 0.3 + columna * entre_columnas), 0.0, 1.0 + fila * ENTRE_FILAS + (columna & 1) * 0.3)
				punto += Vector3(azar.randf_range(-0.05, 0.05), 0.0, azar.randf_range(-0.08, 0.08))
				var base := Basis(Vector3.UP, PI + azar.randf_range(-0.35, 0.35))
				var tamano := ESCALA * azar.randf_range(0.9, 1.1)
				if _lugares.size() >= datos.cupo or punto.distance_to(lugar_monton) < radio_monton + 0.55:
					continue
				if lugar_contenedor != Vector3.ZERO and punto.distance_to(lugar_contenedor) < 1.5:
					continue
				_lugares.append(Transform3D(base.scaled(Vector3.ONE * tamano), punto))
				_razas.append(azar.randi() % Partida.RAZAS.size())


func _preparar(nodo: MultiMeshInstance3D, malla: Mesh, dormido: bool) -> void:
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.use_custom_data = true
	grupo.mesh = malla
	grupo.instance_count = _lugares.size()
	for i in _lugares.size():
		grupo.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), _razas[i], 0.0))
	nodo.multimesh = grupo
	var material := ShaderMaterial.new()
	material.shader = SHADER
	for campo: Array in [["color_base", &"base"], ["color_rayas", &"rayas"], ["color_claro", &"claro"], ["color_ojo", &"ojo_claro"]]:
		var colores := PackedColorArray()
		for raza in Partida.RAZAS:
			colores.append(raza.get(campo[1]))
		material.set_shader_parameter(campo[0], colores)
	material.set_shader_parameter("dormido", dormido)
	material.set_shader_parameter("tinte", datos.tinte)
	if dormido:
		material.set_shader_parameter("cuello", Vector3(-0.04, 0.36, 0.46))
		material.set_shader_parameter("ladeo", 0.22)
	nodo.material_override = material


func _agregar_forma(i: int) -> void:
	var cilindro := CylinderShape3D.new()
	cilindro.radius = 0.25
	cilindro.height = 0.6
	var forma := CollisionShape3D.new()
	forma.shape = cilindro
	forma.position = _lugares[i].origin + Vector3.UP * 0.3
	_cuerpo.add_child(forma)


## Cada michi está en los dos grupos; el que no toca se encoge hasta desaparecer.
func _acomodar(i: int, despierto: bool, escala := 1.0) -> void:
	var lugar := _lugares[i].scaled_local(Vector3.ONE * escala)
	var nada := _lugares[i].scaled_local(Vector3.ONE * 0.001)
	_dormidos.multimesh.set_instance_transform(i, nada if despierto else lugar)
	_despiertos.multimesh.set_instance_transform(i, lugar if despierto else nada)


func _process(delta: float) -> void:
	_hasta_bocado -= delta
	_animar_brincos(delta)
	if Partida.despiertos[indice].is_empty():
		return
	var ritmo := Partida.produccion_zona(indice)
	Partida.montones[indice] += ritmo * delta
	_monton.mostrar(Partida.montones[indice])
	_por_volar += minf(ritmo, MAX_VUELOS_POR_SEGUNDO) * delta
	if _por_volar >= 1.0:
		_por_volar -= 1.0
		_lanzar_una()


func _animar_brincos(delta: float) -> void:
	for i: int in _brincando.keys():
		_brincando[i] += delta
		var t: float = minf(_brincando[i] / 0.6, 1.0)
		_acomodar(i, true, 1.0 + sin(t * PI * 3.0) * 0.35 * (1.0 - t))
		if t >= 1.0:
			_brincando.erase(i)


## Una tortilla vuela de un michi al montón.
func _lanzar_una() -> void:
	var quien: int = Partida.despiertos[indice].pick_random()
	var desde := _lugares[quien] * Vector3(0.0, 0.9, 0.8)
	var camara := get_viewport().get_camera_3d()
	if camara == null or camara.global_position.distance_to(to_global(desde)) > DISTANCIA_VUELOS:
		return
	var hasta := lugar_monton + Vector3(randf_range(-0.3, 0.3), _monton.altura(), randf_range(-0.3, 0.3))
	var arco := 0.6 + desde.distance_to(hasta) * 0.16
	_volar(datos.tinte, desde, hasta, arco, 0.5 + arco * 0.3, 1.0)


func _volar(tinte: Vector3, desde: Vector3, hasta: Vector3, arco: float, tiempo: float, tamano_final: float) -> void:
	var tortilla := Tortilla.solo_malla(tinte)
	add_child(tortilla)
	var mover := func(t: float) -> void:
		tortilla.position = desde.lerp(hasta, t) + Vector3.UP * sin(t * PI) * arco
		tortilla.rotation = Vector3(sin(t * PI) * 0.6, t * 6.0, 0.0)
		tortilla.scale = Tortilla.TAMANO * lerpf(1.0, tamano_final, t * t)
	mover.call(0.0)
	var t := create_tween()
	t.tween_method(mover, 0.0, 1.0, tiempo)
	t.tween_callback(tortilla.queue_free)


func _actualizar() -> void:
	_monton.mostrar(Partida.montones[indice])
	_letrero.visible = Partida.abiertas[indice]
	var van: int = Partida.despiertos[indice].size()
	_letrero.text = "%s\n%s" % [datos.nombre, "¡Todos despiertos!" if van >= datos.cupo else "%d de %d despiertos" % [van, datos.cupo]]


# --- Interacción del jugador ---

func aviso(jugador: Jugador) -> String:
	var i := jugador.forma_apuntada
	if _despierto(i):
		return "[Clic] Acariciar"
	var falta := Numeros.texto(ceilf(Partida.comida_para(indice) - _comido.get(i, 0.0)))
	if jugador.cargado or not Partida.lleva_algo():
		return "Está dormido. Tráele tortillas para despertarlo (%s)" % falta
	return "[Mantén clic] Darle de comer (le faltan %s)" % falta


func usar(jugador: Jugador) -> void:
	clic(jugador)


func clic(jugador: Jugador) -> void:
	if _despierto(jugador.forma_apuntada):
		_brincando[jugador.forma_apuntada] = 0.0
		_decir(jugador.forma_apuntada, "Purr")


## Mientras el jugador mantiene el clic sobre un michi dormido.
func mantener(jugador: Jugador, delta: float) -> void:
	var i := jugador.forma_apuntada
	if jugador.cargado or _despierto(i) or not Partida.lleva_algo():
		return
	var pide := Partida.comida_para(indice)
	# Los que piden mucho comen más rápido: ninguno tarda más de segundo y medio.
	var bocado := minf(maxf(BOCADO_MINIMO, pide * 0.7) * delta, pide - _comido.get(i, 0.0))
	_comido[i] = _comido.get(i, 0.0) + Partida.dar_de_comer(bocado)
	if _hasta_bocado <= 0.0:
		_hasta_bocado = ENTRE_BOCADOS
		jugador.sonar_tortilla()
		_volar(Partida.tinte_manos(), to_local(jugador.lugar_manos()), _lugares[i] * Vector3(-0.04, 0.3, 0.75), 0.25, 0.24, 0.25)
	_acomodar(i, false, 1.0 + 0.10 * _comido[i] / pide + randf_range(-0.015, 0.015))
	if _comido[i] >= pide - 0.001:
		_despertar(i)


func _despertar(i: int) -> void:
	_comido.erase(i)
	_brincando[i] = 0.0
	Partida.despertar(indice, i)
	_acomodar(i, true)
	_miau.position = _lugares[i].origin + Vector3.UP * 0.5
	_miau.pitch_scale = randf_range(0.85, 1.3)
	_miau.play()
	_decir(i, "¡Miau!")
	if Partida.zona_completa(indice):
		completada.emit(indice)


func _decir(i: int, texto: String) -> void:
	var globo: Label3D = _letrero.duplicate()
	globo.text = texto
	globo.show()
	globo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	globo.pixel_size = 0.002
	add_child(globo)
	globo.position = _lugares[i].origin + Vector3.UP * 0.95
	var t := globo.create_tween().set_parallel()
	t.tween_property(globo, "position:y", 1.5, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(globo, "modulate:a", 0.0, 0.4).set_delay(0.6)
	t.tween_property(globo, "outline_modulate:a", 0.0, 0.4).set_delay(0.6)
	t.chain().tween_callback(globo.queue_free)
