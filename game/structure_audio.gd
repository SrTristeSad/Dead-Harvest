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
	"craft_prepare": preload("res://assets/sounds/structure_chest.wav"),
	"craft_wood": preload("res://assets/sounds/structure_repair.wav"),
	"craft_metal": preload("res://assets/sounds/mine.wav"),
	"craft_finish": preload("res://assets/sounds/structure_place.wav"),
	"rest_sit": preload("res://assets/sounds/structure_gate_close.wav"),
	"rest_stand": preload("res://assets/sounds/structure_gate_open.wav"),
	"light_click": preload("res://assets/sounds/structure_chest.wav"),
	"torch_ignite": preload("res://assets/sounds/structure_repair.wav"),
	"torch_extinguish": preload("res://assets/sounds/structure_chest.wav"),
	"refuel": preload("res://assets/sounds/structure_place.wav"),
	"stone_impact": preload("res://assets/sounds/mine.wav"),
	"wood_strike": preload("res://assets/sounds/structure_repair.wav"),
	"stone_strike": preload("res://assets/sounds/mine.wav"),
	"metal_strike": preload("res://assets/sounds/mine.wav"),
	"wood_collapse": preload("res://assets/sounds/structure_break.wav"),
	"stone_collapse": preload("res://assets/sounds/structure_break.wav"),
	"metal_collapse": preload("res://assets/sounds/structure_break.wav"),
	"drawer_open": preload("res://assets/sounds/structure_chest.wav"),
	"drawer_close": preload("res://assets/sounds/structure_chest.wav"),
	"cabinet_open": preload("res://assets/sounds/structure_gate_open.wav"),
	"cabinet_close": preload("res://assets/sounds/structure_gate_close.wav"),
	"fridge_open": preload("res://assets/sounds/structure_gate_open.wav"),
	"fridge_close": preload("res://assets/sounds/structure_gate_close.wav"),
}
const PRIORITY := {"gate_open":1,"gate_close":1,"place":1,"repair":1,"break":2,"chest":0,"craft_prepare":0,"craft_wood":0,"craft_metal":0,"craft_finish":1,"rest_sit":0,"rest_stand":0,"light_click":0,"torch_ignite":0,"torch_extinguish":0,"refuel":0,"stone_impact":1,"wood_strike":1,"stone_strike":1,"metal_strike":1,"wood_collapse":2,"stone_collapse":2,"metal_collapse":2,"drawer_open":0,"drawer_close":0,"cabinet_open":0,"cabinet_close":0,"fridge_open":0,"fridge_close":0}
const RANGES := {"gate_open":20.0,"gate_close":20.0,"place":22.0,"repair":15.0,"break":28.0,"chest":10.0,"craft_prepare":9.0,"craft_wood":13.0,"craft_metal":13.0,"craft_finish":12.0,"rest_sit":7.0,"rest_stand":7.0,"light_click":7.0,"torch_ignite":8.0,"torch_extinguish":8.0,"refuel":9.0,"stone_impact":15.0,"wood_strike":16.0,"stone_strike":20.0,"metal_strike":24.0,"wood_collapse":28.0,"stone_collapse":34.0,"metal_collapse":32.0,"drawer_open":9,"drawer_close":9,"cabinet_open":10,"cabinet_close":10,"fridge_open":10,"fridge_close":10}
const VOLUME := {"gate_open":-12.0,"gate_close":-10.0,"place":-11.0,"repair":-13.0,"break":-8.0,"chest":-16.0,"craft_prepare":-19.0,"craft_wood":-16.0,"craft_metal":-18.0,"craft_finish":-16.0,"rest_sit":-24.0,"rest_stand":-24.0,"light_click":-22.0,"torch_ignite":-23.0,"torch_extinguish":-24.0,"refuel":-20.0,"stone_impact":-15.0,"wood_strike":-12.0,"stone_strike":-10.0,"metal_strike":-12.0,"wood_collapse":-8.0,"stone_collapse":-7.0,"metal_collapse":-9.0,"drawer_open":-18,"drawer_close":-17,"cabinet_open":-19,"cabinet_close":-17,"fridge_open":-20,"fridge_close":-18}
# Reuse licensed existing recordings with restrained pitch variants.
const PITCH := {"craft_prepare":0.9,"craft_wood":1.15,"craft_metal":1.2,"craft_finish":1.18,"rest_sit":0.73,"rest_stand":0.78,"light_click":1.4,"torch_ignite":1.4,"torch_extinguish":0.78,"refuel":0.88,"stone_impact":1.32,"wood_strike":0.90,"stone_strike":0.76,"metal_strike":1.43,"wood_collapse":1.05,"stone_collapse":0.68,"metal_collapse":1.28,"drawer_open":0.84,"drawer_close":1.17,"cabinet_open":1.38,"cabinet_close":1.34,"fridge_open":0.94,"fridge_close":0.91}
var voices: Array[AudioStreamPlayer3D] = []
var priorities: Array[int] = []
var rng := RandomNumberGenerator.new()

# Presentation variants share the licensed recordings and the existing six
# voices. Ranges here are playback ranges, not zombie hearing radii.
static func structural_event(material: String,collapse: bool) -> String:
	if material not in ["wood","stone","metal"]: return "break" if collapse else "repair"
	return material+("_collapse" if collapse else "_strike")

static func fixture_event(asset: String,opening: bool) -> String:
	var kind: String=str({"desk.glb":"drawer","kitchenCabinet.glb":"cabinet","kitchenFridge.glb":"fridge"}.get(asset,""))
	return "" if kind.is_empty() else kind+("_open" if opening else "_close")

static func craft_contact(cost: Dictionary) -> String:
	for kind in cost:
		var key: String=str(kind)
		if key.contains("iron") or key.contains("steel") or key.contains("copper") or key.contains("stone"):
			return "craft_metal"
	return "craft_wood"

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
	voice.pitch_scale=float(PITCH.get(event,1.0))*rng.randf_range(0.95,1.05)
	priorities[index]=rank
	voice.play()
	return true
