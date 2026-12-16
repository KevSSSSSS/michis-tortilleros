class_name DatosZona
extends Resource
## Un campo de michis callejeros: cuántos hay, qué piden y qué hacen.

@export var nombre := ""
@export var cupo := 40 ## Debe coincidir con los lugares que caben; Zona avisa si no.
@export var precio_entrada := 0.0
@export var costo_base := 6.0 ## Comida que pide el primer michi.
@export var crecimiento := 1.08
@export var valor_tortilla := 1.0 ## Cuántas tortillas normales vale una de aquí.
@export var tortilla := "tortillas"
@export var tinte := Vector3.ONE


func comida(despiertos: int) -> float:
	return floorf(costo_base * pow(crecimiento, despiertos))
