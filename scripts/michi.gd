class_name Michi
extends Node3D
## Un michi que amasa solo cuando está en una mesa; en otro lugar descansa.
## El jugador lo puede cargar, acariciar y apurar con clics.
## Todo el movimiento secundario (cuerpo, cabeza, cola) sale de resortes.

signal amasado(michi: Michi, por_clic: bool)
signal prensado(michi: Michi, tortillas: float)
signal ronroneo_iniciado(michi: Michi)
signal subio_nivel(michi: Michi)

const HOMBRO := Vector3(0.23, 0.66, 0.16)
const CUELLO := Vector3(0.0, 1.22, 0.14)
const LARGO_BRAZO := 0.63
const GROSOR_PATA := 0.075
const HUNDIDO := 0.17
const GUSTO_POR_CLIC := 0.14
const ESTIRADO := 0.32 ## Los gatos son líquidos: cuánto se alarga en brazos.

const BONO_RONRONEO := 3.0
const DURACION_DISTRACCION := 20.0
const PRESUMIR_CADA := 9.0 ## Cada cuánto anuncian su habilidad los que ayudan a todos.

@export var raza := 0
var ficha := {} ## Nombre, nivel, experiencia, manía y especialidad; ver Partida.nueva_ficha.
## Los pone la escena cada momento, según quién trabaja al lado.
var vecinos: Array = []
var rapidez := 1.0
var calmado := false ## Con un gris al lado no se distrae.
var durmiendo := false ## Solo el negro: su siesta.

var gusto := 0.0 ## De 0 a 1: qué tan contento está. Sube con clics y baja solo.

var cargado := false
var escala := 1.0
var en_mesa := true
var distraido := false
var ronroneo := 0.0 ## Segundos que le quedan al modo ronroneo.

var _listo := true
var carrera := 0.0 ## Segundos que le quedan a la carrera loca (naranja).
var _hasta_carrera := 0.0
var _hasta_dormir := Partida.DORMILON_DESPIERTO
var _para_prensa := 0
var _hasta_presumir := 0.0
var _destello := 0.0
var _hasta_amasar := 1.0
var _fin_distraccion := 0.0
var _capas := Pelaje.CAPAS
var _turno := 0
var _tiempo := 0.0
var _parpadeo := 0.0
var _hasta_parpadeo := 2.0
var _contento := false
var _ojos_felices := 0.0
var _presion: Array[float] = [0.0, 0.0]
var _puntos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _huella: Array[int] = [-1, -1]
var _tweens: Array[Tween] = [null, null]
var _tween_masa: Tween

var _cuerpo_aplaste := Resorte.new(3.4, 0.28)
var _cuerpo_giro := Resorte.new(2.6, 0.35)
var _cabeza_pos := Resorte.new(3.0, 0.30)
var _cabeza_giro := Resorte.new(1.8, 0.55)
var _cola_giro := Resorte.new(1.1, 0.30)

@onready var _cuerpo: Node3D = $Cuerpo
@onready var _cabeza: Node3D = $Cabeza
@onready var _brazos: Array[Node3D] = [$BrazoIzq, $BrazoDer]
@onready var _pelos: Array[Pelaje] = [$Cuerpo/Pelo, $Cuerpo/Cola, $Cabeza/Pelo, $BrazoIzq, $BrazoDer]
@onready var _masa: Masa = $Masa
@onready var _ojo: ShaderMaterial = $Cabeza/OjoIzq.material_override
@onready var _cola: ShaderMaterial = $Cuerpo/Cola.material_override
@onready var _sonido: SonidoMichi = $Sonido
@onready var _solido: StaticBody3D = $Solido
@onready var _tocable: Area3D = $AreaClic
@onready var _ovillo: Node3D = $Ovillo
@onready var _letrero: Label3D = $Letrero


func _ready() -> void:
	for lado in 2:
		_puntos[lado] = _punto_de_pata(lado, false)
	escala = global_basis.get_scale().x
	_vestir()
	_hasta_amasar = randf_range(0.5, 1.5)
	_hasta_carrera = randf_range(8.0, Partida.CARRERA_CADA)
	_hasta_presumir = randf_range(1.0, PRESUMIR_CADA)
	_hasta_dormir = randf_range(10.0, Partida.DORMILON_DESPIERTO)


