extends SceneTree
const AUDIO = preload("res://game/ambient_audio.gd")
const SETTINGS = preload("res://game/local_settings.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	var day := AUDIO.targets(0.0,1.0,1.0)
	var night := AUDIO.targets(0.0,0.0,1.0)
	var rain := AUDIO.targets(1.0,0.0,1.0)
	check(day.x>0.0 and day.y==0.0 and day.z==0.0,"dry day")
	check(night.z>0.0 and night.y==0.0,"dry night")
	check(rain.y>0.0 and rain.z==0.0,"rain suppresses insects")
	check(AUDIO.targets(1.0,0.0,0.0)==Vector3.ZERO,"ambient mute")
	check(AUDIO.targets(0.5,0.2,0.5).is_equal_approx(AUDIO.targets(0.5,0.2,1.0)*0.5),"independent volume")
	check(is_equal_approx(AUDIO.step_distance(Vector3.ZERO,Vector3(1,0,0),true,true,false),1.0),"actual distance")
	check(AUDIO.step_distance(Vector3.ZERO,Vector3(0,1,0),true,true,false)==0.0,"vertical movement")
	check(AUDIO.step_distance(Vector3.ZERO,Vector3.ONE,false,true,false)==0.0,"airborne")
	check(AUDIO.step_distance(Vector3.ZERO,Vector3.ONE,true,true,true)==0.0,"driving")
	check(AUDIO.step_distance(Vector3.ZERO,Vector3.ONE,true,false,false)==0.0,"respawn")
	check(AUDIO.step_distance(Vector3.ZERO,Vector3(100,0,0),true,true,false)==0.0,"teleport")
	check(AUDIO.stride(true)>AUDIO.stride(false),"running stride")
	check(SETTINGS.normalize({}).ambient_volume==1.0,"legacy settings")
	check(SETTINGS.normalize({"ambient_volume":-1}).ambient_volume==0.0,"volume lower limit")
	for key in AUDIO.STREAMS:
		check(AUDIO.STREAMS[key].get_length()>0.0,"valid stream "+str(key))
	print("Ambient audio 0.48 failures: ",failures)
	quit(1 if failures else 0)
