extends SceneTree
## Juega una partida con las fórmulas reales para revisar el ritmo de compras.
## Uso: godot --headless --path . --script herramientas/simular_partida.gd -- --partida=user://simulacion.json
##
## Supone un jugador activo: hace clics, lleva tortillas cuando vale la pena, pone a trabajar
## a sus mejores michis y compra lo que más rápido se paga, incluidos los callejeros y las rejas.
## Los michis de cada mesa se cuentan como vecinos en fila: cada uno con el de antes y el de después.

const CLICS_POR_SEGUNDO := 3.0
const VIAJE := 13.0 ## Segundos de ida y vuelta al contenedor.
const LIMITE := 6.0 * 3600.0

var P: Node
var equipo: Array = [] ## Fichas de todos tus michis.


func _initialize() -> void:
	P = root.get_node("Partida")
	if P._ruta == P.RUTA:
		printerr("Falta --partida=ruta: la simulación borraría la partida real.")
		quit(1)
		return
	seed(7)
	for ronda: int in [1, 2, 3]:
		_jugar(ronda)
	quit()


func _jugar(ronda: int) -> void:
	P.dormir_siesta()
	equipo = [] # Empiezas solo: amasas tú hasta que alcanza para el primer michi.
	print("\n== Ronda %d, bigotes %d, cariño %s ==" % [ronda, P.bigotes, P.carino])
	var t := 0.0
	var ultima := 0.0
	var peor := 0.0
	var compras := 0
	_organizar()
	while t < LIMITE and not P.zona_completa(2):
		# Un viaje: espera a juntar lo que cabe (hasta 40 segundos), lo lleva y lo cobra.
		var viaje: float = VIAJE / P.velocidad_jugador()
		var ciclo: float = viaje + clampf(P.capacidad() / _hechas(), 2.0, 40.0)
		t += ciclo
		P.ganar(_ingreso() * ciclo)
		_aprender(ciclo)
		if int(t / 300.0) != int((t - ciclo) / 300.0) and OS.has_environment("SIM_DETALLE"):
			print("   %3d min: %s/s, precio %s, prod %.1f/s, cariño %s, niveles %s, mejoras %s" % [t / 60, Numeros.dinero(_ingreso()), Numeros.precio(P.precio_tortilla()), P.produccion(), P.carino, _trabajan().map(func(f: Dictionary) -> int: return f.nivel), P.niveles])
		while true:
			var mejor := _mejor_compra()
			if mejor.is_empty() or P.dinero < mejor.costo:
				break
			P.dinero -= mejor.costo
			var nombre := _aplicar(mejor.que)
			_organizar()
			compras += 1
			peor = maxf(peor, t - ultima)
			if not nombre.is_empty():
				print("%5.1f min (+%3d s) %-34s $%s  gana %s/s" % [t / 60.0, t - ultima, nombre, Numeros.texto(mejor.costo), Numeros.dinero(_ingreso())])
			ultima = t
	var niveles: Array = _trabajan().map(func(f: Dictionary) -> String: return "%s %d" % [P.RAZAS[f.raza].nombre.trim_prefix("Michi "), f.nivel])
	print("FIN a los %.0f min, ganado %s, %d compras, bigotes +%d, espera más larga %d s" % [t / 60.0, Numeros.dinero(P.ganado), compras, P.bigotes_por_siesta(), peor])
	print("    equipo: %s   cariño %s" % [", ".join(niveles), P.carino])


func _trabajan() -> Array:
	return equipo.slice(0, P.lugares())


func _vecinos(lista: Array, i: int) -> Array:
	return lista.slice(maxi(i - 1, 0), i).filter(func(_f: Dictionary) -> bool: return i % 3 != 0) + lista.slice(i + 1, i + 2).filter(func(_f: Dictionary) -> bool: return (i + 1) % 3 != 0)


## Pone a trabajar a los que más rinden y anota lo que producen.
func _organizar() -> void:
	equipo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return P.tortillas_por_segundo(a, []) > P.tortillas_por_segundo(b, []))
	var lista := _trabajan()
	# El Patrón y los grises en medio, para que tengan más vecinos.
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.raza == 4 or a.raza == 1) < int(b.raza == 4 or b.raza == 1))
	if lista.size() >= 3 and (lista[-1].raza == 4 or lista[-1].raza == 1):
		lista.insert(1, lista.pop_back())
	for i in lista.size():
		equipo[i] = lista[i]
	P.activos.fill(0)
	var total := 0.0
	P.vendedores = 0
	for i in lista.size():
		P.activos[lista[i].raza] += 1
		total += P.tortillas_por_segundo(lista[i], _vecinos(lista, i))
		P.vendedores += int(lista[i].especialidad == "vender")
	P.produccion_equipo = total


