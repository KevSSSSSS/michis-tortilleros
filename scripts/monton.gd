class_name Monton
extends MultiMeshInstance3D
## Tortillas apiladas de verdad: entre más hay guardadas, más se ven.

const MALLA := preload("res://modelos/tortilla_simple.obj")
const SHADER := preload("res://shaders/monton.gdshader")
const GROSOR := 0.021
const ENTRE_PILAS := 0.345
const UNA_A_UNA := 0.6 ## Esta parte del máximo se muestra tortilla por tortilla.

var _maximo := 0


## Cada pila es Vector4(x, piso, z, altura máxima). Primero se llenan los lugares
## bajos y cercanos a `centro`, así la montaña crece como un cerro.
func preparar(pilas: Array[Vector4], centro: Vector3, pendiente: float, maximo: int, tinte: Vector3) -> void:
	var lugares: Array[Vector4] = []
	for pila in pilas:
		var lejos := Vector2(pila.x - centro.x, pila.z - centro.z).length() * pendiente + randf() * 0.12
		for i in int(pila.w / GROSOR):
			var torcida := Vector2.from_angle(randf() * TAU) * randf() * 0.014
			lugares.append(Vector4(pila.x + torcida.x, pila.y + i * GROSOR, pila.z + torcida.y, lejos + i * GROSOR))
	lugares.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.w < b.w)
	_maximo = mini(maximo, lugares.size())
	var datos := MultiMesh.new()
	datos.transform_format = MultiMesh.TRANSFORM_3D
	datos.mesh = MALLA
	datos.instance_count = _maximo
	for i in _maximo:
		var giro := Basis(Vector3.UP, randf() * TAU).rotated(Vector3.RIGHT, randf_range(-0.03, 0.03))
		datos.set_instance_transform(i, Transform3D(giro, Vector3(lugares[i].x, lugares[i].y, lugares[i].z)))
	datos.visible_instance_count = 0
	multimesh = datos
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("tinte", tinte)
	material_override = material


func mostrar(cantidad: float) -> void:
	var exactas := _maximo * UNA_A_UNA
	var ver := cantidad
	if cantidad > exactas:
		# Después sigue creciendo, cada vez más despacio.
		ver = exactas + (_maximo - exactas) * (1.0 - exp(-(cantidad - exactas) / (_maximo * 6.0)))
	multimesh.visible_instance_count = int(ver)


## Altura aproximada del montón, para que las tortillas caigan encima.
func altura() -> float:
	var ultima := multimesh.visible_instance_count - 1
	return multimesh.get_instance_transform(ultima).origin.y if ultima >= 0 else 0.0


## Pilas acomodadas en un círculo, como panal.
static func cerro(radio: float, alto: float) -> Array[Vector4]:
	var pilas: Array[Vector4] = []
	var filas := ceili(radio / (ENTRE_PILAS * 0.87))
	for f in range(-filas, filas + 1):
		for c in range(-filas - 1, filas + 2):
			var p := Vector2((c + (f & 1) * 0.5) * ENTRE_PILAS, f * ENTRE_PILAS * 0.87)
			if p.length() <= radio:
				pilas.append(Vector4(p.x, 0.0, p.y, alto))
	return pilas
