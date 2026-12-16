class_name Mejora
extends Resource
## Una mejora de la tienda. Los precios se balancean en datos/mejoras sin tocar código.

@export var id: StringName
@export var nombre := ""
@export_multiline var descripcion := ""
@export var costo_base := 10.0
@export var crecimiento := 1.7 ## Cuánto se encarece con cada nivel.
@export var nivel_maximo := 20


func costo(nivel: int) -> float:
	return floorf(costo_base * pow(crecimiento, nivel))
