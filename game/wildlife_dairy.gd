extends RefCounted
## One portion per milking, only from healthy mothers with a healthy dependent calf.
const CARRY = preload("res://game/carry_slots.gd")
const NEEDS = preload("res://game/wildlife_needs.gd")
const MILK_INTERVAL := 120.0
const REACH := 2.8

static func eligible(mother: Dictionary, calf: Dictionary) -> bool:
	if mother.get("model")!="Cow" or bool(mother.get("juvenile",false)) or not NEEDS.well_fed(mother): return false
	if not bool(calf.get("juvenile",false)) or calf.get("model") not in ["Cow","Bull"]: return false
	if int(mother.get("id",0))<=0 or int(calf.get("mother_id",0))!=int(mother.get("id",0)): return false
	for entry in [mother,calf]:
		if bool(entry.get("dead",false)) or bool(entry.get("infected",false)) or float(entry.get("incubation",0.0))>0.0: return false
	return true

static func collect(state: Dictionary, mother: Dictionary, calf: Dictionary) -> bool:
	if not state.get("alive",false) or not eligible(mother,calf) or float(mother.get("milk_rest",0.0))>0.0: return false
	if not CARRY.try_change(state,{"milk":1}): return false
	mother.milk_rest=MILK_INTERVAL
	return true
