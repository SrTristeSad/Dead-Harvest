extends Node3D
## Cosmetic audio for the locally occupied vehicle. No simulation or save state.
const ENGINE = preload("res://assets/sounds/vehicle_engine.wav")
const ROLL = preload("res://assets/sounds/vehicle_roll.wav")
const START = preload("res://assets/sounds/vehicle_start.wav")
const ENGINE_PITCH := [1.0, 1.10, 0.82]
const TRANSMISSION = preload("res://game/vehicle_survival.gd")
var engine: AudioStreamPlayer3D
var roll: AudioStreamPlayer3D
var starter: AudioStreamPlayer3D
var vehicle_id := 0
var was_running := false
var engine_level := 0.0
var roll_level := 0.0

# Use actual movement for tire sound, and effective throttle for the engine.
static func targets(speed: float, throttle: float, running: bool, kind: int,rpm: float=-1.0) -> Vector3:
	var motion := clampf(absf(speed)/13.0,0.0,1.0)
	var load := clampf(absf(throttle),0.0,1.0)
	var pitch := float(ENGINE_PITCH[clampi(kind,0,ENGINE_PITCH.size()-1)])*(0.82+0.60*motion+0.28*load)
	if rpm>=0.0:
		var engine_fraction: float=clampf((rpm-TRANSMISSION.IDLE_RPM)/(TRANSMISSION.REDLINE_RPM-TRANSMISSION.IDLE_RPM),0.0,1.0)
		pitch=float(ENGINE_PITCH[clampi(kind,0,ENGINE_PITCH.size()-1)])*(0.82+1.03*engine_fraction)
	return Vector3((0.18+0.21*load+0.12*motion) if running else 0.0,0.22*motion,pitch)

func make_player(source: AudioStreamWAV, looped: bool) -> AudioStreamPlayer3D:
	var audio := AudioStreamPlayer3D.new()
	var stream := source.duplicate() as AudioStreamWAV
	if looped:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
	audio.stream=stream
	audio.unit_size=4.0
	audio.max_distance=32.0
	audio.volume_db=-80.0
	add_child(audio)
	return audio

func _ready() -> void:
	engine=make_player(ENGINE,true)
	roll=make_player(ROLL,true)
	starter=make_player(START,false)

func reset_ride() -> void:
	engine.stop()
	roll.stop()
	starter.stop()
	vehicle_id=0
	was_running=false
	engine_level=0.0
	roll_level=0.0
	engine.volume_db=-80.0
	roll.volume_db=-80.0

func update_loop(audio: AudioStreamPlayer3D, level: float) -> void:
	audio.volume_db=linear_to_db(maxf(0.0001,level))
	if level>0.001:
		if not audio.playing: audio.play()
	elif audio.playing: audio.stop()

func update_ride(dt: float, car: Node3D, running: bool) -> void:
	if not is_instance_valid(car):
		if vehicle_id!=0: reset_ride()
		return
	if car.get_instance_id()!=vehicle_id:
		reset_ride()
		vehicle_id=car.get_instance_id()
	global_position=car.global_position+Vector3(0,0.65,0)
	var kind := int(car.get_meta("car_index",0))
	var transmission: Dictionary=car.get_meta("transmission",{})
	var rpm: float=float(transmission.get("rpm",-1.0))
	var desired := targets(float(car.get_meta("audio_speed",0.0)),float(car.get_meta("audio_throttle",0.0)),running,kind,rpm)
	if running and not was_running:
		starter.volume_db=-12.0
		starter.pitch_scale=float(ENGINE_PITCH[clampi(kind,0,ENGINE_PITCH.size()-1)])
		starter.play()
	elif not running and was_running:
		starter.stop()
	was_running=running
	var blend := 1.0-exp(-maxf(dt,0.0)*7.0)
	engine_level=move_toward(engine_level,desired.x,maxf(dt,0.0)*1.4)
	roll_level=move_toward(roll_level,desired.y,maxf(dt,0.0)*1.0)
	engine.pitch_scale=lerpf(engine.pitch_scale,desired.z,blend)
	roll.pitch_scale=lerpf(roll.pitch_scale,0.75+clampf(absf(float(car.get_meta("audio_speed",0.0)))/13.0,0.0,1.0)*0.5,blend)
	update_loop(engine,engine_level)
	update_loop(roll,roll_level)
