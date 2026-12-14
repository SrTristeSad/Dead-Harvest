extends SceneTree
const POLICY = preload("res://game/wildlife_policy.gd")
const HARVEST = preload("res://game/wildlife_harvest.gd")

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
	var corpse: Dictionary = HARVEST.resources("cow",false,false)
	var state: Dictionary = {"alive":true,"carry_slots":[],"backpack":false}
	if HARVEST.resources("cow",true,false) != {}: failures += 1
	if HARVEST.resources("cow",false,true).get("raw_meat",0) >= corpse.get("raw_meat",0): failures += 1
	var taken: Dictionary = HARVEST.take(state,corpse)
	if taken.get("raw_meat",0)!=8 or taken.get("hide",0)!=5 or not corpse.is_empty(): failures += 1
	if not HARVEST.take(state,corpse).is_empty(): failures += 1
	var blocked: Dictionary = {"alive":true,"carry_slots":[],"backpack":false,"wood":32,"stone":32}
	var left: Dictionary = HARVEST.resources("fox",false,false)
	if not HARVEST.take(blocked,left).is_empty() or left.size()!=2: failures += 1
	print("Wildlife policy and harvest: ", failures, " failures")
	quit(0 if failures == 0 else 1)
