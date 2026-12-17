extends Node
## Estado de la partida (autoload "Partida"): dinero, mejoras, tortillas y guardado.

signal cambio
signal por_guardar ## La escena anota aquí dónde está cada michi.
signal comprada(id: StringName)

## Partida nueva desde que empiezas sin michis; la anterior queda guardada en partida.json.
const RUTA := "user://partida_nueva.json"
const GUARDAR_CADA := 10.0
const AMASADOS_POR_TORTILLA := 4
const META_SIESTA := 25000.0 ## Dinero ganado para el primer bigote dorado.
const BONO_BIGOTE := 0.25
const RITMO_BASE := 1.6 ## Segundos entre amasados de un michi sin mejoras.
const MAX_HORAS_FUERA := 8.0
const RENDIMIENTO_FUERA := 0.5

## Pocos lugares: elegir quién trabaja es la decisión principal.
const LUGARES_INICIALES := 3
const LUGARES_POR_MESA := 2
const MAX_LUGARES := 8
const CARRERA_CADA := 25.0
const CARRERA_VELOCIDAD := 4.0
const PRENSA_CADA := 8 ## Amasados del siamés entre un golpe de prensa y otro.
const DORMILON_VELOCIDAD := 3.0 ## El negro amasa así de rápido cuando está despierto...
const DORMILON_DESPIERTO := 30.0
const DORMILON_SIESTA := 12.0 ## ...pero cada rato se duerme.

const RAREZAS: Array[String] = ["Común", "Raro", "Épico", "Legendario"]
const COLORES_RAREZA: Array[Color] = [Color(0.45, 0.45, 0.45), Color(0.16, 0.45, 0.85), Color(0.58, 0.26, 0.82), Color(0.92, 0.56, 0.05)]
const COMIDA_RAREZA: Array[float] = [1.0, 2.5, 6.0, 15.0] ## Los raros piden más para despertar.

## Cada michi es único: nombre, nivel, manía y especialidad.
const NOMBRES: Array[String] = [
	"Tortillo", "Masita", "Comalito", "Don Totopo", "Pelusa", "Canelo", "Nopalito", "Gordita",
	"Chilaquil", "Frijolín", "Salsita", "Tamalito", "Concha", "Elotito", "Quesadillo", "Mole",
	"Churro", "Pozolito", "Garnacha", "Tlacoyo", "Molcajete", "Huarache", "Sopecito", "Picosito",
]
const NIVEL_MAXIMO := 30
const NIVEL_ESPECIALIDAD := 3 ## Desde este nivel se le puede dar especialidad.
const BONO_NIVEL := 0.08
const BONO_CARINO := 0.10
const ESPECIALIDADES: Array[String] = ["amasar", "voltear", "vender"]
const NOMBRE_ESPECIALIDAD := {"amasar": "Amasador", "voltear": "Volteador", "vender": "Vendedor"}
const TEXTO_ESPECIALIDAD := {
	"amasar": "Amasa 30% más rápido.",
	"voltear": "A veces voltea una tortilla de más (unas 30% más tortillas).",
	"vender": "Mientras trabaja, todas tus tortillas valen 10% más.",
}
const BONO_AMASADOR := 0.3
const VUELTA_POR_AMASADO := 0.075
const BONO_VENDEDOR := 0.1
const MANIAS: Array[String] = ["Sociable", "Solitario", "Consentido", "Glotón"]
const TEXTO_MANIA := {
	"Sociable": "Amasa 12% más por cada vecino.",
	"Solitario": "Amasa 35% más si nadie trabaja a su lado.",
	"Consentido": "Con tus caricias ronronea el doble de rápido.",
	"Glotón": "Sube de nivel 50% más rápido.",
}
const BONO_SOCIABLE := 0.12
const BONO_SOLITARIO := 0.35
## Combinaciones entre vecinos.
const VECINO := 1.3 ## Metros: más cerca que esto, trabajan juntos.
const BONO_CAOS := 0.3 ## Naranja junto a naranja.
const BONO_YIN_YANG := 0.25 ## Siamés junto a negro.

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
var carino: Array[int] = [0, 0, 0, 0, 0] ## Por raza; sale de los repetidos y no se pierde con la siesta.
var michis: Array = [] ## Ficha y lugar de cada michi; lo llena la escena principal.
## Los calcula la escena con los michis que están en mesas.
var en_mesas := 0
var vendedores := 0
var produccion_equipo := 0.0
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
	return pow(1.35, nivel(&"receta")) * pow(1.2, nivel(&"comal")) * (1.0 + vendedores * BONO_VENDEDOR) * pow(BONO_ZONA, zonas_completas()) * multiplicador()

func multiplicador() -> float:
	return 1.0 + bigotes * BONO_BIGOTE


# --- Habilidad de cada raza ---

## Naranja: cuánto dura su carrera loca.
func duracion_carrera() -> float:
	return 5.0 + 1.5 * nivel(&"carrera")

