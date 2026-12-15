extends Node
## Cosmetic local audio only. The controller owns a fixed number of players.
const STREAMS := {
	"wind": preload("res://assets/sounds/ambient_wind.wav"),
	"rain": preload("res://assets/sounds/ambient_rain.wav"),
	"night": preload("res://assets/sounds/ambient_night.wav"),
	"dirt": preload("res://assets/sounds/step_dirt.wav"),
	"water": preload("res://assets/sounds/step_water.wav"),
	"cast": preload("res://assets/sounds/fishing_splash.wav"),
	"bite": preload("res://assets/sounds/fishing_bite.wav"),
}
const FOOTSTEPS=preload("res://game/footstep_surface.gd")
const FADE_RATE := 0.8
const LOOP_KEYS := ["wind","rain","night","roof_rain"]
const ACOUSTIC_RATE: float=2.8
const OPEN_CUTOFF: float=20000.0
const CLOSED_CUTOFF: float=1350.0
var layers: Dictionary = {}
var levels := Vector3.ZERO
var roof_level: float=0.0
var acoustic_mix: float=0.0
var outside_bus: StringName
var step_bus: StringName
var outside_filter: AudioEffectLowPassFilter
var room_reverb: AudioEffectReverb
var effects_active: bool=false
var step_player: AudioStreamPlayer
var fish_player: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var previous_position := Vector3.ZERO
var previous_epoch := -1
var stride_distance := 0.0
var previous_posture: String="stand"
var last_step_surface: String=""
var was_biting := false
var was_casting := false

static func targets(rain: float, sun: float, volume: float) -> Vector3:
	var wet := clampf(rain,0.0,1.0)
	var night := 1.0-smoothstep(0.02,0.38,sun)
	return Vector3(lerpf(0.24,0.14,wet),wet*0.44,night*(1.0-wet)*0.23)*clampf(volume,0.0,1.0)

# Keep the original outdoor mix. A roof admits a quieter, lower-pitched
# variation of the rain loop, while the openings control exterior audibility.
static func interior_targets(rain: float,sun: float,volume: float,shelter: float) -> Vector4:
	var outside: Vector3=targets(rain,sun,volume)
	var cover: float=clampf(shelter,0.0,1.0) if is_finite(shelter) else 0.0
	var roof: float=smoothstep(0.0,0.20,cover)
	return Vector4(outside.x*lerpf(1.0,0.22,cover),outside.y*lerpf(1.0,0.24,roof),outside.z*lerpf(1.0,0.20,cover),clampf(rain,0.0,1.0)*clampf(volume,0.0,1.0)*roof*lerpf(0.25,0.34,cover))

static func acoustics(shelter: float) -> Dictionary:
	var cover: float=clampf(shelter,0.0,1.0) if is_finite(shelter) else 0.0
	# Geometric interpolation gives a gradual perceptual change in filtering.
	var cutoff: float=OPEN_CUTOFF*pow(CLOSED_CUTOFF/OPEN_CUTOFF,cover)
	return {"cutoff":cutoff,"room_size":lerpf(0.12,0.46,cover),"wet":0.24*cover,"dry":1.0-0.12*cover}

func local_bus(label: String,effect: AudioEffect) -> StringName:
	var bus_name:=StringName("DH_%s_%d" % [label,get_instance_id()])
	AudioServer.add_bus()
	var index: int=AudioServer.bus_count-1
	AudioServer.set_bus_name(index,bus_name)
	AudioServer.set_bus_send(index,"Master")
	AudioServer.add_bus_effect(index,effect)
	AudioServer.set_bus_effect_enabled(index,0,false)
	return bus_name

func update_acoustics(dt: float,shelter: float) -> void:
	var goal: float=clampf(shelter,0.0,1.0) if is_finite(shelter) else 0.0
	acoustic_mix=lerpf(acoustic_mix,goal,1.0-exp(-ACOUSTIC_RATE*maxf(0.0,dt)))
	if goal==0.0 and acoustic_mix<0.004: acoustic_mix=0.0
	var profile: Dictionary=acoustics(acoustic_mix)
	outside_filter.cutoff_hz=profile.cutoff
	room_reverb.room_size=profile.room_size
	room_reverb.wet=profile.wet
	room_reverb.dry=profile.dry
	var active: bool=acoustic_mix>0.0
	if active!=effects_active:
		for bus in [outside_bus,step_bus]:
			var index: int=AudioServer.get_bus_index(bus)
			if index>=0: AudioServer.set_bus_effect_enabled(index,0,active)
		effects_active=active

static func stride(sprinting: bool) -> float:
	return FOOTSTEPS.posture_stride("stand",sprinting)

