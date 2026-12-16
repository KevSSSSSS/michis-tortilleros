class_name Mejora
extends Resource
## Algo que se compra en la tienda. Los precios se balancean en datos/mejoras sin tocar código.

enum Pestana { MICHIS, MESAS, JUGADOR, HABILIDADES }

@export var id: StringName
@export var nombre := ""
@export_multiline var descripcion := ""
@export var icono: Texture2D
@export var pestana := Pestana.MICHIS
@export var costo_base := 10.0
@export var crecimiento := 1.7 ## Cuánto se encarece con cada nivel.
@export var nivel_maximo := 20
@export var raza := -1 ## En habilidades: el color de michi que necesitas tener.


func costo(nivel: int) -> float:
	return floorf(costo_base * pow(crecimiento, nivel))