## Gris: cuánto anima a cada vecino.
func compania() -> float:
	return 0.15 + 0.06 * nivel(&"compania")

## Siamés: tortillas extra en cada golpe.
func prensa() -> float:
	return 2.0 + 2.0 * nivel(&"prensa")

## Negro: multiplica el premio de la dorada y acorta la espera.
func suerte() -> float:
	return 1.0 + activos[3] * 0.35 + 0.35 * nivel(&"suerte")

func espera_dorada() -> float:
	return randf_range(40.0, 65.0) / (1.0 + 0.35 * activos[3])

## Blanco, El Patrón: cuánto apura a cada vecino.
func encanto() -> float:
	return 0.4 + 0.12 * nivel(&"encanto")


# --- Fichas de los michis ---

## `usados`: nombres que ya tienen tus otros michis.
func nueva_ficha(raza: int, usados: Array = []) -> Dictionary:
	var libres := NOMBRES.filter(func(n: String) -> bool: return n not in usados)
	return {"raza": raza, "nombre": (libres if libres else NOMBRES).pick_random(), "nivel": 1, "xp": 0.0, "mania": MANIAS.pick_random(), "especialidad": ""}


## Las partidas viejas solo guardaban la raza: lo demás se inventa.
func completar_ficha(datos: Dictionary) -> Dictionary:
	var ficha := nueva_ficha(int(datos.get("raza", 0)))
	for campo: String in ficha:
		if datos.has(campo) and campo != "raza":
			ficha[campo] = datos[campo]
	ficha.nivel = int(ficha.nivel)
	return ficha


func xp_para(nivel_michi: int) -> float:
	return floorf(25.0 * pow(1.6, nivel_michi - 1))


## Cuánto más rápido amasa un michi con estos vecinos. `por_que` recibe el desglose.
func rapidez(ficha: Dictionary, vecinos: Array, por_que: Array = []) -> float:
	var raza: int = ficha.raza
	var r := _bono(por_que, "Nivel %d" % ficha.nivel, BONO_NIVEL * (ficha.nivel - 1))
	r *= _bono(por_que, "Cariño de los %s" % RAZAS[raza].nombre.to_lower().trim_prefix("michi ") + "s", BONO_CARINO * carino[raza])
	if ficha.especialidad == "amasar":
		r *= _bono(por_que, "Amasador", BONO_AMASADOR)
	if ficha.mania == "Sociable":
		r *= _bono(por_que, "Sociable", BONO_SOCIABLE * vecinos.size())
	elif ficha.mania == "Solitario" and vecinos.is_empty():
		r *= _bono(por_que, "Solitario", BONO_SOLITARIO)
	if raza == 0:
		r *= _bono(por_que, "¡Caos naranja!", BONO_CAOS * vecinos.filter(func(v: Dictionary) -> bool: return v.raza == 0).size())
	var pareja := {2: 3, 3: 2}
	if pareja.has(raza) and vecinos.any(func(v: Dictionary) -> bool: return v.raza == pareja[raza]):
		r *= _bono(por_que, "Yin y yang", BONO_YIN_YANG)
	for v: Dictionary in vecinos:
		if v.raza == 1:
			r *= _bono(por_que, "Ánimo de %s" % v.nombre, compania())
		elif v.raza == 4:
			r *= _bono(por_que, "%s, El Patrón" % v.nombre, encanto())
	return r


func _bono(por_que: Array, texto: String, cuanto: float) -> float:
	if cuanto > 0.001:
		por_que.append("%s: +%d%%" % [texto, roundi(cuanto * 100.0)])
	return 1.0 + cuanto


## Tortillas por segundo de un michi, en promedio, contando su habilidad.
func tortillas_por_segundo(ficha: Dictionary, vecinos: Array) -> float:
	var amasados := rapidez(ficha, vecinos) / ritmo()
	match int(ficha.raza):
		0: amasados *= 1.0 + (CARRERA_VELOCIDAD - 1.0) * duracion_carrera() / (CARRERA_CADA + duracion_carrera())
		3: amasados *= DORMILON_VELOCIDAD * DORMILON_DESPIERTO / (DORMILON_DESPIERTO + DORMILON_SIESTA)
	var tortillas := amasados * fuerza() / AMASADOS_POR_TORTILLA
	if ficha.especialidad == "voltear":
		tortillas += amasados * VUELTA_POR_AMASADO
	if ficha.raza == 2:
		tortillas += amasados / PRENSA_CADA * prensa()
	return tortillas


## Tortillas por segundo de todo el equipo; la escena lo calcula con los vecinos reales.
func produccion() -> float:
	return produccion_equipo


func premio_dorado() -> float:
	return floorf((20.0 + 20.0 * produccion()) * precio_tortilla() * suerte())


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

