extends SceneTree
## godot --headless --path . --script tests/vehicle_ground_025_test.gd
const GROUND = preload("res://game/vehicle_ground.gd")
var failures := 0

class TestSlope:
	extends RefCounted
	var slope_x := 0.0
	var slope_z := 0.0
	func surface_height_at(x: float,z: float) -> float:
		return x*slope_x+z*slope_z

func check(ok: bool, description: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	var terrain := TestSlope.new()
	var pose := GROUND.contact(terrain,Vector3.ZERO,0.0,0.7,1.5)
	check(pose.near and is_zero_approx(pose.pitch) and is_zero_approx(pose.roll),"flat ground is level")
	terrain.slope_z=0.2
	pose=GROUND.contact(terrain,Vector3.ZERO,0.0,0.7,1.5)
	check(is_equal_approx(pose.grade,0.2) and pose.pitch<0.0,"nose rises uphill")
	var reverse_pose := GROUND.contact(terrain,Vector3.ZERO,PI,0.7,1.5)
	check(is_equal_approx(reverse_pose.grade,-0.2),"opposite direction faces downhill")
	check(GROUND.speed_target(1.0,pose.grade,1.0)<13.0,"uphill slows forward travel")
	check(is_equal_approx(GROUND.speed_target(-1.0,pose.grade,1.0),-13.0),"reverse downhill retains old limit")
	check(absf(GROUND.speed_target(-1.0,reverse_pose.grade,1.0))<13.0,"reverse uphill slows")
	check(is_equal_approx(GROUND.speed_target(1.0,0.0,0.32),4.16),"water still reduces maximum speed")
	terrain.slope_x=0.9
	pose=GROUND.contact(terrain,Vector3.ZERO,0.0,0.7,1.5)
	check(is_equal_approx(pose.roll,GROUND.MAX_TILT),"side slope is clamped")
	pose=GROUND.contact(terrain,Vector3(0,3,0),0.0,0.7,1.5)
	check(not pose.near and is_zero_approx(pose.lift) and is_zero_approx(pose.grade),"elevated platform does not snap to terrain")
	check(is_equal_approx(GROUND.suspension_travel(1.0,0.0),0.20),"compression is limited")
	check(is_equal_approx(GROUND.suspension_travel(0.0,1.0),-0.20),"extension is limited")
	print("Vehicle ground 0.25 failures: ",failures)
	quit(1 if failures else 0)
