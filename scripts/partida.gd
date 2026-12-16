extends Node
## Estado de la partida (autoload "Partida"): dinero, mejoras, tortillas y guardado.

signal cambio
signal por_guardar ## La escena anota aquí dónde está cada michi.
signal comprada(id: StringName)

const RUTA := "user://partida.json"
const GUARDAR_CADA := 10.0
const AMASADOS_POR_TORTILLA := 4
const META_SIESTA := 5000.0 ## Dinero ganado para el primer bigote dorado.
const BONO_BIGOTE := 0.25
const RITMO_BASE := 1.6 ## Segundos entre amasados de un michi sin mejoras.
const MAX_HORAS_FUERA := 8.0
const RENDIMIENTO_FUERA := 0.5

const MEJORAS: Array[Mejora] = [
	preload("res://datos/mejoras/michi.tres"),
	preload("res://datos/mejoras/patitas.tres"),
	preload("res://datos/mejoras/ritmo.tres"),
	preload("res://datos/mejoras/brazos.tres"),
	preload("res://datos/mejoras/receta.tres"),
	preload("res://datos/mejoras/mesa.tres"),
	preload("res://datos/mejoras/repartidor.tres"),
]

var dinero := 0.0
var ganado := 0.0 ## Dinero ganado desde la última siesta.
var bigotes := 0
var niveles := {}
var en_plato := 0.0
var en_manos := 0.0
var michis: Array = [] ## Posición y raza de cada michi; lo llena la escena principal.
var regalo_fuera := 0.0 ## Tortillas hechas mientras el juego estaba cerrado.

var _ruta := RUTA
var _hasta_guardar := GUARDAR_CADA


func _ready() -> void:
	# Las pruebas usan otro archivo: godot -- --partida=ruta
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--partida="):
			_ruta = arg.trim_prefix("--partida=")
	_cargar()


func _process(delta: float) -> void:
	_hasta_guardar -= delta
	if _hasta_guardar <= 0.0:
		guardar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()


# --- Valores que dependen de las mejoras ---

func nivel(id: StringName) -> int:
	return niveles.get(id, 0)

func amasados_por_clic() -> float:
	return 1.0 + nivel(&"patitas")

func ritmo() -> float:
	return RITMO_BASE / pow(1.2, nivel(&"ritmo"))

func capacidad() -> float:
	return floorf(10.0 * pow(1.6, nivel(&"brazos")))

func precio_tortilla() -> float:
	return pow(1.5, nivel(&"receta")) * multiplicador()

func multiplicador() -> float:
	return 1.0 + bigotes * BONO_BIGOTE


# --- Dinero y tortillas ---

func ganar(cantidad: float) -> void:
	dinero += cantidad
	ganado += cantidad
	cambio.emit()


func sumar_al_plato(cantidad: float) -> void:
	en_plato += cantidad
	cambio.emit()


## Pasa tortillas del plato a las manos y devuelve cuántas cupieron.
func tomar_del_plato() -> float:
	var n := minf(en_plato, capacidad() - en_manos)
	en_plato -= n
	en_manos += n
	cambio.emit()
	return n


## Vende lo que llevas en las manos y devuelve el dinero ganado.
func entregar() -> float:
	var pago := en_manos * precio_tortilla()
	en_manos = 0.0
	ganar(pago)
	return pago


func vender_del_plato(cantidad: float) -> float:
	var n := minf(en_plato, cantidad)
	en_plato -= n
	var pago := n * precio_tortilla()
	ganar(pago)
	return pago


# --- Tienda ---

func costo(mejora: Mejora) -> float:
	return mejora.costo(nivel(mejora.id))

func al_maximo(mejora: Mejora) -> bool:
	return nivel(mejora.id) >= mejora.nivel_maximo

func puede_comprar(mejora: Mejora) -> bool:
	return not al_maximo(mejora) and dinero >= costo(mejora)


func comprar(mejora: Mejora) -> bool:
	if not puede_comprar(mejora):
		return false
	dinero -= costo(mejora)
	niveles[mejora.id] = nivel(mejora.id) + 1
	cambio.emit()
	comprada.emit(mejora.id)
	guardar()
	return true


# --- La Siesta (prestigio) ---

func bigotes_por_siesta() -> int:
	return int(sqrt(ganado / META_SIESTA))


func dormir_siesta() -> void:
	bigotes += bigotes_por_siesta()
	dinero = 0.0
	ganado = 0.0
	niveles = {}
	en_plato = 0.0
	en_manos = 0.0
	michis = []
	guardar()


# --- Guardado ---

func guardar() -> void:
	_hasta_guardar = GUARDAR_CADA
	por_guardar.emit()
	var archivo := FileAccess.open(_ruta, FileAccess.WRITE)
	if archivo == null:
		push_warning("No se pudo guardar la partida: %s" % error_string(FileAccess.get_open_error()))
		return
	archivo.store_string(JSON.stringify({
		"dinero": dinero, "ganado": ganado, "bigotes": bigotes, "niveles": niveles,
		"en_plato": en_plato, "en_manos": en_manos, "michis": michis,
		"cuando": Time.get_unix_time_from_system(),
	}))


func _cargar() -> void:
	if not FileAccess.file_exists(_ruta):
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ruta))
	if datos is not Dictionary:
		push_warning("La partida guardada no se pudo leer; empieza una nueva.")
		return
	dinero = datos.get("dinero", 0.0)
	ganado = datos.get("ganado", 0.0)
	bigotes = int(datos.get("bigotes", 0))
	en_plato = datos.get("en_plato", 0.0)
	en_manos = datos.get("en_manos", 0.0)
	michis = datos.get("michis", [])
	for id: String in datos.get("niveles", {}):
		niveles[StringName(id)] = int(datos.niveles[id])
	_producir_fuera(Time.get_unix_time_from_system() - float(datos.get("cuando", 0.0)))


## Los michis en mesas siguen trabajando a medias mientras no juegas.
func _producir_fuera(segundos: float) -> void:
	if segundos < 60.0:
		return
	var trabajando := michis.filter(func(m: Dictionary) -> bool: return m.get("en_mesa", false)).size()
	var tiempo := minf(segundos, MAX_HORAS_FUERA * 3600.0)
	regalo_fuera = floorf(trabajando * tiempo / ritmo() / AMASADOS_POR_TORTILLA * RENDIMIENTO_FUERA)
	en_plato += regalo_fuera
