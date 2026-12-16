extends SceneTree
## Juega una partida con las fórmulas reales para revisar el ritmo de compras.
## Uso: godot --headless --path . --script herramientas/simular_partida.gd -- --partida=user://simulacion.json
##
## Supone un jugador activo: hace clics, lleva tortillas cuando vale la pena
## y compra lo que más rápido se paga, incluidos los callejeros y las rejas.

const CLICS_POR_SEGUNDO := 3.0
const VIAJE := 13.0 ## Segundos de ida y vuelta al contenedor.
const LIMITE := 8.0 * 3600.0

var P: Node


func _initialize() -> void:
	P = root.get_node("Partida")
	if P._ruta == P.RUTA:
		printerr("Falta --partida=ruta: la simulación borraría la partida real.")
		quit(1)
		return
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
	var compras := 0
	while t < LIMITE and not P.zona_completa(2):
		# Un viaje: espera a juntar lo que cabe (hasta 40 segundos), lo lleva y lo cobra.
		var viaje: float = VIAJE / P.velocidad_jugador()
		var ciclo: float = viaje + clampf(P.capacidad() / _hechas(), 2.0, 40.0)
		t += ciclo
		P.ganar(_ingreso() * ciclo)
		while true:
			var mejor := _mejor_compra()
			if mejor.is_empty() or P.dinero < mejor.costo:
				break
			P.dinero -= mejor.costo
			_aplicar(mejor.que, 1)
			compras += 1
			peor = maxf(peor, t - ultima)
			if mejor.que is not int or P.despiertos[mejor.que].size() % 20 == 0:
				var nombre: String = ("%s: %d michis" % [P.ZONAS[mejor.que].nombre, P.despiertos[mejor.que].size()]) if mejor.que is int else (mejor.que.nombre if mejor.que is Mejora else mejor.que)
				print("%5.1f min (+%3d s) %-26s $%s  gana %s/s" % [t / 60.0, t - ultima, nombre, Numeros.texto(mejor.costo), Numeros.dinero(_ingreso())])
			ultima = t
	print("FIN a los %.0f min, ganado %s, %d compras, bigotes +%d, espera más larga %d s" % [t / 60.0, Numeros.dinero(P.ganado), compras, P.bigotes_por_siesta(), peor])


## Suma o quita un nivel, un callejero (int) o una reja ("1").
func _aplicar(que: Variant, cuanto: int) -> void:
	if que is Mejora:
		P.niveles[que.id] = P.nivel(que.id) + cuanto
		if que is Raza:
			P.activos[que.raza] += cuanto
	elif que is int:
		if cuanto > 0:
			P.despiertos[que].append(P.despiertos[que].size())
		else:
			P.despiertos[que].pop_back()
	else:
		P.abiertas[int(que)] = cuanto > 0


func _clics() -> float:
	return CLICS_POR_SEGUNDO * 0.5 * P.amasados_por_clic() / P.AMASADOS_POR_TORTILLA


func _hechas() -> float:
	var total: float = P.produccion() + _clics()
	for zona in P.ZONAS.size():
		total += P.produccion_zona(zona)
	return total


## Dinero por segundo. Lo que se puede mover es limitado y se lleva primero lo más valioso.
func _ingreso() -> float:
	var cabe: float = P.capacidad() / (VIAJE / P.velocidad_jugador() + 2.0) + P.capacidad() * P.nivel(&"repartidor") / 12.0
	var valor := 0.0
	for zona: int in [2, 1, 0, -1]:
		var hay: float = P.produccion_zona(zona) if zona >= 0 else P.produccion() + _clics()
		var mueve := minf(hay, cabe)
		cabe -= mueve
		valor += (mueve + 0.02 * (hay - mueve)) * P.valor_de(zona)
	return valor * P.precio_tortilla() + P.premio_dorado() / 52.0 * (1.0 + 0.35 * P.activos[3]) * 0.6


func _mejor_compra() -> Dictionary:
	var antes := _ingreso()
	var mejor := {}
	var mejor_tiempo := INF
	var opciones: Array = []
	for m: Mejora in P.RAZAS + P.MEJORAS:
		if not P.al_maximo(m) and P.candado(m).is_empty():
			opciones.append([m, P.costo(m)])
	for zona in P.ZONAS.size():
		if P.abiertas[zona] and not P.zona_completa(zona):
			# La comida cuesta lo que se deja de vender.
			opciones.append([zona, P.comida_para(zona) * P.precio_tortilla()])
		elif not P.abiertas[zona] and P.abiertas[zona - 1]:
			opciones.append([str(zona), P.ZONAS[zona].precio_entrada])
	for opcion: Array in opciones:
		_aplicar(opcion[0], 1)
		var mas := _ingreso() - antes
		_aplicar(opcion[0], -1)
		# Valen por lo que permiten después.
		if opcion[0] is String:
			mas = antes * 0.8
		elif opcion[0] is Mejora and opcion[0].id == &"mesa":
			mas = maxf(mas, antes * 0.35)
		var tiempo: float = maxf(opcion[1] - P.dinero, 0.0) / antes + opcion[1] / maxf(mas, 0.0001)
		if tiempo < mejor_tiempo:
			mejor_tiempo = tiempo
			mejor = {"que": opcion[0], "costo": opcion[1]}
	return mejor
