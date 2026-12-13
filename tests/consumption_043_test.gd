extends SceneTree
const MOTION = preload("res://game/consumption_motion.gd")
const RULES = preload("res://game/rules.gd")
var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var start := MOTION.sample(0.0)
	var middle := MOTION.sample(MOTION.DURATION*0.5)
	var finish := MOTION.sample(MOTION.DURATION)
	check(start.position==MOTION.REST and finish.position==MOTION.REST,"rest at both endpoints")
	check(start.rotation==Vector3.ZERO and finish.rotation==Vector3.ZERO,"no rotation left over")
	check(middle.position.distance_to(MOTION.MOUTH)<0.02,"food raised toward mouth")
	check(MOTION.sample(-1.0)==start and MOTION.sample(20.0)==finish,"out of range clamped")
	var rules=RULES.new()
	rules.join("local")
	rules.players.local.hp=10
	rules.players.local.food=2
	check(rules.eat("local"),"successful meal")
	var hp: int=rules.players.local.hp
	for i in range(60): MOTION.sample(float(i)/60.0*MOTION.DURATION)
	check(rules.players.local.food==1 and rules.players.local.hp==hp,"animation cannot consume another meal or heal")
	print("Consumption 0.43 failures: ",failures)
	quit(1 if failures else 0)
