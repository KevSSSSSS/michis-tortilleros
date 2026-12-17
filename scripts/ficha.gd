class_name Ficha
extends CanvasLayer
## La ficha de un michi: quién es, cómo va y por qué amasa como amasa.
## Aquí se le elige especialidad. Se abre con F mirando a un michi.

signal abierta
signal cerrada

const CREMA := Color(1.0, 0.96, 0.88)
const CAFE := Color(0.3, 0.14, 0.07)
const VERDE := Color(0.16, 0.45, 0.30)
const GRIS := Color(0.45, 0.4, 0.36)

var _michi: Michi
var _hasta_actualizar := 0.0
var _titulo: Label
var _rareza: Label
var _nivel: Label
var _barra: ProgressBar
var _carino: Label
var _mania: Label
var _especialidad: Label
var _botones := {}
var _razones: Label


func _ready() -> void:
	layer = 5
	hide()
	var fondo := ColorRect.new()
	fondo.color = Color(0.1, 0.05, 0.02, 0.45)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var panel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = CAFE
	estilo.set_border_width_all(5)
	estilo.set_corner_radius_all(22)
	estilo.set_content_margin_all(28)
	panel.add_theme_stylebox_override(&"panel", estilo)
	panel.custom_minimum_size = Vector2(560, 0)
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override(&"separation", 10)
	panel.add_child(caja)

	_titulo = _texto(caja, 40, CAFE)
	_rareza = _texto(caja, 22, CAFE)
	_nivel = _texto(caja, 22, CAFE)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size.y = 16
	_barra.show_percentage = false
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color(0.95, 0.6, 0.2)
	lleno.set_corner_radius_all(8)
	var vacio := lleno.duplicate()
	vacio.bg_color = Color(0.85, 0.78, 0.66)
	_barra.add_theme_stylebox_override(&"fill", lleno)
	_barra.add_theme_stylebox_override(&"background", vacio)
	caja.add_child(_barra)
	_carino = _texto(caja, 20, GRIS)
	_mania = _texto(caja, 20, GRIS)
	_especialidad = _texto(caja, 22, CAFE)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 8)
	caja.add_child(fila)
	for cual in Partida.ESPECIALIDADES:
		var boton := Button.new()
		boton.text = Partida.NOMBRE_ESPECIALIDAD[cual]
		boton.toggle_mode = true
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.custom_minimum_size.y = 44
		boton.add_theme_font_size_override(&"font_size", 20)
		boton.pressed.connect(_especializar.bind(cual))
		boton.mouse_entered.connect(func() -> void: _especialidad.text = "%s: %s" % [boton.text, Partida.TEXTO_ESPECIALIDAD[cual]])
		boton.mouse_exited.connect(_actualizar)
		fila.add_child(boton)
		_botones[cual] = boton
	_razones = _texto(caja, 19, GRIS)
	var cerrar := Button.new()
	cerrar.text = "Cerrar (F)"
	cerrar.custom_minimum_size.y = 44
	cerrar.add_theme_font_size_override(&"font_size", 20)
	cerrar.pressed.connect(ocultar)
	caja.add_child(cerrar)


func _texto(padre: Control, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_font_size_override(&"font_size", tamano)
	etiqueta.add_theme_color_override(&"font_color", color)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	padre.add_child(etiqueta)
	return etiqueta


func mostrar(michi: Michi) -> void:
	_michi = michi
	show()
	_actualizar()
	abierta.emit()


func ocultar() -> void:
	if not visible:
		return
	hide()
	cerrada.emit()


func _input(evento: InputEvent) -> void:
	if visible and (evento.is_action_pressed(&"ficha") or evento.is_action_pressed(&"ui_cancel")):
		ocultar()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_hasta_actualizar -= delta
	if _hasta_actualizar <= 0.0:
		_hasta_actualizar = 0.25
		_actualizar()


func _especializar(cual: String) -> void:
	if _michi.ficha.nivel >= Partida.NIVEL_ESPECIALIDAD:
		_michi.ficha.especialidad = cual
	_actualizar()


func _actualizar() -> void:
	if not is_instance_valid(_michi):
		ocultar()
		return
	var ficha := _michi.ficha
	var raza := Partida.RAZAS[_michi.raza]
	_titulo.text = ficha.nombre
	_rareza.text = "%s · %s" % [raza.nombre, Partida.RAREZAS[raza.rareza]]
	_rareza.add_theme_color_override(&"font_color", Partida.COLORES_RAREZA[raza.rareza])
	if ficha.nivel >= Partida.NIVEL_MAXIMO:
		_nivel.text = "Nivel %d (máximo)" % ficha.nivel
		_barra.value = 1.0
	else:
		var falta := Partida.xp_para(ficha.nivel)
		_nivel.text = "Nivel %d   ·   %d de %d amasados para el siguiente" % [ficha.nivel, floori(ficha.xp), falta]
		_barra.max_value = falta
		_barra.value = ficha.xp
	var carino: int = Partida.carino[_michi.raza]
	_carino.text = "Cariño de su raza: %d (+%d%%). Sube al despertar callejeros repetidos." % [carino, roundi(carino * Partida.BONO_CARINO * 100.0)]
	_mania.text = "Manía: %s. %s" % [ficha.mania, Partida.TEXTO_MANIA[ficha.mania]]
	var puede: bool = ficha.nivel >= Partida.NIVEL_ESPECIALIDAD
	if ficha.especialidad.is_empty():
		_especialidad.text = "Elige su especialidad:" if puede else "Especialidad: se elige en el nivel %d" % Partida.NIVEL_ESPECIALIDAD
	else:
		_especialidad.text = "Especialidad: %s. %s" % [Partida.NOMBRE_ESPECIALIDAD[ficha.especialidad], Partida.TEXTO_ESPECIALIDAD[ficha.especialidad]]
	for cual: String in _botones:
		_botones[cual].disabled = not puede
		_botones[cual].set_pressed_no_signal(ficha.especialidad == cual)
	var razones := []
	var total := Partida.rapidez(ficha, _michi.vecinos, razones)
	if not _michi.en_mesa:
		_razones.text = "Está descansando: ponlo en una mesa para que trabaje."
	elif razones.is_empty():
		_razones.text = "Amasa a su ritmo normal. Ponlo junto a otros michis para buscar combinaciones."
	else:
		_razones.text = "Amasa x%.2f:\n%s" % [total, "\n".join(razones)]
