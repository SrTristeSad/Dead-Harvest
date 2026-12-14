extends Node3D
## Cosmetic positional audio using existing project effects.
const POOL = preload("res://game/zombie_audio.gd")
const MAX_VOICES := 8
const STREAMS := {
	"step":preload("res://assets/sounds/step_dirt.wav"),
	"water":preload("res://assets/sounds/step_water.wav"),
	"attack":preload("res://assets/sounds/swing.wav"),
	"hurt":preload("res://assets/sounds/impact.wav"),
	"death":preload("res://assets/sounds/impact.wav"),
	"infected_attack":preload("res://assets/sounds/zombie_attack.wav"),
	"infected_hurt":preload("res://assets/sounds/zombie_hurt.wav"),
	"infected_death":preload("res://assets/sounds/zombie_death.wav")
}
const PITCH := {"cow":0.75,"bull":0.65,"horse":0.82,"donkey":0.9,"alpaca":0.95,"deer":1.05,"wolf":1.15,"dog":1.25,"fox":1.4}
var voices: Array[AudioStreamPlayer3D]=[]
var ranks: Array[int]=[]

static func event_key(event: String, infected: bool) -> String:
	return "infected_"+event if infected and event in ["attack","hurt","death"] else event

static func footstep_spacing(height: float) -> float:
	return clampf(height*0.65,0.35,1.0)

func _ready() -> void:
	for i in range(MAX_VOICES):
		var voice:=AudioStreamPlayer3D.new()
		voice.unit_size=2.0
		add_child(voice)
		voices.append(voice)
		ranks.append(-1)

func emit_sound(event: String, species: String, infected: bool, point: Vector3, listener: Vector3) -> bool:
	var key: String=event_key(event,infected)
	if not STREAMS.has(key): return false
	var step: bool=event in ["step","water"]
	var distance: float=12.0 if step else 22.0
	if point.distance_to(listener)>distance: return false
	var busy: Array[bool]=[]
	for voice in voices: busy.append(voice.playing)
	var rank: int=0 if step else (3 if event=="death" else 2)
	var index: int=POOL.choose_voice(busy,ranks,rank)
	if index<0: return false
	var voice: AudioStreamPlayer3D=voices[index]
	voice.stop()
	voice.global_position=point
	voice.stream=STREAMS[key]
	voice.max_distance=distance
	voice.volume_db=-19.0 if step else -13.0
	voice.pitch_scale=float(PITCH.get(species,1.0))*(0.83 if infected else 1.0)
	ranks[index]=rank
	voice.play()
	return true
