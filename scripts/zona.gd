class_name Zona
extends Node3D
## Unos cuantos michis callejeros dormidos. Al darles tortillas despiertan y se van
## a tu cocina; si ya tienes todos los de su raza, se vuelven cariño.
## La entrada está en el origen y el campo avanza hacia +Z.

signal completada(zona: int)
signal reclutado(raza: int, nuevo: bool)

const DORMIDO := preload("res://modelos/callejero_dormido.obj")
const DESPIERTO := preload("res://modelos/callejero.obj")
const SHADER := preload("res://shaders/callejero.gdshader")
const ESCALA := 0.45
const PASILLO := 1.05 ## Medio ancho libre al centro para caminar.
const ENTRE_FILAS := 1.12
const BOCADO_MINIMO := 5.0 ## Comida por segundo al mantener el clic.
const ENTRE_BOCADOS := 0.07

@export var indice := 0
@export var ancho := 6.4
@export var largo := 11.5
@export var entre_columnas := 0.72
@export var lugar_contenedor := Vector3.ZERO ## Deja libre este punto; cero si no hay.

var datos: DatosZona
var _lugares: Array[Transform3D] = []
var _comido := {} ## Comida que ya recibió cada michi dormido.
var _saliendo := {} ## Michi -> segundos desde que despertó.
var _marcas := {} ## Michi raro -> su letrero de rareza.
var _hasta_bocado := 0.0

@onready var _dormidos: MultiMeshInstance3D = $Dormidos
@onready var _despiertos: MultiMeshInstance3D = $Despiertos
@onready var _cuerpo: StaticBody3D = $Michis
@onready var _letrero: Label3D = $Letrero
@onready var _miau: AudioStreamPlayer3D = $Miau


func _ready() -> void:
	datos = Partida.ZONAS[indice]
	_buscar_lugares()
	_preparar(_dormidos, DORMIDO, true)
	_preparar(_despiertos, DESPIERTO, false)
	for i in _lugares.size():
		_agregar_forma(i)
		_acomodar(i, false, 0.0 if _despierto(i) else 1.0)
		if not _despierto(i):
			_marcar(i)
	Partida.cambio.connect(_actualizar)
	_actualizar()


func _despierto(i: int) -> bool:
	return i in Partida.despiertos[indice]


func _raza(i: int) -> Raza:
	return Partida.RAZAS[datos.razas[i]]


## Repartidos por todo el campo, a los dos lados del pasillo; los primeros, cerca de la entrada.
func _buscar_lugares() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 77 + indice # Siempre el mismo acomodo, para poder guardar quién despertó.
	var opciones: Array[Vector3] = []
	var por_lado := int((ancho * 0.5 - PASILLO - 0.55) / entre_columnas) + 1
	for fila in int((largo - 1.4) / ENTRE_FILAS):
		for columna in por_lado:
			for lado: float in [-1.0, 1.0]:
				var punto := Vector3(lado * (PASILLO + 0.3 + columna * entre_columnas), 0.0, 1.0 + fila * ENTRE_FILAS + (columna & 1) * 0.3)
				if lugar_contenedor == Vector3.ZERO or punto.distance_to(lugar_contenedor) > 1.5:
					opciones.append(punto)
	var cupo := datos.razas.size()
	var salto := float(opciones.size()) / cupo
	for i in cupo:
		var punto := opciones[mini(int(i * salto + azar.randf() * salto * 0.6), opciones.size() - 1)]
		punto += Vector3(azar.randf_range(-0.1, 0.1), 0.0, azar.randf_range(-0.1, 0.1))
		var base := Basis(Vector3.UP, PI + azar.randf_range(-0.5, 0.5))
		_lugares.append(Transform3D(base.scaled(Vector3.ONE * ESCALA * azar.randf_range(0.92, 1.08)), punto))


func _preparar(nodo: MultiMeshInstance3D, malla: Mesh, dormido: bool) -> void:
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.use_custom_data = true
	grupo.mesh = malla
	grupo.instance_count = _lugares.size()
	for i in _lugares.size():
		grupo.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), datos.razas[i], 0.0))
	nodo.multimesh = grupo
	var material := ShaderMaterial.new()
	material.shader = SHADER
	for campo: Array in [["color_base", &"base"], ["color_rayas", &"rayas"], ["color_claro", &"claro"], ["color_ojo", &"ojo_claro"]]:
		var colores := PackedColorArray()
		for raza in Partida.RAZAS:
			colores.append(raza.get(campo[1]))
		material.set_shader_parameter(campo[0], colores)
	material.set_shader_parameter("dormido", dormido)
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
	forma.disabled = _despierto(i)
	_cuerpo.add_child(forma)


## Los raros se anuncian desde lejos, para que valga la pena ir por ellos.
func _marcar(i: int) -> void:
	var rareza := _raza(i).rareza
	if rareza == 0:
		return
	var marca: Label3D = _letrero.duplicate()
	marca.text = Partida.RAREZAS[rareza]
	marca.modulate = Partida.COLORES_RAREZA[rareza].lightened(0.35)
	marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marca.pixel_size = 0.0022
	marca.position = _lugares[i].origin + Vector3.UP * 0.75
	marca.show()
	add_child(marca)
	_marcas[i] = marca


