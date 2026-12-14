extends SceneTree
const POLICY = preload("res://game/wildlife_policy.gd")

func _initialize() -> void:
	var failures: int = 0
	if POLICY.decide("cow",false,false,false) != POLICY.Intent.IDLE:
		failures += 1
	if POLICY.decide("cow",false,true,false,true) != POLICY.Intent.ATTACK:
		failures += 1
	if POLICY.decide("cow",false,false,false,false,true,true) != POLICY.Intent.FOLLOW_MOTHER:
		failures += 1
	if POLICY.decide("cow",false,true,false,false,true,true) != POLICY.Intent.FLEE:
		failures += 1
	for kind in POLICY.SPECIES:
		if POLICY.decide(kind,true,true,false) != POLICY.Intent.ATTACK:
			failures += 1
	if POLICY.loot_is_edible(true):
		failures += 1
	print("Wildlife policy: ", failures, " failures")
	quit(0 if failures == 0 else 1)
