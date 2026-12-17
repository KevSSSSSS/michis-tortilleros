class_name Inundacion
extends Monton
## Cuando el plato ya no puede, las tortillas invaden el piso de la cocina.

const MAXIMO := 3500
const PISO := Rect2(-2.8, -1.8, 5.6, 4.3)
## Por donde caminas la pila no sube más que hasta los tobillos.
const PASOS: Array[Rect2] = [
	Rect2(-2.95, 0.3, 2.2, 1.2), # De la puerta al tapete
	Rect2(-1.0, 0.75, 2.2, 1.4), # Frente a la mesa, donde esperan los michis nuevos
]
const ESTORBOS: Array[Rect2] = [Rect2(-3.0, 1.6, 1.2, 1.0), Rect2(2.35, 0.85, 0.7, 0.7)]
const MESA_GRANDE := Rect2(-1.1, -0.6, 2.2, 1.4)
const ALTO_PASO := 0.09
const ALTO_BAJO_MESA := 0.74
const ALTO_LIBRE := 1.25


func _ready() -> void:
	var mesas: Array[Rect2] = [MESA_GRANDE]
	for i in Principal.LUGARES_MESA.size():
		var p := Principal.LUGARES_MESA[i]
		var medida := Vector2(1.6, 1.3) if is_zero_approx(Principal.GIROS_MESA[i]) else Vector2(1.3, 1.6)
		mesas.append(Rect2(Vector2(p.x, p.z) - medida * 0.5, medida))
	var pilas: Array[Vector4] = []
	for f in int(PISO.size.y / (ENTRE_PILAS * 0.87)) + 1:
		for c in int(PISO.size.x / ENTRE_PILAS) + 1:
			var p := PISO.position + Vector2((c + (f & 1) * 0.5) * ENTRE_PILAS, f * ENTRE_PILAS * 0.87)
			if p.x > 2.82 or _dentro(ESTORBOS, p):
				continue
			var alto := ALTO_LIBRE
			if _dentro(PASOS, p):
				alto = ALTO_PASO
			elif _dentro(mesas, p):
				alto = ALTO_BAJO_MESA
			pilas.append(Vector4(p.x, 0.0, p.y, alto))
	preparar(pilas, Vector3(1.1, 0.0, -0.9), 0.22, MAXIMO, Vector3.ONE)
	Partida.cambio.connect(_actualizar)
	_actualizar()


func _dentro(zonas: Array[Rect2], punto: Vector2) -> bool:
	return zonas.any(func(zona: Rect2) -> bool: return zona.has_point(punto))


func _actualizar() -> void:
	mostrar(maxf(Partida.en_plato - Plato.MAX_VISIBLES, 0.0))
