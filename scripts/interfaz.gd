class_name Interfaz
extends CanvasLayer
## Dinero, tortillas, avisos y la guía de los primeros pasos.

const DURACION_NOTICIA := 3.5

var _por_llegar := 0.0 ## Dinero de las monedas que siguen en el aire.
var _mostrado := 0.0

@onready var _noticias: VBoxContainer = %Noticias


func _ready() -> void:
	Partida.cambio.connect(_actualizar)
	_mostrado = Partida.dinero
	_actualizar()


func _process(delta: float) -> void:
	var meta := maxf(Partida.dinero - _por_llegar, 0.0)
	_mostrado = lerpf(_mostrado, meta, 1.0 - exp(-14.0 * delta))
	if absf(_mostrado - meta) < 0.5:
		_mostrado = meta
	%Dinero.text = Numeros.dinero(floorf(_mostrado))
	%EnPlato.text = Numeros.texto(floorf(Partida.total_guardadas()))


## Este dinero ya es tuyo, pero el marcador lo suma cuando llegue cada moneda.
func esperar_monedas(pago: float) -> void:
	_por_llegar += pago


func cobrar_moneda(valor: float) -> void:
	_por_llegar = maxf(_por_llegar - valor, 0.0)
	%MonedaDinero.saltar()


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
	%EnManos.text = "%s / %s" % [Numeros.texto(ceilf(Partida.en_manos)), Numeros.texto(Partida.capacidad())]
	%FilaBigotes.visible = Partida.bigotes > 0
	%Bigotes.text = "%d (+%d%%)" % [Partida.bigotes, roundi(Partida.bigotes * Partida.BONO_BIGOTE * 100.0)]
	%Guia.text = _siguiente_paso()


## Guía corta que desaparece cuando ya conoces el ciclo.
func _siguiente_paso() -> String:
	if Partida.bigotes > 0 or not Partida.despiertos[0].is_empty():
		return ""
	if Partida.total_michis() == 0:
		if Partida.dinero >= Partida.costo(Partida.RAZAS[0]):
			return "¡Ya te alcanza! Presiona Tab y adopta tu primer michi"
		if Partida.en_manos >= 1.0:
			return "Sal por la puerta y vende las tortillas en el carrito de la plaza"
		if Partida.en_plato >= 5.0:
			return "Toma las tortillas del plato con E"
		return "Haz clic en la masa de la barra para amasar tú mismo"
	if Partida.en_mesas == 0:
		return "Carga a tu michi con E y ponlo en la mesa para que amase"
	if not Partida.niveles.is_empty():
		if Partida.en_manos >= 1.0:
			return "En el callejón de la plaza duermen michis: mantén clic para despertarlos y se unen a tu equipo"
		return "Lleva tortillas al callejón para despertar michis nuevos"
	if Partida.dinero >= 12.0:
		return "Presiona Tab y compra una mejora"
	return "Haz clic en tu michi para ayudarle a amasar"