func _vestir() -> void:
	var datos := Partida.RAZAS[raza]
	for malla in _pelos:
		var pelo: ShaderMaterial = malla.material_override
		pelo.set_shader_parameter("color_base", datos.base)
		pelo.set_shader_parameter("color_rayas", datos.rayas)
		pelo.set_shader_parameter("color_claro", datos.claro)
	_ojo.set_shader_parameter("piel", datos.base)
	_ojo.set_shader_parameter("iris_claro", datos.ojo_claro)
	_ojo.set_shader_parameter("iris_oscuro", datos.ojo_oscuro)


# --- Interacción del jugador ---

## "Tortillo, naranja común, nivel 2"
func titulo() -> String:
	var datos := Partida.RAZAS[raza]
	return "%s, %s %s, nivel %d" % [ficha.nombre, datos.nombre.to_lower().trim_prefix("michi "), Partida.RAREZAS[datos.rareza].to_lower(), ficha.nivel]


func aviso(jugador: Jugador) -> String:
	var hacer := "[Clic] Acariciar"
	if distraido:
		hacer = "[Clic] Quitarle el ovillo"
	elif durmiendo:
		hacer = "[Clic] Despertarlo"
	elif en_mesa:
		hacer = "[Clic] Amasar"
	if not jugador.manos_ocupadas():
		hacer += "   ·   [E] Cargar" + ("" if en_mesa else " y llevar a una mesa")
	return "%s\n%s   ·   [F] Ficha" % [titulo(), hacer]


func clic(_jugador: Jugador) -> void:
	if not _listo:
		return
	if distraido:
		atender()
		return
	if durmiendo:
		_despertar()
		return
	gusto = minf(gusto + GUSTO_POR_CLIC * (2.0 if ficha.mania == "Consentido" else 1.0), 1.0)
	if en_mesa:
		if gusto >= 1.0 and ronroneo <= 0.0:
			ronroneo = Partida.duracion_ronroneo()
			ronroneo_iniciado.emit(self)
		amasar(true)
	else:
		_cuerpo_aplaste.empujar(Vector3(0.0, -0.8, 0.0))
		_cabeza_giro.empujar(Vector3(0.6, 0.0, randf_range(-1.5, 1.5)))


func usar(jugador: Jugador) -> void:
	if _listo:
		jugador.tomar(self)


## Un ovillo cae en la masa y el michi deja de trabajar hasta que se lo quiten.
func distraer() -> void:
	distraido = true
	_fin_distraccion = DURACION_DISTRACCION
	_ovillo.show()


func atender() -> void:
	distraido = false
	_ovillo.hide()
	gusto = minf(gusto + 0.4, 1.0)
	_cabeza_pos.empujar(Vector3(0.0, 1.0, 0.0))


func puede_trabajar() -> bool:
	return en_mesa and _listo and not distraido


## Dormido sigue en su lugar de trabajo, pero no amasa.
func amasando() -> bool:
	return puede_trabajar() and not durmiendo


func _despertar() -> void:
	durmiendo = false
	_hasta_dormir = Partida.DORMILON_DESPIERTO
	_cabeza_pos.empujar(Vector3(0.0, 1.4, 0.0))


func _trabajar(delta: float) -> void:
	ronroneo = maxf(ronroneo - delta, 0.0)
	carrera = maxf(carrera - delta, 0.0)
	_actualizar_letrero(delta)
	if distraido:
		_ovillo.rotation.y += delta * 2.0
		_fin_distraccion -= delta
		if _fin_distraccion <= 0.0:
			distraido = false
			_ovillo.hide()
	if not puede_trabajar():
		return
	_usar_habilidad(delta)
	if durmiendo:
		return
	var ahora := rapidez
	if ronroneo > 0.0:
		ahora *= BONO_RONRONEO
	if carrera > 0.0:
		ahora *= Partida.CARRERA_VELOCIDAD
	if raza == 3:
		ahora *= Partida.DORMILON_VELOCIDAD
	_hasta_amasar -= delta * ahora
	if _hasta_amasar <= 0.0:
		_hasta_amasar = Partida.ritmo() * randf_range(0.9, 1.1)
		amasar(false)
		if raza == 2:
			_contar_prensa()


