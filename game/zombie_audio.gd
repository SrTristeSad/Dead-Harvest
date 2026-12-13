extends Node3D
## Bounded cosmetic 3D one-shot pool, independent of simulation and actor lifetime.
const MAX_VOICES := 8
const STREAMS := {
	"idle": preload("res://assets/sounds/zombie_idle.wav"),
	"alert": preload("res://assets/sounds/zombie_alert.wav"),
	"attack": preload("res://assets/sounds/zombie_attack.wav"),
	"hurt": preload("res://assets/sounds/zombie_hurt.wav"),
	"death": preload("res://assets/sounds/zombie_death.wav"),
}
const PRIORITY := {"idle":0,"alert":1,"attack":2,"hurt":2,"death":3}
const RANGES := {"idle":18.0,"alert":25.0,"attack":20.0,"hurt":18.0,"death":22.0}
const VOLUMES := {"idle":-15.0,"alert":-10.0,"attack":-8.0,"hurt":-10.0,"death":-9.0}
const PITCH := {"common":1.0,"runner":1.18,"brute":0.76,"hunter":0.92,"boss":0.64}
var voices: Array[AudioStreamPlayer3D] = []
var priorities: Array[int] = []
var rng := RandomNumberGenerator.new()

static func audible(event: String, distance: float) -> bool:
	return RANGES.has(event) and distance<=float(RANGES.get(event,0.0))

static func choose_voice(busy: Array[bool], ranks: Array[int], incoming: int) -> int:
	var candidate := -1
	for i in range(busy.size()):
		if not busy[i]: return i
		if ranks[i]<incoming and (candidate<0 or ranks[i]<ranks[candidate]): candidate=i
	return candidate

static func base_pitch(kind: String) -> float:
	return float(PITCH.get(kind,1.0))

func _ready() -> void:
	rng.randomize()
	for i in range(MAX_VOICES):
		var audio := AudioStreamPlayer3D.new()
		audio.unit_size=3.0
		add_child(audio)
		voices.append(audio)
		priorities.append(-1)

func emit_sound(event: String, kind: String, at: Vector3, listener: Vector3) -> bool:
	if not audible(event,at.distance_to(listener)): return false
	var busy: Array[bool] = []
	for voice in voices: busy.append(voice.playing)
	var rank := int(PRIORITY[event])
	var index := choose_voice(busy,priorities,rank)
	if index<0: return false
	var audio := voices[index]
	audio.stop()
	audio.global_position=at
	audio.stream=STREAMS[event]
	audio.max_distance=float(RANGES[event])
	audio.volume_db=float(VOLUMES[event])
	audio.pitch_scale=base_pitch(kind)*rng.randf_range(0.94,1.06)
	priorities[index]=rank
	audio.play()
	return true
