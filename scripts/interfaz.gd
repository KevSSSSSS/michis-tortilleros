class_name Interfaz
extends CanvasLayer
## Dinero, tortillas, avisos y la guía de los primeros pasos.

const DURACION_NOTICIA := 3.5

@onready var _noticias: VBoxContainer = %Noticias


func _ready() -> void:
	Partida.cambio.connect(_actualizar)
	_actualizar()


func poner_aviso(texto: String) -> void:
	%Aviso.text = texto

func poner_progreso(avance: float) -> void:
	%Progreso.value = avance

func poner_pausa(si: bool) -> void:
	%Pausa.visible = si

func poner_mira(si: bool) -> void:
	%Mira.visible = si


func noticia(texto: String) -> void:
	var linea: Label = %NoticiaBase.duplicate()
	linea.text = texto
	linea.show()
	_noticias.add_child(linea)
	if _noticias.get_child_count() > 4:
		_noticias.get_child(0).queue_free()
	var t := linea.create_tween()
	t.tween_interval(DURACION_NOTICIA)
	t.tween_property(linea, "modulate:a", 0.0, 0.5)
	t.tween_callback(linea.queue_free)


func _actualizar() -> void:
	%Dinero.text = Numeros.dinero(floorf(Partida.dinero))
	%Tortillas.text = "Plato: %s   ·   Manos: %s de %s" % [Numeros.texto(Partida.en_plato), Numeros.texto(Partida.en_manos), Numeros.texto(Partida.capacidad())]
	%Bigotes.visible = Partida.bigotes > 0
	%Bigotes.text = "Bigotes dorados: %d (+%d%%)" % [Partida.bigotes, roundi(Partida.bigotes * Partida.BONO_BIGOTE * 100.0)]
	%Guia.text = _siguiente_paso()


## Guía corta que desaparece cuando ya conoces el ciclo.
func _siguiente_paso() -> String:
	if Partida.bigotes > 0 or not Partida.niveles.is_empty():
		return ""
	if Partida.dinero >= 15.0:
		return "Presiona Tab y compra tu primera mejora"
	if Partida.en_manos >= 1.0:
		return "Abre la puerta azul y lleva las tortillas al contenedor"
	if Partida.en_plato >= 5.0:
		return "Toma las tortillas del plato con E"
	return "Haz clic en el michi para ayudarle a amasar"
