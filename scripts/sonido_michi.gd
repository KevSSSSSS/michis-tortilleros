class_name SonidoMichi
extends Node3D
## Sonidos ASMR del michi: la masa suena del lado de cada pata y el ronroneo sube con el gusto.

const MASA: Array[AudioStream] = [
	preload("res://audio/masa_1.wav"), preload("res://audio/masa_2.wav"), preload("res://audio/masa_3.wav"),
	preload("res://audio/masa_4.wav"), preload("res://audio/masa_5.wav"), preload("res://audio/masa_6.wav"),
]
const DESPEGUE: Array[AudioStream] = [
	preload("res://audio/despegue_1.wav"), preload("res://audio/despegue_2.wav"),
	preload("res://audio/despegue_3.wav"), preload("res://audio/despegue_4.wav"),
]
const RONRONEO := preload("res://audio/ronroneo.wav")
const CANALES: Array[StringName] = [&"PataIzq", &"PataDer"]

var _masa: Array[AudioStreamPlayer3D] = []
var _despegue: Array[AudioStreamPlayer3D] = []
var _ronroneo: AudioStreamPlayer3D
var _volumen := 0.0


func _ready() -> void:
	for canal in CANALES:
		_masa.append(_reproductor(_variado(MASA), canal, -5.0))
		_despegue.append(_reproductor(_variado(DESPEGUE), canal, -13.0))
	var bucle: AudioStreamWAV = RONRONEO.duplicate()
	bucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
	bucle.loop_end = roundi(bucle.get_length() * bucle.mix_rate)
	_ronroneo = _reproductor(bucle, &"ASMR", -80.0)
	_ronroneo.play()


func amasar(lado: int) -> void:
	_masa[lado].play()


func soltar(lado: int) -> void:
	_despegue[lado].play()


func ronronear(gusto: float) -> void:
	_volumen = lerpf(_volumen, gusto, 1.0 - exp(-get_process_delta_time() * 2.5))
	_ronroneo.volume_db = linear_to_db(maxf(_volumen * 0.6, 0.0001))


func _variado(sonidos: Array[AudioStream]) -> AudioStreamRandomizer:
	var mezcla := AudioStreamRandomizer.new()
	mezcla.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	mezcla.random_pitch = 1.08
	mezcla.random_volume_offset_db = 1.5
	for sonido in sonidos:
		mezcla.add_stream(-1, sonido)
	return mezcla


func _reproductor(sonido: AudioStream, canal: StringName, volumen: float) -> AudioStreamPlayer3D:
	var nuevo := AudioStreamPlayer3D.new()
	nuevo.unit_size = 1.8
	nuevo.panning_strength = 0.6
	nuevo.stream = sonido
	nuevo.bus = canal
	nuevo.volume_db = volumen
	nuevo.max_polyphony = 4
	add_child(nuevo)
	return nuevo
