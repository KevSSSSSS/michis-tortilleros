class_name TomaMonton
extends Area3D
## La parte del montón que se puede tocar para llenarse las manos.

@onready var _zona: Zona = get_parent().get_parent()


func aviso(jugador: Jugador) -> String:
	var hay := floorf(Partida.montones[_zona.indice])
	if hay < 1.0:
		return "Aquí caen las tortillas de los michis despiertos"
	if jugador.cargado:
		return "Suelta al michi para tomar tortillas"
	if Partida.en_manos >= Partida.capacidad():
		return "Ya no te caben más"
	return "[E] Tomar %s (%s)" % [_zona.datos.tortilla, Numeros.texto(hay)]


func clic(jugador: Jugador) -> void:
	usar(jugador)


func usar(jugador: Jugador) -> void:
	if not jugador.cargado and Partida.tomar_de(_zona.indice) > 0.0:
		jugador.sonar_tortilla()