func _aprender(segundos: float) -> void:
	var lista := _trabajan()
	for i in lista.size():
		var ficha: Dictionary = lista[i]
		ficha.xp += P.rapidez(ficha, _vecinos(lista, i)) / P.ritmo() * segundos * (1.5 if ficha.mania == "Glotón" else 1.0)
		while ficha.nivel < P.NIVEL_MAXIMO and ficha.xp >= P.xp_para(ficha.nivel):
			ficha.xp -= P.xp_para(ficha.nivel)
			ficha.nivel += 1
		if ficha.nivel >= P.NIVEL_ESPECIALIDAD and ficha.especialidad.is_empty():
			ficha.especialidad = "vender" if i % 4 == 3 else "amasar"
	_organizar()


func _clics() -> float:
	return CLICS_POR_SEGUNDO * 0.5 * P.amasados_por_clic() / P.AMASADOS_POR_TORTILLA


func _hechas() -> float:
	return P.produccion() + _clics()


## Dinero por segundo: lo que se alcanza a llevar, más las doradas.
func _ingreso() -> float:
	var cabe: float = P.capacidad() / (VIAJE / P.velocidad_jugador() + 2.0) + P.capacidad() * P.nivel(&"repartidor") / 12.0
	var hay := _hechas()
	var mueve := minf(hay, cabe)
	return (mueve + 0.02 * (hay - mueve)) * P.precio_tortilla() + P.premio_dorado() / 52.0 * (1.0 + 0.35 * P.activos[3]) * 0.6


## Qué callejero conviene despertar en cada zona: el que menos pide.
func _callejeros() -> Array:
	var lista := []
	for zona in P.ZONAS.size():
		if not P.abiertas[zona] or P.zona_completa(zona):
			continue
		var mejor := -1
		for i in P.ZONAS[zona].razas.size():
			if not i in P.despiertos[zona] and (mejor < 0 or P.comida_para(zona, i) < P.comida_para(zona, mejor)):
				mejor = i
		lista.append([zona, mejor])
	return lista


## Aplica una compra y devuelve cómo deshacerla y su nombre.
func _aplicar(que: Variant) -> String:
	if que is Raza:
		P.niveles[que.id] = P.nivel(que.id) + 1
		equipo.append(P.nueva_ficha(que.raza))
		return que.nombre
	if que is Mejora:
		P.niveles[que.id] = P.nivel(que.id) + 1
		return que.nombre if que.id in [&"mesa", &"repartidor"] else ""
	if que is Array:
		var raza: Raza = P.RAZAS[P.ZONAS[que[0]].razas[que[1]]]
		P.despiertos[que[0]].append(que[1])
		if P.cuantos(raza.raza) < raza.nivel_maximo:
			P.niveles[raza.id] = P.nivel(raza.id) + 1
			equipo.append(P.nueva_ficha(raza.raza))
			return "%s: llega %s" % [P.ZONAS[que[0]].nombre, raza.nombre.to_lower()]
		P.carino[raza.raza] += 1
		return "%s: cariño %s" % [P.ZONAS[que[0]].nombre, raza.nombre.to_lower()] if P.zona_completa(que[0]) else ""
	P.abiertas[int(que)] = true
	return "Reja de %s" % P.ZONAS[int(que)].nombre


func _mejor_compra() -> Dictionary:
	var antes := _ingreso()
	var mejor := {}
	var mejor_tiempo := INF
	var opciones: Array = []
	for m: Mejora in P.RAZAS + P.MEJORAS:
		if not P.al_maximo(m) and P.candado(m).is_empty():
			opciones.append([m, P.costo(m)])
	for callejero: Array in _callejeros() if not equipo.is_empty() else []:
		# La comida cuesta lo que se deja de vender.
		opciones.append([callejero, P.comida_para(callejero[0], callejero[1]) * P.precio_tortilla()])
	for zona in range(1, P.ZONAS.size()):
		if not P.abiertas[zona] and P.zona_completa(zona - 1):
			opciones.append([str(zona), P.ZONAS[zona].precio_entrada])
	for opcion: Array in opciones:
		var mas := _ganancia(opcion[0], antes)
		var tiempo: float = maxf(opcion[1] - P.dinero, 0.0) / antes + opcion[1] / maxf(mas, 0.0001)
		if tiempo < mejor_tiempo:
			mejor_tiempo = tiempo
			mejor = {"que": opcion[0], "costo": opcion[1]}
	return mejor


## Cuánto sube el ingreso con una compra, probándola y deshaciéndola.
func _ganancia(que: Variant, antes: float) -> float:
	# Valen por lo que permiten después.
	if que is String:
		return antes * 0.8
	var guardado := [P.niveles.duplicate(), P.carino.duplicate(), P.despiertos.duplicate(true), equipo.duplicate()]
	_aplicar(que)
	_organizar()
	var mas := _ingreso() - antes
	P.niveles = guardado[0]
	P.carino = guardado[1]
	P.despiertos = guardado[2]
	equipo = guardado[3]
	_organizar()
	if que is Mejora and que.id == &"mesa":
		mas = maxf(mas, antes * 0.3)
	if que is Array:
		mas = maxf(mas, antes * 0.05) # Despertarlos también acerca la reja siguiente.
	return mas