## Cada michi está en los dos grupos; el que no toca se encoge hasta desaparecer.
func _acomodar(i: int, despierto: bool, escala := 1.0) -> void:
	var lugar := _lugares[i].scaled_local(Vector3.ONE * maxf(escala, 0.001))
	var nada := _lugares[i].scaled_local(Vector3.ONE * 0.001)
	_dormidos.multimesh.set_instance_transform(i, nada if despierto else lugar)
	_despiertos.multimesh.set_instance_transform(i, lugar if despierto else nada)


func _process(delta: float) -> void:
	_hasta_bocado -= delta
	# El que despierta brinca de gusto y se va corriendo a tu cocina.
	for i: int in _saliendo.keys():
		_saliendo[i] += delta
		var t: float = _saliendo[i]
		var brinco := 1.0 + sin(minf(t / 0.6, 1.0) * PI * 3.0) * 0.3 * (1.0 - minf(t / 0.6, 1.0))
		_acomodar(i, true, brinco * clampf((1.4 - t) / 0.4, 0.0, 1.0))
		if t >= 1.4:
			_saliendo.erase(i)


func _actualizar() -> void:
	var van: int = Partida.despiertos[indice].size()
	_letrero.visible = Partida.abiertas[indice]
	var cupo := datos.razas.size()
	_letrero.text = "%s\n%s" % [datos.nombre, "¡Ya no queda nadie dormido!" if van >= cupo else "%d de %d dormidos" % [cupo - van, cupo]]


# --- Interacción del jugador ---

func aviso(jugador: Jugador) -> String:
	var i := jugador.forma_apuntada
	if i < 0 or _despierto(i):
		return ""
	var raza := _raza(i)
	var quien := "%s dormido (%s)" % [raza.nombre, Partida.RAREZAS[raza.rareza]]
	if Partida.cuantos(raza.raza) >= raza.nivel_maximo:
		quien += ": ya tienes todos, se volverá cariño"
	if Partida.total_michis() == 0:
		return "%s\nTodavía no te conoce: adopta tu primer michi en la tienda y vuelve" % quien
	var falta := Numeros.texto(ceilf(Partida.comida_para(indice, i) - _comido.get(i, 0.0)))
	if jugador.cargado or not Partida.lleva_algo():
		return "%s\nTráele tortillas para despertarlo (%s)" % [quien, falta]
	return "%s\n[Mantén clic] Darle de comer (le faltan %s)" % [quien, falta]


func usar(_jugador: Jugador) -> void:
	pass


## Mientras el jugador mantiene el clic sobre un michi dormido.
func mantener(jugador: Jugador, delta: float) -> void:
	var i := jugador.forma_apuntada
	if i < 0 or jugador.cargado or _despierto(i) or not Partida.lleva_algo() or Partida.total_michis() == 0:
		return
	var pide := Partida.comida_para(indice, i)
	# Los que piden mucho comen más rápido: ninguno tarda más de segundo y medio.
	var bocado := minf(maxf(BOCADO_MINIMO, pide * 0.7) * delta, pide - _comido.get(i, 0.0))
	_comido[i] = _comido.get(i, 0.0) + Partida.dar_de_comer(bocado)
	if _hasta_bocado <= 0.0:
		_hasta_bocado = ENTRE_BOCADOS
		jugador.sonar_tortilla()
		_volar(to_local(jugador.lugar_manos()), _lugares[i] * Vector3(-0.04, 0.3, 0.75))
	_acomodar(i, false, 1.0 + 0.10 * _comido[i] / pide + randf_range(-0.015, 0.015))
	if _comido[i] >= pide - 0.001:
		_despertar(i)


func _volar(desde: Vector3, hasta: Vector3) -> void:
	var tortilla := Tortilla.solo_malla(Partida.tinte_manos())
	add_child(tortilla)
	var mover := func(t: float) -> void:
		tortilla.position = desde.lerp(hasta, t) + Vector3.UP * sin(t * PI) * 0.25
		tortilla.rotation = Vector3(sin(t * PI) * 0.6, t * 6.0, 0.0)
		tortilla.scale = Tortilla.TAMANO * lerpf(1.0, 0.25, t * t)
	mover.call(0.0)
	var t := create_tween()
	t.tween_method(mover, 0.0, 1.0, 0.24)
	t.tween_callback(tortilla.queue_free)


func _despertar(i: int) -> void:
	_comido.erase(i)
	_saliendo[i] = 0.0
	(_cuerpo.get_child(i) as CollisionShape3D).set_deferred("disabled", true)
	if _marcas.has(i):
		_marcas[i].queue_free()
		_marcas.erase(i)
	var nuevo := Partida.despertar(indice, i)
	_miau.position = _lugares[i].origin + Vector3.UP * 0.5
	_miau.pitch_scale = randf_range(0.85, 1.3)
	_miau.play()
	_decir(i, "¡Miau! Me voy a tu cocina" if nuevo else "¡Miau! +1 cariño")
	reclutado.emit(datos.razas[i], nuevo)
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
	t.tween_property(globo, "position:y", 1.6, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(globo, "modulate:a", 0.0, 0.4).set_delay(1.0)
	t.tween_property(globo, "outline_modulate:a", 0.0, 0.4).set_delay(1.0)
	t.chain().tween_callback(globo.queue_free)
