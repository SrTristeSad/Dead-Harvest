extends Node3D
## Cosmetic positional effects. Only confirmed gameplay actions call emit_sound.
const MAX_VOICES := 6
const STREAMS := {
	"gate_open": preload("res://assets/sounds/structure_gate_open.wav"),
	"gate_close": preload("res://assets/sounds/structure_gate_close.wav"),
	"place": preload("res://assets/sounds/structure_place.wav"),
	"repair": preload("res://assets/sounds/structure_repair.wav"),
	"break": preload("res://assets/sounds/structure_break.wav"),
	"chest": preload("res://assets/sounds/structure_chest.wav"),
}
const PRIORITY := {"gate_open":1,"gate_close":1,"place":1,"repair":1,"break":2,"chest":0}
const RANGES := {"gate_open":20.0,"gate_close":20.0,"place":22.0,"repair":15.0,"break":28.0,"chest":10.0}
const VOLUME := {"gate_open":-12.0,"gate_close":-10.0,"place":-11.0,"repair":-13.0,"break":-8.0,"chest":-16.0}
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

func _ready() -> void:
	rng.randomize()
	for i in range(MAX_VOICES):
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size=3.0
		add_child(voice)
		voices.append(voice)
		priorities.append(-1)

func emit_sound(event: String, at: Vector3, listener: Vector3) -> bool:
	if not audible(event,at.distance_to(listener)): return false
	var busy: Array[bool] = []
	for voice in voices: busy.append(voice.playing)
	var rank := int(PRIORITY[event])
	var index := choose_voice(busy,priorities,rank)
	if index<0: return false
	var voice := voices[index]
	voice.stop()
	voice.global_position=at
	voice.stream=STREAMS[event]
	voice.max_distance=float(RANGES[event])
	voice.volume_db=float(VOLUME[event])
	voice.pitch_scale=rng.randf_range(0.95,1.05)
	priorities[index]=rank
	voice.play()
	return true
