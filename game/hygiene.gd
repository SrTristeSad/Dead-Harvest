extends RefCounted
## Survival-only risk. A wash prevents future exposure, it doesn't cure illness.
const THRESHOLD:=25.0
const INTERVAL:=60.0
const DURATION:=90.0

static func level(pack: Dictionary) -> float:
	return clampf(float(pack.get("hygiene",100.0)),0.0,100.0)

static func soil(pack: Dictionary,amount: float) -> void:
	if pack.get("alive",false): pack.hygiene=maxf(0.0,level(pack)-amount)

static func wash(pack: Dictionary) -> void:
	pack.hygiene=100.0
	pack.erase("dirty_time")

static func advance(pack: Dictionary,dt: float) -> bool:
	if not pack.get("alive",false) or dt<=0: return false
	soil(pack,dt*0.035)
	var left:=maxf(0.0,float(pack.get("contaminated",0))-dt)
	if left>0:
		pack.contaminated=left
		return false
	pack.erase("contaminated")
	if level(pack)>THRESHOLD: return false
	pack.dirty_time=float(pack.get("dirty_time",0))+dt
	if pack.dirty_time<INTERVAL: return false
	pack.erase("dirty_time")
	pack.contaminated=DURATION
	return true
