extends Node
## Estado de la partida (autoload "Partida"): dinero, mejoras, tortillas y guardado.

signal cambio
signal por_guardar ## La escena anota aquí dónde está cada michi.
signal comprada(id: StringName)

const RUTA := "user://partida.json"
const GUARDAR_CADA := 10.0
const AMASADOS_POR_TORTILLA := 4
const META_SIESTA := 25000.0 ## Dinero ganado para el primer bigote dorado.
const BONO_BIGOTE := 0.25
const RITMO_BASE := 1.6 ## Segundos entre amasados de un michi sin mejoras.
const MAX_HORAS_FUERA := 8.0
const RENDIMIENTO_FUERA := 0.5

## Los máximos de cada raza suman justo los 8 lugares, para que siempre quepan todas.
const LUGARES_INICIALES := 2
const LUGARES_POR_MESA := 2
const CARRERA_CADA := 25.0
const CARRERA_VELOCIDAD := 4.0
const PRENSA_CADA := 8 ## Amasados del siamés entre un golpe de prensa y otro.

## El orden es el número de raza que se guarda: agrega las nuevas al final.
const RAZAS: Array[Raza] = [
	preload("res://datos/razas/naranja.tres"),
	preload("res://datos/razas/gris.tres"),
	preload("res://datos/razas/siames.tres"),
	preload("res://datos/razas/negro.tres"),
	preload("res://datos/razas/blanco.tres"),
]
const ZONAS: Array[DatosZona] = [
	preload("res://datos/zonas/callejon.tres"),
	preload("res://datos/zonas/mercado.tres"),
	preload("res://datos/zonas/fabrica.tres"),
]
const COCINA := -1 ## El plato de la cocina, donde se pide una zona.
const RITMO_CALLEJERO := 0.07 ## Tortillas por segundo de un callejero sin mejoras.
const BONO_ZONA := 1.5 ## Multiplica el precio por cada zona con todos despiertos.

const MEJORAS: Array[Mejora] = [
	preload("res://datos/mejoras/mesa.tres"),
	preload("res://datos/mejoras/mantel.tres"),
	preload("res://datos/mejoras/comal.tres"),
	preload("res://datos/mejoras/patitas.tres"),
	preload("res://datos/mejoras/brazos.tres"),
	preload("res://datos/mejoras/receta.tres"),
	preload("res://datos/mejoras/tenis.tres"),
	preload("res://datos/mejoras/caricias.tres"),
	preload("res://datos/mejoras/ritmo.tres"),
	preload("res://datos/mejoras/carrera.tres"),
	preload("res://datos/mejoras/compania.tres"),
	preload("res://datos/mejoras/prensa.tres"),
	preload("res://datos/mejoras/suerte.tres"),
	preload("res://datos/mejoras/encanto.tres"),
	preload("res://datos/mejoras/repartidor.tres"),
]

var dinero := 0.0
var ganado := 0.0 ## Dinero ganado desde la última siesta.
var bigotes := 0
var niveles := {}
var en_plato := 0.0
var en_manos := 0.0
var valor_manos := 0.0 ## Lo que llevas, medido en tortillas normales.
var zona_manos := COCINA ## De dónde fueron las últimas que tomaste.
var montones: Array[float] = [0.0, 0.0, 0.0]
var despiertos: Array = [[], [], []] ## Número de cada michi despierto, por zona.
var abiertas: Array = [true, false, false]
var activos: Array[int] = [0, 0, 0, 0, 0] ## Michis de cada raza trabajando en mesas.
var michis: Array = [] ## Posición y raza de cada michi; lo llena la escena principal.
var regalo_fuera := 0.0 ## Tortillas hechas mientras el juego estaba cerrado.

var _ruta := RUTA
var _hasta_guardar := GUARDAR_CADA


func _init() -> void:
	# Las pruebas usan otro archivo: godot -- --partida=ruta
	# Se lee aquí y no en _ready: un --script empieza antes de _ready y guardaría en la partida real.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--partida="):
			_ruta = arg.trim_prefix("--partida=")


