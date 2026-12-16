class_name Principal
extends Node3D
## Une todo: michis, plato, eventos, interfaz y compras.

const ESCALA_MICHI := 0.45
const LUGARES_TAPETE: Array[Vector3] = [
	Vector3(-0.5, 0, 1.35), Vector3(0.0, 0, 1.35), Vector3(0.5, 0, 1.35), Vector3(-1.0, 0, 1.7),
	Vector3(-1.5, 0, 1.5), Vector3(-1.1, 0, 2.25), Vector3(-1.7, 0, 2.2), Vector3(0.0, 0, 2.3),
]
## Posición y giro de cada mesa extra, en el orden en que se compran.
const LUGARES_MESA: Array[Vector3] = [Vector3(2.15, 0, -0.4), Vector3(1.35, 0, 2.0), Vector3(-2.2, 0, -0.85)]
const GIROS_MESA: Array[float] = [PI * 0.5, 0.0, 0.0]
const LUGARES_DORADA: Array[Vector3] = [
	Vector3(-2.3, 1.4, -2.2), Vector3(0.3, 1.35, -2.2), Vector3(2.4, 1.3, -2.2), Vector3(2.5, 1.0, 1.0),
	Vector3(-2.4, 0.9, 2.1), Vector3(0.0, 1.9, 0.2), Vector3(-5.0, 1.2, -1.5), Vector3(-5.5, 1.3, 2.8),
]
const CARGA_REPARTIDOR_CADA := 12.0

@export var escena_michi: PackedScene
@export var escena_mesa: PackedScene
@export var escena_dorada: PackedScene

var _amasados := 0.0
var _hasta_dorada := 35.0
var _hasta_contar := 0.0
var _hasta_distraccion := 60.0
var _hasta_reparto := CARGA_REPARTIDOR_CADA

@onready var _michis: Node3D = $Michis
@onready var _mesas: Node3D = $Mesas
@onready var _plato: Plato = $Plato
@onready var _jugador: Jugador = $Jugador
@onready var _tienda: Tienda = $Tienda
@onready var _interfaz: Interfaz = $Interfaz
@onready var _monedas: Monedas = $Monedas


func _ready() -> void:
	_poner_mesas()
	_poner_michis()
	_jugador.aviso_cambiado.connect(_interfaz.poner_aviso)
	_jugador.activo_cambiado.connect(_al_activar)
	_tienda.cerrada.connect(_jugador.activar.bind(true))
	_tienda.abierta.connect(_jugador.activar.bind(false))
	_tienda.siesta_pedida.connect(_dormir)
	for contenedor: Contenedor in get_tree().get_nodes_in_group(&"contenedores"):
		contenedor.entregado.connect(_al_vender)
	for zona: Zona in get_tree().get_nodes_in_group(&"zonas"):
		zona.completada.connect(_al_completar)
	for reja: Reja in get_tree().get_nodes_in_group(&"rejas"):
		reja.abierta.connect(_al_abrir)
	_monedas.cobrada.connect(_interfaz.cobrar_moneda)
	Partida.comprada.connect(_al_comprar)
	Partida.por_guardar.connect(_anotar_michis)
	if Partida.regalo_fuera > 0.0:
		_interfaz.noticia("Mientras no estabas, tus michis hicieron %s tortillas" % Numeros.texto(Partida.regalo_fuera))
		Partida.regalo_fuera = 0.0


func _process(delta: float) -> void:
	_hasta_contar -= delta
	if _hasta_contar <= 0.0:
		_hasta_contar = 0.25
		_contar_activos()
	_hasta_dorada -= delta
	if _hasta_dorada <= 0.0:
		_hasta_dorada = Partida.espera_dorada()
		_aparecer_dorada()
	_hasta_distraccion -= delta
	if _hasta_distraccion <= 0.0:
		_hasta_distraccion = randf_range(40.0, 70.0)
		_distraer_alguno()
	_hasta_reparto -= delta
	if _hasta_reparto <= 0.0:
		_hasta_reparto = CARGA_REPARTIDOR_CADA
		_repartir()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- Michis y mesas ---

func _poner_mesas() -> void:
	for i in range(_mesas.get_child_count(), mini(Partida.nivel(&"mesa"), LUGARES_MESA.size())):
		var mesa: Node3D = escena_mesa.instantiate()
		mesa.position = LUGARES_MESA[i]
		mesa.rotation.y = GIROS_MESA[i]
		_mesas.add_child(mesa)
	_decorar()


func _poner_michis() -> void:
	if Partida.michis.is_empty():
		_nuevo_michi(0, Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.35, 0.85, -0.2)), true)
	for datos: Dictionary in Partida.michis:
		var p: Array = datos.lugar
		_nuevo_michi(int(datos.raza), Transform3D(Basis(Vector3.UP, p[3]), Vector3(p[0], p[1], p[2])), datos.en_mesa)
	# Por si se compró un michi y el juego se cerró antes de acomodarlo.
	for raza in Partida.RAZAS.size():
		var hay := _michis.get_children().filter(func(m: Michi) -> bool: return m.raza == raza).size()
		for i in range(hay, Partida.cuantos(raza)):
			_adoptar(raza)


func _nuevo_michi(raza: int, lugar: Transform3D, en_mesa: bool) -> Michi:
	var michi: Michi = escena_michi.instantiate()
	michi.raza = raza
	michi.scale = Vector3.ONE * ESCALA_MICHI
	_michis.add_child(michi)
	michi.instalar(lugar.scaled_local(Vector3.ONE * ESCALA_MICHI), en_mesa)
	michi.amasado.connect(_al_amasar)
	michi.prensado.connect(_al_prensar)
	michi.ronroneo_iniciado.connect(func(_m: Michi) -> void: _interfaz.noticia("¡Modo ronroneo! Este michi trabaja x3"))
	return michi


