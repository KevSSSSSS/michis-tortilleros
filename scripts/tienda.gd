class_name Tienda
extends CanvasLayer
## Tienda con iconos y pestañas. Se abre y cierra con Tab; el juego sigue corriendo atrás.

signal abierta
signal cerrada
signal siesta_pedida

const COLOR_ALCANZA := Color(0.16, 0.45, 0.30)
const COLOR_FALTA := Color(0.72, 0.28, 0.18)

var _tarjetas := {} ## Mejora -> su tarjeta
var _pestana := Mejora.Pestana.MICHIS
var _elegida: Mejora
var _confirmando := false

@onready var _rejilla: GridContainer = %Rejilla
@onready var _base: Button = %TarjetaBase
@onready var _siesta: Button = %Siesta


func _ready() -> void:
	hide()
	for mejora: Mejora in Partida.RAZAS:
		_agregar_tarjeta(mejora)
	for mejora in Partida.MEJORAS:
		_agregar_tarjeta(mejora)
	_base.hide()
	for i in %Pestanas.get_child_count():
		(%Pestanas.get_child(i) as Button).pressed.connect(_cambiar_pestana.bind(i))
	_siesta.pressed.connect(_al_pedir_siesta)
	%Cerrar.pressed.connect(alternar)
	Partida.cambio.connect(_actualizar)
	_cambiar_pestana(Mejora.Pestana.MICHIS)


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


func _agregar_tarjeta(mejora: Mejora) -> void:
	var tarjeta: Button = _base.duplicate()
	_rejilla.add_child(tarjeta)
	tarjeta.get_node("Todo/Icono").texture = mejora.icono
	tarjeta.get_node("Todo/Nombre").text = mejora.nombre
	tarjeta.pressed.connect(_al_tocar.bind(mejora))
	tarjeta.mouse_entered.connect(_elegir.bind(mejora))
	_tarjetas[mejora] = tarjeta


func _cambiar_pestana(cual: Mejora.Pestana) -> void:
	_pestana = cual
	_elegida = null
	for i in %Pestanas.get_child_count():
		(%Pestanas.get_child(i) as Button).set_pressed_no_signal(i == cual)
	for mejora: Mejora in _tarjetas:
		_tarjetas[mejora].visible = mejora.pestana == cual
		if _elegida == null and mejora.pestana == cual:
			_elegida = mejora
	_actualizar()


func _elegir(mejora: Mejora) -> void:
	_elegida = mejora
	_actualizar_detalle()


func _al_tocar(mejora: Mejora) -> void:
	_elegir(mejora)
	var icono: Control = _tarjetas[mejora].get_node("Todo/Icono")
	icono.pivot_offset = icono.size * 0.5
	var t := icono.create_tween()
	if Partida.comprar(mejora):
		icono.scale = Vector2.ONE * 1.3
		t.tween_property(icono, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	else:
		# No alcanza o está bloqueada: dice que no con la cabeza.
		for giro: float in [0.16, -0.16, 0.08, 0.0]:
			t.tween_property(icono, "rotation", giro, 0.06)


func _actualizar() -> void:
	if not visible:
		return
	%DineroTienda.text = Numeros.dinero(floorf(Partida.dinero))
	%Lugares.text = "Trabajan %d de %d lugares   ·   Tienes %d michis" % [Partida.en_mesas, Partida.lugares(), Partida.total_michis()]
	for mejora: Mejora in _tarjetas:
		if mejora.pestana == _pestana:
			_actualizar_tarjeta(mejora)
	_actualizar_detalle()
	_actualizar_siesta()


func _actualizar_tarjeta(mejora: Mejora) -> void:
	var tarjeta: Button = _tarjetas[mejora]
	var lleno := Partida.al_maximo(mejora)
	var bloqueada := not Partida.candado(mejora).is_empty() and not lleno
	var nivel := Partida.cuantos(mejora.raza) if mejora is Raza else Partida.nivel(mejora.id)
	var precio: Label = tarjeta.get_node("Todo/Precio/Cantidad")
	tarjeta.get_node("Nivel").visible = nivel > 0
	tarjeta.get_node("Nivel/Numero").text = str(nivel)
	tarjeta.get_node("Candado").visible = bloqueada
	tarjeta.get_node("Todo/Precio/Moneda").visible = not lleno
	tarjeta.get_node("Todo/Icono").modulate.a = 0.45 if bloqueada else 1.0
	precio.text = "Máximo" if lleno else Numeros.texto(Partida.costo(mejora))
	if mejora is Raza and mejora.rareza >= 2 and not lleno:
		precio.text = Partida.RAREZAS[mejora.rareza]
		tarjeta.get_node("Todo/Precio/Moneda").hide()
	precio.add_theme_color_override(&"font_color", COLOR_ALCANZA if lleno or Partida.dinero >= Partida.costo(mejora) else COLOR_FALTA)


func _actualizar_detalle() -> void:
	%DetalleIcono.texture = _elegida.icono
	%DetalleNombre.text = _elegida.nombre
	if _elegida is Raza:
		var raza: Raza = _elegida
		%DetalleNombre.text += "  (%s, tienes %d de %d)" % [Partida.RAREZAS[raza.rareza], Partida.cuantos(raza.raza), raza.nivel_maximo]
	%DetalleTexto.text = _elegida.descripcion
	var candado := "" if Partida.al_maximo(_elegida) else Partida.candado(_elegida)
	%DetalleEfecto.text = Partida.efecto(_elegida) if candado.is_empty() else candado
	%DetalleEfecto.add_theme_color_override(&"font_color", COLOR_ALCANZA if candado.is_empty() else COLOR_FALTA)


func _actualizar_siesta() -> void:
	var premio := Partida.bigotes_por_siesta()
	_siesta.disabled = premio == 0
	if premio == 0:
		%TextoSiesta.text = "Gana %s en esta ronda para mandar a todos a dormir y recibir bigotes dorados (llevas %s)." % [Numeros.dinero(Partida.META_SIESTA), Numeros.dinero(floorf(Partida.ganado))]
		_siesta.text = "La Siesta"
	else:
		%TextoSiesta.text = "Pierdes dinero, michis, zonas y mejoras, pero ganas %s: +%d%% de ganancias para siempre." % ["1 bigote dorado" if premio == 1 else "%d bigotes dorados" % premio, roundi(premio * Partida.BONO_BIGOTE * 100.0)]
		_siesta.text = "¿Seguro? Toca otra vez" if _confirmando else "La Siesta"


func _al_pedir_siesta() -> void:
	if not _confirmando:
		_confirmando = true
		_actualizar_siesta()
		return
	siesta_pedida.emit()