func _ready() -> void:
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
	return RITMO_BASE / pow(1.12, nivel(&"ritmo"))

func fuerza() -> float:
	return 1.0 + 0.15 * nivel(&"mantel")

func duracion_ronroneo() -> float:
	return 8.0 + 2.0 * nivel(&"caricias")

func velocidad_jugador() -> float:
	return 1.0 + 0.12 * nivel(&"tenis")

func capacidad() -> float:
	return floorf(10.0 * pow(1.6, nivel(&"brazos")))

func precio_tortilla() -> float:
	return pow(1.35, nivel(&"receta")) * pow(1.2, nivel(&"comal")) * (1.0 + activos[4] * encanto()) * pow(BONO_ZONA, zonas_completas()) * multiplicador()

func multiplicador() -> float:
	return 1.0 + bigotes * BONO_BIGOTE


# --- Habilidad de cada raza ---

## Naranja: cuánto dura su carrera loca.
func duracion_carrera() -> float:
	return 5.0 + 1.5 * nivel(&"carrera")

## Gris: cuánto apura cada uno a los demás.
func compania() -> float:
	return 0.2 + 0.08 * nivel(&"compania")

## Siamés: tortillas extra en cada golpe.
func prensa() -> float:
	return 2.0 + 2.0 * nivel(&"prensa")

## Negro: multiplica el premio de la dorada y acorta la espera.
func suerte() -> float:
	return 1.0 + activos[3] * 0.35 + 0.35 * nivel(&"suerte")

func espera_dorada() -> float:
	return randf_range(40.0, 65.0) / (1.0 + 0.35 * activos[3])

## Blanco: cuánto encarece las tortillas cada uno.
func encanto() -> float:
	return 0.2 + 0.08 * nivel(&"encanto")

func animo_para(raza: int) -> float:
	return 1.0 + (activos[1] - int(raza == 1)) * compania()


## Tortillas por segundo que hacen los michis, en promedio.
func produccion() -> float:
	var total := 0.0
	for raza in RAZAS.size():
		if activos[raza] == 0:
			continue
		var amasados := animo_para(raza) / ritmo()
		if raza == 0:
			amasados *= 1.0 + (CARRERA_VELOCIDAD - 1.0) * duracion_carrera() / (CARRERA_CADA + duracion_carrera())
		var tortillas := amasados * fuerza() / AMASADOS_POR_TORTILLA
		if raza == 2:
			tortillas += amasados / PRENSA_CADA * prensa()
		total += activos[raza] * tortillas
	return total


## Tortillas por segundo que hacen los callejeros despiertos de una zona.
func produccion_zona(zona: int) -> float:
	return despiertos[zona].size() * RITMO_CALLEJERO * RITMO_BASE / ritmo() * fuerza() * (1.0 + activos[1] * compania())

## Toda la producción, medida en tortillas normales.
func produccion_total() -> float:
	var total := produccion()
	for zona in ZONAS.size():
		total += produccion_zona(zona) * ZONAS[zona].valor_tortilla
	return total


func premio_dorado() -> float:
	return floorf((20.0 + 20.0 * produccion_total()) * precio_tortilla() * suerte())


# --- Dinero y tortillas ---

func ganar(cantidad: float) -> void:
	dinero += cantidad
	ganado += cantidad
	cambio.emit()


func sumar_al_plato(cantidad: float) -> void:
	en_plato += cantidad
	cambio.emit()


func guardadas(zona: int) -> float:
	return en_plato if zona == COCINA else montones[zona]


func _quitar_guardadas(zona: int, cantidad: float) -> void:
	if zona == COCINA:
		en_plato -= cantidad
	else:
		montones[zona] -= cantidad


func total_guardadas() -> float:
	return en_plato + montones[0] + montones[1] + montones[2]


