class_name Tienda
extends CanvasLayer
## Tienda que se abre y cierra con Tab. El juego sigue corriendo atrás.

signal abierta
signal cerrada
signal siesta_pedida

var _filas := {}
var _confirmando := false

@onready var _lista: VBoxContainer = %Lista
@onready var _fila_base: Control = %FilaBase
@onready var _siesta: Button = %Siesta


func _ready() -> void:
	hide()
	for mejora in Partida.MEJORAS:
		_agregar_fila(mejora)
	_fila_base.hide()
	_siesta.pressed.connect(_al_pedir_siesta)
	%Cerrar.pressed.connect(alternar)
	Partida.cambio.connect(_actualizar)


## Se atiende antes que la interfaz, porque Tab también cambia de botón.
func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"tienda") or (visible and evento.is_action_pressed(&"ui_cancel")):
		alternar()
		get_viewport().set_input_as_handled()


func alternar() -> void:
	visible = not visible
	_confirmando = false
	_actualizar()
	if visible:
		abierta.emit()
	else:
		cerrada.emit()


func _agregar_fila(mejora: Mejora) -> void:
	var fila: Control = _fila_base.duplicate()
	_lista.add_child(fila)
	fila.show()
	fila.get_node("Textos/Descripcion").text = mejora.descripcion
	fila.get_node("Comprar").pressed.connect(Partida.comprar.bind(mejora))
	_filas[mejora] = fila


func _actualizar() -> void:
	if not visible:
		return
	%DineroTienda.text = Numeros.dinero(floorf(Partida.dinero))
	for mejora: Mejora in _filas:
		var fila: Control = _filas[mejora]
		var boton: Button = fila.get_node("Comprar")
		fila.get_node("Textos/Nombre").text = "%s   nivel %d" % [mejora.nombre, Partida.nivel(mejora.id)]
		boton.text = "Máximo" if Partida.al_maximo(mejora) else Numeros.dinero(Partida.costo(mejora))
		boton.disabled = not Partida.puede_comprar(mejora)
	_actualizar_siesta()


func _actualizar_siesta() -> void:
	var premio := Partida.bigotes_por_siesta()
	_siesta.disabled = premio == 0
	if premio == 0:
		%TextoSiesta.text = "Gana %s en esta ronda para mandar a todos a dormir y recibir bigotes dorados (llevas %s)." % [Numeros.dinero(Partida.META_SIESTA), Numeros.dinero(floorf(Partida.ganado))]
		_siesta.text = "La Siesta"
	else:
		%TextoSiesta.text = "Pierdes dinero, michis y mejoras, pero ganas %d bigotes dorados: +%d%% de ganancias para siempre." % [premio, roundi(premio * Partida.BONO_BIGOTE * 100.0)]
		_siesta.text = "¿Seguro? Toca otra vez" if _confirmando else "La Siesta"


func _al_pedir_siesta() -> void:
	if not _confirmando:
		_confirmando = true
		_actualizar_siesta()
		return
	siesta_pedida.emit()