static func step_distance(a: Vector3, b: Vector3, grounded: bool, same_epoch: bool, driving: bool) -> float:
	if not grounded or not same_epoch or driving: return 0.0
	var distance := Vector2(b.x-a.x,b.z-a.z).length()
	# Ignore teleports and long frame stalls rather than emitting a burst.
	return distance if distance<=2.0 else 0.0

func _ready() -> void:
	rng.randomize()
	FOOTSTEPS.prepare()
	outside_filter=AudioEffectLowPassFilter.new()
	outside_filter.cutoff_hz=OPEN_CUTOFF
	outside_filter.resonance=0.5
	room_reverb=AudioEffectReverb.new()
	room_reverb.room_size=0.12
	room_reverb.damping=0.72
	room_reverb.wet=0.0
	room_reverb.dry=1.0
	outside_bus=local_bus("Exterior",outside_filter)
	step_bus=local_bus("Steps",room_reverb)
	for key in LOOP_KEYS:
		var source: String="rain" if key=="roof_rain" else key
		var stream := STREAMS[source].duplicate() as AudioStreamWAV
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
		var audio := AudioStreamPlayer.new()
		audio.stream=stream
		audio.volume_db=-80.0
		audio.bus="Master" if key=="roof_rain" else outside_bus
		if key=="roof_rain": audio.pitch_scale=0.80
		add_child(audio)
		layers[key]=audio
		audio.play()
	step_player=AudioStreamPlayer.new()
	step_player.bus=step_bus
	add_child(step_player)
	fish_player=AudioStreamPlayer.new()
	add_child(fish_player)

func update_layers(dt: float, rain: float, sun: float, volume: float,shelter: float=0.0) -> void:
	update_acoustics(dt,shelter)
	var goal: Vector4=interior_targets(rain,sun,volume,acoustic_mix)
	levels=levels.move_toward(Vector3(goal.x,goal.y,goal.z),maxf(0.0,dt)*FADE_RATE)
	roof_level=move_toward(roof_level,goal.w,maxf(0.0,dt)*FADE_RATE)
	layers["roof_rain"].volume_db=linear_to_db(maxf(0.0001,roof_level))
	for i in range(3):
		var key: String=["wind","rain","night"][i]
		var audio: AudioStreamPlayer=layers[key]
		audio.volume_db=linear_to_db(maxf(0.0001,levels[i]))

func _exit_tree() -> void:
	# These effects belong only to this world; repeated loads leave no buses.
	for bus in [step_bus,outside_bus]:
		var index: int=AudioServer.get_bus_index(bus)
		if index>0: AudioServer.remove_bus(index)

func update_steps(position: Vector3, epoch: int, grounded: bool, driving: bool, sprinting: bool, wet: bool, posture: String="stand",surface_query: Callable=Callable()) -> void:
	var same_epoch := epoch==previous_epoch
	var distance := step_distance(previous_position,position,grounded,same_epoch,driving)
	if not same_epoch or posture!=previous_posture or Vector2(position.x-previous_position.x,position.z-previous_position.z).length()>2.0:
		stride_distance=0.0
		if posture!=previous_posture: distance=0.0
	previous_posture=posture
	previous_position=position
	previous_epoch=epoch
	if distance<=0.0:
		if not grounded or driving: stride_distance=0.0
		return
	stride_distance+=distance
	var interval: float=FOOTSTEPS.posture_stride(posture,sprinting)
	if stride_distance<interval: return
	stride_distance=fmod(stride_distance,interval)
	# Resolve contact only on a real step, not every rendered frame.
	var surface: String="water" if wet else "dirt"
	if surface_query.is_valid():
		var queried: String=str(surface_query.call())
		if queried in FOOTSTEPS.SURFACES: surface=queried
	last_step_surface=surface
	var stream: AudioStream=STREAMS.get(surface)
	if stream==null: stream=FOOTSTEPS.variant(surface,rng.randi_range(0,FOOTSTEPS.VARIANTS-1))
	if stream==null: stream=STREAMS.dirt
	step_player.stream=stream
	step_player.pitch_scale=rng.randf_range(0.91,1.09)*(0.84 if posture=="crawl" else (0.93 if posture=="crouch" else 1.0))
	step_player.volume_db=FOOTSTEPS.posture_volume(posture,sprinting)+FOOTSTEPS.gain(surface)
	step_player.play()

func update_fishing(casting: bool, biting: bool) -> void:
	if biting and not was_biting:
		fish_player.stream=STREAMS["bite"]
		fish_player.volume_db=-8.0
		fish_player.play()
	elif casting and not was_casting:
		fish_player.stream=STREAMS["cast"]
		fish_player.volume_db=-13.0
		fish_player.play()
	was_biting=biting
	was_casting=casting