## El michi nuevo espera en el primer lugar libre del tapete.
func _adoptar(raza: int) -> void:
	var lugar := LUGARES_TAPETE[-1]
	for opcion in LUGARES_TAPETE:
		var libre := _michis.get_children().all(func(m: Michi) -> bool: return m.global_position.distance_to(opcion) > 0.45)
		if libre and _jugador.global_position.distance_to(opcion) > 0.5:
			lugar = opcion
			break
	_nuevo_michi(raza, Transform3D(Basis.IDENTITY, lugar), false)


## Deja en Partida dónde está cada michi para que se guarde.
func _anotar_michis() -> void:
	var lista := []
	for michi: Michi in _michis.get_children():
		var en_brazos := michi.cargado
		var p := Vector3(0.0, 0.0, 1.35) if en_brazos else michi.global_position
		lista.append({
			"raza": michi.raza, "en_mesa": michi.en_mesa and not en_brazos,
			"lugar": [p.x, p.y, p.z, michi.global_rotation.y],
		})
	Partida.michis = lista


# --- Producción ---

## Solo ayudan con su habilidad los michis que están trabajando.
func _contar_activos() -> void:
	Partida.activos.fill(0)
	for michi: Michi in _michis.get_children():
		if michi.puede_trabajar():
			Partida.activos[michi.raza] += 1


func _al_amasar(michi: Michi, por_clic: bool) -> void:
	_amasados += Partida.amasados_por_clic() if por_clic else Partida.fuerza()
	var hechas := floorf(_amasados / Partida.AMASADOS_POR_TORTILLA)
	if hechas >= 1.0:
		_amasados -= hechas * Partida.AMASADOS_POR_TORTILLA
		Partida.sumar_al_plato(hechas)
		_plato.lanzar_desde(michi.get_node("Masa").global_position + Vector3.UP * 0.2)
	_interfaz.poner_progreso(_amasados / Partida.AMASADOS_POR_TORTILLA)


func _al_prensar(michi: Michi, tortillas: float) -> void:
	Partida.sumar_al_plato(tortillas)
	_plato.lanzar_desde(michi.get_node("Masa").global_position + Vector3.UP * 0.2)


func _repartir() -> void:
	var nivel := Partida.nivel(&"repartidor")
	if nivel == 0:
		return
	var pago := Partida.vender_guardadas(Partida.capacidad() * nivel)
	if pago <= 0.0:
		return
	_plato.ajustar()
	_interfaz.noticia("El Bigotes vendió %s" % Numeros.dinero(pago))


## El contador sube moneda por moneda, conforme llegan a tus manos.
func _al_vender(pago: float, donde: Vector3) -> void:
	_interfaz.esperar_monedas(pago)
	_monedas.brotar(donde, pago)
	_interfaz.noticia("+%s" % Numeros.dinero(pago))


# --- Eventos ---

func _aparecer_dorada() -> void:
	var dorada: TortillaDorada = escena_dorada.instantiate()
	dorada.position = LUGARES_DORADA.pick_random()
	dorada.atrapada.connect(_al_atrapar)
	add_child(dorada)


func _al_atrapar(donde: Vector3) -> void:
	var premio := Partida.premio_dorado()
	_interfaz.esperar_monedas(premio)
	Partida.ganar(premio)
	_monedas.brotar(donde, premio)
	$SonidoDorada.play()
	_interfaz.noticia("¡Tortilla dorada! +%s" % Numeros.dinero(premio))


func _distraer_alguno() -> void:
	var ocupados := _michis.get_children().filter(func(m: Michi) -> bool: return m.puede_trabajar() and m.ronroneo <= 0.0)
	# Con un solo michi sería puro castigo.
	if _michis.get_child_count() < 2 or ocupados.is_empty():
		return
	(ocupados.pick_random() as Michi).distraer()
	_interfaz.noticia("Un michi se distrajo con un ovillo")


func _al_completar(zona: int) -> void:
	$SonidoDorada.play()
	_interfaz.noticia("¡%s completo! Todas tus tortillas valen x%.1f" % [Partida.ZONAS[zona].nombre, Partida.BONO_ZONA])


func _al_abrir(zona: int) -> void:
	$SonidoCompra.play()
	var datos := Partida.ZONAS[zona]
	_interfaz.noticia("¡Abriste %s! Cada tortilla de ahí vale por %d" % [datos.nombre, int(datos.valor_tortilla)])


# --- Tienda ---

func _al_activar(activo: bool) -> void:
	_interfaz.poner_pausa(not activo and not _tienda.visible)
	_interfaz.poner_mira(activo)


func _al_comprar(id: StringName) -> void:
	$SonidoCompra.play()
	for raza in Partida.RAZAS:
		if raza.id == id:
			_adoptar(raza.raza)
			_interfaz.noticia("Llegó un %s al tapete. ¡Llévalo a una mesa!" % raza.nombre.to_lower())
	match id:
		&"mesa":
			_poner_mesas()
			# Si estabas parado donde cayó la mesa, te hace a un lado.
			var mesa: Node3D = _mesas.get_child(-1)
			if _jugador.global_position.distance_to(mesa.global_position) < 1.1:
				_jugador.global_position = Vector3(0.35, 0.0, 1.1)
		&"mantel", &"comal":
			_decorar()


## Las mejoras de la cocina también se ven.
func _decorar() -> void:
	get_tree().set_group(&"manteles", &"visible", Partida.nivel(&"mantel") > 0)
	$BrasaComal.visible = Partida.nivel(&"comal") > 0


func _dormir() -> void:
	Partida.por_guardar.disconnect(_anotar_michis)
	Partida.dormir_siesta()
	get_tree().reload_current_scene.call_deferred()