## Lo que pide el callejero `michi` de una zona; los raros piden más.
func comida_para(zona: int, michi: int) -> float:
	var raza := ZONAS[zona].razas[michi]
	return floorf(ZONAS[zona].comida(despiertos[zona].size()) * COMIDA_RAREZA[RAZAS[raza].rareza])

func zona_completa(zona: int) -> bool:
	return despiertos[zona].size() >= ZONAS[zona].razas.size()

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


## El callejero se une a tu cocina; si ya tienes todos los de su raza, se vuelve cariño.
## Devuelve true si llegó un michi nuevo.
func despertar(zona: int, michi: int) -> bool:
	despiertos[zona].append(michi)
	var raza := RAZAS[ZONAS[zona].razas[michi]]
	if cuantos(raza.raza) < raza.nivel_maximo:
		niveles[raza.id] = nivel(raza.id) + 1
		cambio.emit()
		comprada.emit(raza.id)
		guardar()
		return true
	carino[raza.raza] += 1
	cambio.emit()
	guardar()
	return false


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

## Los michis que tienes de una raza. Empiezas sin ninguno: hay que amasar para el primero.
func cuantos(raza: int) -> int:
	return nivel(RAZAS[raza].id)

func total_michis() -> int:
	var total := 0
	for raza in RAZAS.size():
		total += cuantos(raza)
	return total

func lugares() -> int:
	return mini(LUGARES_INICIALES + LUGARES_POR_MESA * nivel(&"mesa"), MAX_LUGARES)

## Por qué todavía no se puede comprar aunque alcance el dinero; vacío si sí se puede.
func candado(mejora: Mejora) -> String:
	if mejora is Raza:
		return "No se vende: duerme en el callejón, el mercado o la fábrica. Despiértalo con tortillas." if mejora.rareza >= 2 else ""
	if total_michis() == 0 and mejora.pestana in [1, 3]:
		return "Primero adopta tu primer michi: todavía amasas tú solo."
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
		&"compania": return "+%d%% a cada vecino" % roundi(compania() * 100.0)
		&"prensa": return "%d tortillas extra" % prensa()
		&"suerte": return "premio x%.2f" % suerte()
		&"encanto": return "+%d%% a cada vecino" % roundi(encanto() * 100.0)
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
		"montones": montones, "despiertos": despiertos, "abiertas": abiertas, "carino": carino,
		"produccion": produccion_equipo,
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
	produccion_equipo = datos.get("produccion", 0.0)
	for raza in mini(datos.get("carino", []).size(), RAZAS.size()):
		carino[raza] = int(datos.carino[raza])
	for zona in ZONAS.size():
		if datos.has("montones") and zona < datos.montones.size():
			montones[zona] = datos.montones[zona]
			abiertas[zona] = datos.abiertas[zona]
			despiertos[zona] = datos.despiertos[zona].map(func(n: float) -> int: return int(n))
	# Antes los callejeros trabajaban en su zona: ahora vuelven a dormir para unirse a tu equipo,
	# y lo que juntaron pasa al plato.
	if datos.has("montones") and not datos.has("carino"):
		for zona in ZONAS.size():
			en_plato += floorf(montones[zona] * ZONAS[zona].valor_tortilla)
			montones[zona] = 0.0
			despiertos[zona] = []
	for id: String in datos.get("niveles", {}):
		niveles[StringName(id)] = int(datos.niveles[id])
	_actualizar_partida_vieja()
	# Antes el primer naranja era regalado: los que ya están en la cocina cuentan como comprados.
	for raza in RAZAS:
		var hay := michis.filter(func(m: Dictionary) -> bool: return int(m.raza) == raza.raza).size()
		if hay > nivel(raza.id):
			niveles[raza.id] = hay
	for michi: Dictionary in michis:
		activos[int(michi.raza)] += int(michi.en_mesa)
	if produccion_equipo == 0.0:
		_estimar_produccion()
	_producir_fuera(Time.get_unix_time_from_system() - float(datos.get("cuando", 0.0)))


## Antes había una sola mejora "michi" para todos los colores.
func _actualizar_partida_vieja() -> void:
	if not niveles.erase(&"michi"):
		return
	for i in range(1, michis.size()):
		var id := RAZAS[int(michis[i].raza)].id
		niveles[id] = nivel(id) + 1


## Para partidas que no guardaban la producción: cada michi en mesa, sin vecinos.
func _estimar_produccion() -> void:
	for michi: Dictionary in michis:
		if michi.get("en_mesa", false):
			produccion_equipo += tortillas_por_segundo(completar_ficha(michi), [])


## Los michis en mesas siguen trabajando a medias mientras no juegas.
func _producir_fuera(segundos: float) -> void:
	if segundos < 60.0:
		return
	segundos = minf(segundos, MAX_HORAS_FUERA * 3600.0) * RENDIMIENTO_FUERA
	var hechas := floorf(produccion() * segundos)
	en_plato += hechas
	regalo_fuera = hechas
