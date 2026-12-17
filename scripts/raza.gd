class_name Raza
extends Mejora
## Un color de michi: cómo se ve, cuánto cuesta y qué sabe hacer.
## `raza` es su número; debe ser su posición en Partida.RAZAS.
## `nivel_maximo` es cuántos puedes tener; los repetidos se vuelven cariño.

@export_enum("Común", "Raro", "Épico", "Legendario") var rareza := 0

@export_group("Colores")
@export var base := Color.WHITE
@export var rayas := Color.GRAY
@export var claro := Color.WHITE
@export var ojo_claro := Color.GREEN
@export var ojo_oscuro := Color.DARK_GREEN
