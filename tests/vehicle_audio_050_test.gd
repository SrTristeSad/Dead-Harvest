extends SceneTree
const AUDIO = preload("res://game/vehicle_audio.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	var idle := AUDIO.targets(0.0,0.0,true,0)
	var driving := AUDIO.targets(13.0,1.0,true,0)
	var stopped := AUDIO.targets(0.0,1.0,false,0)
	var coast := AUDIO.targets(5.0,0.0,false,0)
	check(idle.x>0.0 and is_zero_approx(idle.y),"idle without rolling")
	check(driving.x>idle.x and driving.z>idle.z and driving.y>0.0,"speed and load")
	check(is_zero_approx(stopped.x) and is_zero_approx(stopped.y),"no fuel at rest")
	check(is_zero_approx(coast.x) and coast.y>0.0,"coasting without fuel")
	check(AUDIO.targets(-13.0,-1.0,true,0).is_equal_approx(driving),"reverse")
	check(AUDIO.targets(99.0,99.0,true,0).is_equal_approx(driving),"clamping")
	check(AUDIO.targets(0.0,0.0,true,2).z<idle.z,"heavy vehicle tone")
	check(AUDIO.ENGINE.get_length()>1.9 and AUDIO.ROLL.get_length()>1.9 and AUDIO.START.get_length()>0.5,"audio streams")
	print("Vehicle audio 0.50 failures: ",failures)
	quit(1 if failures else 0)
