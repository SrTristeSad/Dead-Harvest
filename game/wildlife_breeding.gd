extends RefCounted
## Cattle reproduction uses simulation time, not wall clock or automatic respawns.
const NEEDS = preload("res://game/wildlife_needs.gd")
const GESTATION_SECONDS := 180.0
const MATURITY_SECONDS := 360.0
const REST_SECONDS := 240.0
const MATE_RADIUS := 10.0
const MAX_CATTLE := 12
const MAX_LIVING := 32

static func healthy(entry: Dictionary) -> bool:
	return not bool(entry.get("infected",false)) and not bool(entry.get("dead",false)) and float(entry.get("incubation",0.0))<=0.0

static func can_conceive(cow: Dictionary, bull: Dictionary, has_calf: bool, distance: float, cattle_count: int, living_count: int) -> bool:
	return cow.get("model")=="Cow" and bull.get("model")=="Bull" and not bool(cow.get("juvenile",false)) and not bool(bull.get("juvenile",false)) and healthy(cow) and healthy(bull) and NEEDS.well_fed(cow) and NEEDS.well_fed(bull) and not has_calf and float(cow.get("gestation",0.0))==0.0 and float(cow.get("breed_rest",0.0))==0.0 and distance<=MATE_RADIUS and cattle_count<MAX_CATTLE and living_count<MAX_LIVING

static func calf_model(id: int) -> String:
	return "Cow" if id%2==0 else "Bull"

static func tick_progress(progress: float, delta: float, limit: float) -> float:
	return minf(limit,maxf(0.0,progress)+maxf(0.0,delta))