## El naranja corre por ratos, el negro duerme por ratos; gris y blanco presumen que ayudan.
func _usar_habilidad(delta: float) -> void:
	if raza == 3:
		_hasta_dormir -= delta
		if _hasta_dormir <= 0.0:
			durmiendo = not durmiendo
			_hasta_dormir = Partida.DORMILON_SIESTA if durmiendo else Partida.DORMILON_DESPIERTO
			_cuerpo_aplaste.empujar(Vector3(0.0, -1.2, 0.0))
	if raza == 0 and carrera <= 0.0:
		_hasta_carrera -= delta
		if _hasta_carrera <= 0.0:
			_hasta_carrera = Partida.CARRERA_CADA
			carrera = Partida.duracion_carrera()
			_cabeza_pos.empujar(Vector3(0.0, 1.6, 0.0))
	_hasta_presumir -= delta
	if _hasta_presumir > 0.0:
		return
	_hasta_presumir = PRESUMIR_CADA
	if vecinos.is_empty():
		return
	match raza:
		1: _anunciar("¡Ánimo! +%d%%" % roundi(Partida.compania() * 100.0))
		4: _anunciar("¡A trabajar! +%d%%" % roundi(Partida.encanto() * 100.0))


func _contar_prensa() -> void:
	_para_prensa += 1
	if _para_prensa < Partida.PRENSA_CADA:
		return
	_para_prensa = 0
	_cuerpo_aplaste.empujar(Vector3(0.0, -3.4, 0.0))
	_anunciar("¡Prensa! +%d" % int(Partida.prensa()))
	prensado.emit(self, Partida.prensa())


func _anunciar(texto: String) -> void:
	_destello = 1.4
	_letrero.text = texto
	_letrero.font_size = 40


func _actualizar_letrero(delta: float) -> void:
	_destello = maxf(_destello - delta, 0.0)
	var fijo := ""
	if distraido:
		fijo = "?"
	elif durmiendo:
		fijo = "Zzz"
	elif ronroneo > 0.0:
		fijo = "x%d" % int(BONO_RONRONEO)
	elif carrera > 0.0 and puede_trabajar():
		fijo = "¡Carrera loca!"
	_letrero.visible = not fijo.is_empty() or _destello > 0.0
	_letrero.modulate.a = 1.0 if not fijo.is_empty() else minf(_destello * 3.0, 1.0)
	_letrero.outline_modulate.a = _letrero.modulate.a
	if not fijo.is_empty():
		_letrero.text = fijo
		_letrero.font_size = 72 if fijo.length() < 4 else 44


## Lo levantan: guarda su masa y cuelga estirado hasta que lo coloquen.
func cargar() -> void:
	cargado = true
	_listo = false
	distraido = false
	_ovillo.hide()
	_solido.collision_layer = 0
	_tocable.collision_layer = 0
	for lado in 2:
		if _tweens[lado]:
			_tweens[lado].kill()
		_presion[lado] = 0.0
	_mover_masa(Vector3.ONE * 0.01, 0.12, Tween.TRANS_QUAD).tween_callback(_masa.hide)
	_cuerpo_aplaste.meta.y = ESTIRADO
	_cabeza_pos.empujar(Vector3(0.0, -1.2, 0.0))
	_cola_giro.empujar(Vector3(3.0, 0.0, 2.0))


## Baja a `lugar` (ya con su escala). Solo saca su masa si es una mesa.
func colocar(lugar: Transform3D, mesa: bool) -> void:
	cargado = false
	en_mesa = mesa
	_cuerpo_aplaste.meta.y = 0.0
	_solido.collision_layer = Jugador.CAPA_MUNDO
	_tocable.collision_layer = Jugador.CAPA_TOCABLE
	var t := create_tween()
	t.tween_property(self, "global_transform", lugar, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_aterrizar)


func _aterrizar() -> void:
	_cuerpo_aplaste.empujar(Vector3(0.0, -2.6, 0.0))
	_cabeza_pos.empujar(Vector3(0.0, -1.5, 0.0))
	gusto = minf(gusto + GUSTO_POR_CLIC, 1.0)
	if not en_mesa:
		_listo = true
		return
	_masa.show()
	_sonido.amasar(0)
	_mover_masa(Vector3.ONE, 0.35, Tween.TRANS_BACK).tween_property(self, "_listo", true, 0.0)


