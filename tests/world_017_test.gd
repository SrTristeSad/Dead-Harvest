extends SceneTree
const ACTOR = preload("res://game/actor.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var a := ACTOR.new()
	root.add_child(a)
	a.set_physics_process(false)
	a.home=Vector3(5,1,0)
	check(is_equal_approx(a.home_distance(Vector3(39,20,0)),34.0),"leash is planar")
	check(a.chase_limit()==14.0 and a.memory_limit()==4.0,"normal pursuit limits")
	a.memory=4.0
	a.chase_elapsed=14.0
	a.windup=0.2
	a.abandon_pursuit()
	check(a.returning_home and not a.can_acquire() and a.windup==0.0 and a.memory==0.0,"return clears attack and memory")
	a.finish_return()
	check(not a.returning_home and not a.can_acquire() and a.disengage_cooldown==5.0,"cooldown persists after return")
	a.disengage_cooldown=0.0
	check(a.can_acquire(),"can detect again after cooldown")
	a.boss=true
	check(a.leash_radius()==60.0 and a.chase_limit()==24.0,"boss has separate limits")
	a.free()
	print("World 0.17 failures: ",failures)
	quit(1 if failures else 0)