func valor_de(zona: int) -> float:
	return 1.0 if zona == COCINA else ZONAS[zona].valor_tortilla


func tinte_manos() -> Vector3:
	return Vector3.ONE if zona_manos == COCINA else ZONAS[zona_manos].tinte


## Pasa tortillas del plato o de un montón a las manos y devuelve cuántas cupieron.
func tomar_de(zona: int) -> float:
	var n := minf(guardadas(zona), capacidad() - en_manos)
	if n <= 0.0:
		return 0.0
	_quitar_guardadas(zona, n)
	en_manos += n
	valor_manos += n * valor_de(zona)
	zona_manos = zona
	cambio.emit()
	return n


func lleva_algo() -> bool:
	return en_manos > 0.01


## Vende lo que llevas en las manos y devuelve el dinero ganado.
func entregar() -> float:
	var pago := valor_manos * precio_tortilla()
	en_manos = 0.0
	valor_manos = 0.0
	ganar(pago)
	return pago


## El repartidor vacía primero lo que más vale.
func vender_guardadas(cantidad: float) -> float:
	var pago := 0.0
	for zona: int in [2, 1, 0, COCINA]:
		var n := minf(floorf(guardadas(zona)), cantidad)
		_quitar_guardadas(zona, n)
		cantidad -= n
		pago += n * valor_de(zona) * precio_tortilla()
	ganar(pago)
	return pago


# --- Zonas ---

func comida_para(zona: int) -> float:
	return ZONAS[zona].comida(despiertos[zona].size())

func zona_completa(zona: int) -> bool:
	return despiertos[zona].size() >= ZONAS[zona].cupo

func zonas_completas() -> int:
	return range(ZONAS.size()).filter(zona_completa).size()


## Gasta hasta `comida` de lo que llevas en las manos; devuelve cuánta se comió.
func dar_de_comer(comida: float) -> float:
	var dada := minf(comida, valor_manos)
	if dada <= 0.0:
		return 0.0
	en_manos *= 1.0 - dada / valor_manos
	valor_manos -= dada
	if en_manos < 0.01 or valor_manos < 0.01:
		en_manos = 0.0
		valor_manos = 0.0
	cambio.emit()
	return dada


func despertar(zona: int, michi: int) -> void:
	despiertos[zona].append(michi)
	cambio.emit()


func abrir_zona(zona: int) -> bool:
	if abiertas[zona] or dinero < ZONAS[zona].precio_entrada:
		return false
	dinero -= ZONAS[zona].precio_entrada
	abiertas[zona] = true
	cambio.emit()
	guardar()
	return true


func _vaciar_zonas() -> void:
	for zona in ZONAS.size():
		montones[zona] = 0.0
		despiertos[zona] = []
		abiertas[zona] = ZONAS[zona].precio_entrada == 0.0


# --- Tienda ---

func costo(mejora: Mejora) -> float:
	return mejora.costo(nivel(mejora.id))

func al_maximo(mejora: Mejora) -> bool:
	return nivel(mejora.id) >= mejora.nivel_maximo

## Los michis que tienes de una raza. El primer naranja es regalado.
func cuantos(raza: int) -> int:
	return nivel(RAZAS[raza].id) + int(raza == 0)

func total_michis() -> int:
	var total := 0
	for raza in RAZAS.size():
		total += cuantos(raza)
	return total

func lugares() -> int:
	return LUGARES_INICIALES + LUGARES_POR_MESA * nivel(&"mesa")

## Por qué todavía no se puede comprar aunque alcance el dinero; vacío si sí se puede.
func candado(mejora: Mejora) -> String:
	if mejora is Raza:
		return "" if total_michis() < lugares() else "Ya no hay lugar en las mesas: compra otra mesa."
	if mejora.raza >= 0 and cuantos(mejora.raza) == 0:
		return "Primero adopta un %s." % RAZAS[mejora.raza].nombre.to_lower()
	return ""

