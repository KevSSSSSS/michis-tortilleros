class_name Reja
extends Node3D
## Reja con precio: deja ver la zona que sigue y se abre al pagar.

signal abierta(zona: int)

@export var zona := 1

@onready var _hojas: Node3D = $Hojas
@onready var _forma: CollisionShape3D = $Hojas/Cuerpo/Forma
@onready var _letrero: Label3D = $Letrero
@onready var _sonido: AudioStreamPlayer3D = $Sonido


func _ready() -> void:
	var datos := Partida.ZONAS[zona]
	_letrero.text = "%s\n%s" % [datos.nombre, Numeros.dinero(datos.precio_entrada)]
	if Partida.abiertas[zona]:
		_hojas.hide()
		_letrero.hide()
		_forma.disabled = true


func aviso(_jugador: Jugador) -> String:
	if Partida.abiertas[zona]:
		return ""
	var datos := Partida.ZONAS[zona]
	var precio := Numeros.dinero(datos.precio_entrada)
	if Partida.dinero < datos.precio_entrada:
		return "%s cuesta %s. Te faltan %s" % [datos.nombre, precio, Numeros.dinero(ceilf(datos.precio_entrada - Partida.dinero))]
	return "[E] Abrir %s por %s" % [datos.nombre, precio]


func usar(_jugador: Jugador) -> void:
	if not Partida.abrir_zona(zona):
		return
	_sonido.play()
	_forma.set_deferred("disabled", true)
	_letrero.hide()
	var t := create_tween()
	t.tween_property(_hojas, "position:y", -2.6, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_hojas.hide)
	abierta.emit(zona)
