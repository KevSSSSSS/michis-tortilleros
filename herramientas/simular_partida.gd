extends SceneTree
## Juega una partida con las fórmulas reales para revisar el ritmo de compras.
## Uso: godot --headless --path . --script herramientas/simular_partida.gd -- --partida=user://simulacion.json
##
## Supone un jugador activo: hace clics, lleva tortillas cuando vale la pena
## y compra lo que más rápido se paga.

const CLICS_POR_SEGUNDO := 3.0
const VIAJE := 13.0 ## Segundos de ida y vuelta al contenedor.
const LIMITE := 3.0 * 3600.0

var P: Node


func _initialize() -> void:
	P = root.get_node("Partida")
	for ronda: int in [1, 2, 3]:
		_jugar(ronda)
	quit()


func _jugar(ronda: int) -> void:
	P.dormir_siesta()
	print("\n== Ronda %d, bigotes %d ==" % [ronda, P.bigotes])
	P.activos[0] = 1
	var t := 0.0
	var ultima := 0.0
	var peor := 0.0
	var reparto := 0.0
	while t < LIMITE and P.ganado < P.META_SIESTA * 9.0:
		# Amasa hasta llenar las manos (o 40 segundos) y hace un viaje.
		var viaje: float = VIAJE / P.velocidad_jugador()
		var espera := 0.0
		while P.en_plato < P.capacidad() and espera < 40.0:
			P.en_plato += P.produccion() + CLICS_POR_SEGUNDO * P.amasados_por_clic() / P.AMASADOS_POR_TORTILLA
			espera += 1.0
		P.en_plato += P.produccion() * viaje
		t += espera + viaje
		P.tomar_del_plato()
		P.entregar()
		P.ganar(P.premio_dorado() * (espera + viaje) / 52.0 * (1.0 + 0.35 * P.activos[3]) * 0.6)
		reparto += (espera + viaje) / 12.0 * P.nivel(&"repartidor")
		P.vender_del_plato(P.capacidad() * reparto)
		reparto = 0.0
		while true:
			var mejor := _mejor_compra(espera + viaje)
			if mejor == null or not P.puede_comprar(mejor):
				break
			var costo: float = P.costo(mejor)
			P.comprar(mejor)
			if mejor is Raza:
				P.activos[mejor.raza] += 1
			peor = maxf(peor, t - ultima)
			print("%5.1f min  (+%3d s)  %-22s nivel %2d  $%s   gana %.1f/s" % [t / 60.0, t - ultima, mejor.nombre, P.nivel(mejor.id), Numeros.texto(costo), _ingreso(espera + viaje)])
			ultima = t
	print("Siesta a los %.0f min, ganado %s, bigotes +%d, espera más larga %d s" % [t / 60.0, Numeros.dinero(P.ganado), P.bigotes_por_siesta(), peor])


## Ingreso aproximado por segundo: lo que se hace, limitado por lo que se alcanza a llevar.
func _ingreso(_ciclo: float) -> float:
	var hechas: float = P.produccion() + CLICS_POR_SEGUNDO * 0.6 * P.amasados_por_clic() / P.AMASADOS_POR_TORTILLA
	var viaje: float = VIAJE / P.velocidad_jugador()
	var llevar: float = P.capacidad() / (viaje + minf(P.capacidad() / hechas, 40.0))
	llevar += P.capacidad() * P.nivel(&"repartidor") / 12.0
	return (minf(hechas, llevar) + 0.02 * hechas) * P.precio_tortilla() + P.premio_dorado() / 52.0 * (1.0 + 0.35 * P.activos[3]) * 0.6


func _mejor_compra(ciclo: float) -> Mejora:
	var antes := _ingreso(ciclo)
	var mejor: Mejora = null
	var mejor_tiempo := INF
	var opciones: Array = P.RAZAS + P.MEJORAS
	for m: Mejora in opciones:
		if P.al_maximo(m) or not P.candado(m).is_empty():
			continue
		P.niveles[m.id] = P.nivel(m.id) + 1
		if m is Raza:
			P.activos[m.raza] += 1
		var mas := _ingreso(ciclo) - antes
		if m.id == &"mesa":
			mas = maxf(mas, antes * 0.35) # Su valor son los michis que caben después.
		if m is Raza:
			P.activos[m.raza] -= 1
		P.niveles[m.id] -= 1
		# Tiempo para juntar el dinero más tiempo para recuperarlo.
		var costo: float = P.costo(m)
		var tiempo := maxf(costo - P.dinero, 0.0) / antes + costo / maxf(mas, 0.0001)
		if tiempo < mejor_tiempo:
			mejor_tiempo = tiempo
			mejor = m
	return mejor
