extends SceneTree
const MOTION = preload("res://game/weapon_motion.gd")
const RULES = preload("res://game/rules.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	check(is_zero_approx(MOTION.reload_pose(0.0)) and is_zero_approx(MOTION.reload_pose(1.0)),"reload returns to rest")
	check(is_equal_approx(MOTION.reload_pose(0.5),1.0),"middle of reload is lowered")
	var rest := MOTION.sample(0.0,0.0,0.0,0.0,0.0,0.0,false)
	var equip := MOTION.sample(0.0,0.0,0.0,0.0,MOTION.SWITCH_TIME,0.0,false)
	var loading := MOTION.sample(0.0,0.0,0.0,0.0,0.0,0.5,true)
	check(rest.position==Vector3.ZERO and rest.rotation==Vector3.ZERO,"neutral pose")
	check(equip.position.y<rest.position.y and loading.position.y<rest.position.y,"weapon lowers when equipping and reloading")
	check(MOTION.kick_amount("heavy",0.0)>MOTION.kick_amount("rifle",0.0),"distinct recoil")
	check(MOTION.kick_amount("legendary",0.15)<=0.16,"recoil cap")
	var hip := MOTION.sample(PI/2,1.0,0.0,0.0,0.0,0.0,false)
	var aimed := MOTION.sample(PI/2,1.0,1.0,0.0,0.0,0.0,false)
	check(absf(aimed.position.x)<absf(hip.position.x),"less motion while aiming")
	var g=RULES.new()
	g.join("local")
	check(g.fire("local")==20 and g.reload("local"),"normal shot and reload")
	check(is_zero_approx(g.snapshot("local").reload_progress),"reload starts at zero")
	g.tick(0.55)
	check(is_equal_approx(g.snapshot("local").reload_progress,0.5),"normal reload halfway")
	check(g.fire("local")==0,"no shots during reload")
	g.tick(0.56)
	check(not g.snapshot("local").reloading and g.snapshot("local").clip==12 and g.snapshot("local").ammo==23,"unchanged reload outcome")
	g.players.local.perks.append("quick_reload")
	check(g.fire("local")==20 and g.reload("local"),"quick reload starts")
	g.tick(0.4)
	check(is_equal_approx(g.snapshot("local").reload_progress,0.5),"quick reload halfway")
	g.tick(0.41)
	check(not g.snapshot("local").reloading and g.snapshot("local").clip==12,"quick reload completes")
	print("Weapon motion 0.30 failures: ",failures)
	quit(1 if failures else 0)