func puede_comprar(mejora: Mejora) -> bool:
	return not al_maximo(mejora) and candado(mejora).is_empty() and dinero >= costo(mejora)


## Qué da ahora una mejora y qué daría con un nivel más.
func efecto(mejora: Mejora) -> String:
	var ahora := _valor(mejora.id)
	if ahora.is_empty():
		return ""
	if al_maximo(mejora):
		return "Ahora: %s" % ahora
	niveles[mejora.id] = nivel(mejora.id) + 1
	var luego := _valor(mejora.id)
	niveles[mejora.id] -= 1
	return "Ahora: %s     Siguiente: %s" % [ahora, luego]


func _valor(id: StringName) -> String:
	match id:
		&"mesa": return "%d lugares" % lugares()
		&"mantel": return "+%d%%" % roundi((fuerza() - 1.0) * 100.0)
		&"comal", &"receta": return "%s por tortilla" % Numeros.precio(precio_tortilla())
		&"patitas": return "%d por clic" % amasados_por_clic()
		&"brazos": return "%s tortillas" % Numeros.texto(capacidad())
		&"tenis": return "+%d%%" % roundi((velocidad_jugador() - 1.0) * 100.0)
		&"caricias": return "%d segundos" % duracion_ronroneo()
		&"ritmo": return "un amasado cada %.2f s" % ritmo()
		&"carrera": return "%.1f segundos" % duracion_carrera()
		&"compania": return "+%d%% por michi gris" % roundi(compania() * 100.0)
		&"prensa": return "%d tortillas extra" % prensa()
		&"suerte": return "premio x%.2f" % suerte()
		&"encanto": return "+%d%% por michi blanco" % roundi(encanto() * 100.0)
		&"repartidor": return "%s tortillas por viaje" % Numeros.texto(capacidad() * nivel(id))
	return ""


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
	return int(pow(ganado / META_SIESTA, 0.25))


func dormir_siesta() -> void:
	bigotes += bigotes_por_siesta()
	dinero = 0.0
	ganado = 0.0
	niveles = {}
	activos.fill(0)
	en_plato = 0.0
	en_manos = 0.0
	valor_manos = 0.0
	michis = []
	_vaciar_zonas()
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
		"en_plato": en_plato, "en_manos": en_manos, "valor_manos": valor_manos, "michis": michis,
		"montones": montones, "despiertos": despiertos, "abiertas": abiertas,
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
	valor_manos = datos.get("valor_manos", en_manos)
	michis = datos.get("michis", [])
	for zona in ZONAS.size():
		if datos.has("montones") and zona < datos.montones.size():
			montones[zona] = datos.montones[zona]
			abiertas[zona] = datos.abiertas[zona]
			despiertos[zona] = datos.despiertos[zona].map(func(n: float) -> int: return int(n))
	for id: String in datos.get("niveles", {}):
		niveles[StringName(id)] = int(datos.niveles[id])
	_actualizar_partida_vieja()
	for michi: Dictionary in michis:
		activos[int(michi.raza)] += int(michi.en_mesa)
	_producir_fuera(Time.get_unix_time_from_system() - float(datos.get("cuando", 0.0)))


## Antes había una sola mejora "michi" para todos los colores.
func _actualizar_partida_vieja() -> void:
	if not niveles.erase(&"michi"):
		return
	for i in range(1, michis.size()):
		var id := RAZAS[int(michis[i].raza)].id
		niveles[id] = nivel(id) + 1


## Los michis en mesas siguen trabajando a medias mientras no juegas.
func _producir_fuera(segundos: float) -> void:
	if segundos < 60.0:
		return
	segundos = minf(segundos, MAX_HORAS_FUERA * 3600.0) * RENDIMIENTO_FUERA
	var hechas := floorf(produccion() * segundos)
	en_plato += hechas
	regalo_fuera = hechas
	for zona in ZONAS.size():
		hechas = floorf(produccion_zona(zona) * segundos)
		montones[zona] += hechas
		regalo_fuera += hechas
