extends SceneTree
## godot --headless --path . --script tests/day_cycle_026_test.gd
const CYCLE = preload("res://game/day_cycle.gd")
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	check(is_equal_approx(CYCLE.hour_at(0.0),8.0),"start at 08:00")
	check(is_equal_approx(CYCLE.hour_at(120.0),12.0),"noon after two minutes")
	check(is_equal_approx(CYCLE.hour_at(480.0),0.0),"midnight wraps")
	check(is_equal_approx(CYCLE.hour_at(720.0),8.0),"full cycle")
	check(CYCLE.clock_text(0.0)=="08:00 | DIA","HUD clock")
	var noon := CYCLE.sample(120.0)
	var night := CYCLE.sample(480.0)
	check(noon.elevation>60.0 and night.elevation<0.0,"solar path")
	check(noon.sun_energy>1.0 and night.sun_energy==0.0,"sunlight at noon, none at midnight")
	check(night.ambient_energy>=0.4,"night remains playable")
	check(CYCLE.sample(479.999).top.is_equal_approx(night.top),"continuous midnight colors")
	check(CYCLE.sample(719.999).top.is_equal_approx(CYCLE.sample(0.0).top),"continuous cycle boundary")
	check(is_equal_approx(CYCLE.visual_time(10.0,20.0,10.0),10.25),"network outage capped")
	check(is_equal_approx(CYCLE.visual_time(10.1,0.0,10.25),10.25),"delayed packets never rewind visual time")
	check(is_equal_approx(CYCLE.visual_time(10.4,0.0,10.25),10.4),"new authoritative time catches up")
	print("Day cycle 0.26 failures: ",failures)
	quit(1 if failures else 0)
