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
const FADE_RATE := 0.8
var layers: Dictionary = {}
var levels := Vector3.ZERO
var step_player: AudioStreamPlayer
var fish_player: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var previous_position := Vector3.ZERO
var previous_epoch := -1
var stride_distance := 0.0
var was_biting := false
var was_casting := false

static func targets(rain: float, sun: float, volume: float) -> Vector3:
	var wet := clampf(rain,0.0,1.0)
	var night := 1.0-smoothstep(0.02,0.38,sun)
	return Vector3(lerpf(0.24,0.14,wet),wet*0.44,night*(1.0-wet)*0.23)*clampf(volume,0.0,1.0)

static func stride(sprinting: bool) -> float:
	return 1.55 if sprinting else 1.15

static func step_distance(a: Vector3, b: Vector3, grounded: bool, same_epoch: bool, driving: bool) -> float:
	if not grounded or not same_epoch or driving: return 0.0
	var distance := Vector2(b.x-a.x,b.z-a.z).length()
	# Ignore teleports and long frame stalls rather than emitting a burst.
	return distance if distance<=2.0 else 0.0

func _ready() -> void:
	rng.randomize()
	for key in ["wind","rain","night"]:
		var stream := STREAMS[key].duplicate() as AudioStreamWAV
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
		var audio := AudioStreamPlayer.new()
		audio.stream=stream
		audio.volume_db=-80.0
		add_child(audio)
		layers[key]=audio
		audio.play()
	step_player=AudioStreamPlayer.new()
	add_child(step_player)
	fish_player=AudioStreamPlayer.new()
	add_child(fish_player)

func update_layers(dt: float, rain: float, sun: float, volume: float) -> void:
	levels=levels.move_toward(targets(rain,sun,volume),maxf(0.0,dt)*FADE_RATE)
	for i in range(3):
		var key: String=["wind","rain","night"][i]
		var audio: AudioStreamPlayer=layers[key]
		audio.volume_db=linear_to_db(maxf(0.0001,levels[i]))

func update_steps(position: Vector3, epoch: int, grounded: bool, driving: bool, sprinting: bool, wet: bool) -> void:
	var same_epoch := epoch==previous_epoch
	var distance := step_distance(previous_position,position,grounded,same_epoch,driving)
	if not same_epoch or Vector2(position.x-previous_position.x,position.z-previous_position.z).length()>2.0:
		stride_distance=0.0
	previous_position=position
	previous_epoch=epoch
	if distance<=0.0:
		if not grounded or driving: stride_distance=0.0
		return
	stride_distance+=distance
	var interval := stride(sprinting)
	if stride_distance<interval: return
	stride_distance=fmod(stride_distance,interval)
	step_player.stream=STREAMS["water" if wet else "dirt"]
	step_player.pitch_scale=rng.randf_range(0.91,1.09)
	step_player.volume_db=-12.0 if sprinting else -16.0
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