## Aparece ya instalado, sin animación (al comprar o al cargar la partida).
func instalar(lugar: Transform3D, mesa: bool) -> void:
	global_transform = lugar
	en_mesa = mesa
	_masa.visible = mesa
	_listo = true


func _mover_masa(tamano: Vector3, tiempo: float, curva: Tween.TransitionType) -> Tween:
	if _tween_masa:
		_tween_masa.kill()
	_tween_masa = create_tween()
	_tween_masa.tween_property(_masa, "scale", tamano, tiempo).set_trans(curva).set_ease(Tween.EASE_OUT)
	return _tween_masa


func amasar(por_clic: bool) -> void:
	var lado := _turno
	_turno = 1 - _turno
	var signo := -1.0 if lado == 0 else 1.0

	_puntos[lado] = _punto_de_pata(lado, true)
	_huella[lado] = _masa.nueva_huella(_puntos[lado])
	if _tweens[lado]:
		_tweens[lado].kill()
	var t := create_tween()
	_tweens[lado] = t
	t.tween_method(_presionar.bind(lado), _presion[lado], 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.07)
	t.tween_callback(_sonido.soltar.bind(lado))
	t.tween_method(_presionar.bind(lado), 1.0, 0.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_cuerpo_aplaste.empujar(Vector3(0.0, -1.1, 0.0))
	_cuerpo_giro.empujar(Vector3(0.55, 0.0, -signo * 1.0))
	_cabeza_pos.empujar(Vector3(signo * 0.25, -0.9, 0.35))
	_cabeza_giro.empujar(Vector3(0.9, 0.0, -signo * 1.1))
	_cola_giro.empujar(Vector3(signo * 2.5, 0.0, 1.0))
	_sonido.amasar(lado)
	amasado.emit(self, por_clic)
	if ficha.especialidad == "voltear" and randf() < Partida.VUELTA_POR_AMASADO:
		_anunciar("¡Vuelta!")
		prensado.emit(self, 1.0)
	_aprender()


## Cada amasado le da experiencia.
func _aprender() -> void:
	if ficha.nivel >= Partida.NIVEL_MAXIMO:
		return
	ficha.xp += 1.5 if ficha.mania == "Glotón" else 1.0
	if ficha.xp < Partida.xp_para(ficha.nivel):
		return
	ficha.xp -= Partida.xp_para(ficha.nivel)
	ficha.nivel += 1
	_anunciar("¡Nivel %d!" % ficha.nivel)
	_cabeza_pos.empujar(Vector3(0.0, 2.0, 0.0))
	subio_nivel.emit(self)


func _process(delta: float) -> void:
	_tiempo += delta
	_trabajar(delta)
	_ajustar_pelo()
	# En modo ronroneo se queda contento hasta que termina.
	gusto = 1.0 if ronroneo > 0.0 else move_toward(gusto, 0.0, delta * 0.16)
	_sonido.ronronear(gusto)

	# Cuerpo: respira, se aplasta y se ladea conservando el volumen.
	var respiro := sin(_tiempo * 2.1) * 0.012
	var alto := clampf(1.0 + _cuerpo_aplaste.avanzar(delta).y + respiro, 0.75, 1.5)
	var ancho := 1.0 / sqrt(alto)
	var giro := _cuerpo_giro.avanzar(delta)
	_cuerpo.basis = Basis.from_euler(giro) * Basis.from_scale(Vector3(ancho, alto, ancho))

	# Cabeza: sigue al cuerpo con retraso y mira al jugador.
	var mira := _mirar_jugador()
	_cabeza_giro.meta = Vector3(clampf(-mira.y * 0.6, -0.45, 0.3), clampf(mira.x * 0.8, -0.9, 0.9), sin(_tiempo * 0.7) * 0.04)
	_cabeza.position = _cuerpo.transform * CUELLO + _cabeza_pos.avanzar(delta)
	_cabeza.rotation = _cabeza_giro.avanzar(delta)
	_ojo.set_shader_parameter("mirada", (mira * Vector2(0.25, 0.2)).clampf(-0.16, 0.16))
	_ojo.set_shader_parameter("cerrado", _cerrar_ojos(delta))

	# Cola: vaivén lento, más vivo cuando está contento.
	_cola_giro.meta = Vector3(sin(_tiempo * (1.3 + gusto)) * 0.7, 0.0, sin(_tiempo * 0.8) * 0.3)
	var cola := _cola_giro.avanzar(delta)
	_cola.set_shader_parameter("curva", Vector2(cola.x, cola.z))

	for lado in 2:
		_mover_brazo(lado)


## Con muchos michis en el cuarto, los lejanos dibujan menos capas de pelo.
func _ajustar_pelo() -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var lejos := camara.global_position.distance_to(global_position)
	var cuantas := Pelaje.CAPAS if lejos < 1.4 else (9 if lejos < 2.4 else 6)
	if cuantas != _capas:
		_capas = cuantas
		for malla in _pelos:
			malla.usar_capas(cuantas)


func _presionar(cantidad: float, lado: int) -> void:
	_presion[lado] = cantidad
	if _huella[lado] >= 0:
		_masa.hundir(_huella[lado], cantidad * HUNDIDO)


func _punto_de_pata(lado: int, al_azar: bool) -> Vector3:
	var signo := -1.0 if lado == 0 else 1.0
	var punto := Vector3(signo * 0.19, 0.0, -0.10)
	if al_azar:
		punto += Vector3(randf_range(-0.04, 0.06) * signo, 0.0, randf_range(-0.05, 0.09))
	return punto


## El brazo va del hombro a la pata y se estira un poco si hace falta.
func _mover_brazo(lado: int) -> void:
	var signo := -1.0 if lado == 0 else 1.0
	var hombro := _cuerpo.transform * Vector3(HOMBRO.x * signo, HOMBRO.y, HOMBRO.z)
	if not cargado and not en_mesa:
		# Descansando: patitas juntas al frente.
		_apuntar_brazo(lado, hombro, Vector3(signo * 0.15, 0.10, 0.50))
		return
	if cargado or not _masa.visible:
		# En brazos las patas cuelgan hacia el frente.
		var mece := sin(_tiempo * 2.3 + lado) * 0.03
		_apuntar_brazo(lado, hombro, hombro + Vector3(signo * 0.07, -0.24 + mece, 0.56))
		return
	var punto := _puntos[lado]
	var alto := _masa.altura(punto) + GROSOR_PATA + lerpf(0.05, -HUNDIDO * 0.9, _presion[lado])
	var pata := _masa.position + Vector3(punto.x, alto, punto.z)
	_apuntar_brazo(lado, hombro, pata)


func _apuntar_brazo(lado: int, hombro: Vector3, pata: Vector3) -> void:
	var hacia := pata - hombro
	var z := hacia.normalized()
	var x := Vector3.UP.cross(z).normalized()
	_brazos[lado].transform = Transform3D(Basis(x, z.cross(x), z * (hacia.length() / LARGO_BRAZO)), hombro)


func _cerrar_ojos(delta: float) -> float:
	_hasta_parpadeo -= delta
	if _hasta_parpadeo <= 0.0:
		_hasta_parpadeo = randf_range(2.0, 5.0)
		_parpadeo = 1.0
	_parpadeo = move_toward(_parpadeo, 0.0, delta * 5.0)
	# Cierra de golpe y abre de golpe: a medias parecería enojado.
	_contento = gusto > (0.2 if _contento else 0.5) or durmiendo
	_ojos_felices = move_toward(_ojos_felices, float(_contento), delta * 5.0)
	return maxf(sin(_parpadeo * PI), _ojos_felices)


## Hacia dónde está el jugador visto desde la cabeza: giro a los lados y hacia arriba.
func _mirar_jugador() -> Vector2:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return Vector2.ZERO
	var hacia := to_local(camara.global_position) - _cabeza.position
	var lado := atan2(hacia.x, hacia.z)
	if absf(lado) > 2.2:
		return Vector2.ZERO # Está atrás: mejor mira su masa.
	return Vector2(lado, atan2(hacia.y, Vector2(hacia.x, hacia.z).length()))
