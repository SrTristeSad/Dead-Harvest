extends RefCounted
## Fictional gameplay wound state. Only real melee contact creates bleeding.
## Time advances in simulation, not while a saved world is closed.
const KEY := "wounds"
const INTERVAL := 6.0
const THRESHOLD := 8
const HEAVY_THRESHOLD := 16
const MAX_SEVERITY := 3
const DURATIONS := [0.0,30.0,45.0,60.0]
const LABELS := ["","Leve","Moderado","Intenso"]

static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	if value.is_empty(): return true
	var severity: Variant=value.get("severity")
	var remaining: Variant=value.get("remaining")
	var credit: Variant=value.get("credit")
	if not severity is int or severity<1 or severity>MAX_SEVERITY: return false
	if not (remaining is float or remaining is int) or not (credit is float or credit is int): return false
	return is_finite(float(remaining)) and is_finite(float(credit)) and float(remaining)>0.0 and float(remaining)<=float(DURATIONS[severity]) and float(credit)>=0.0 and float(credit)<INTERVAL

static func state(pack: Dictionary) -> Dictionary:
	var value: Variant=pack.get(KEY,{})
	return value if valid(value) else {}

static func severity(pack: Dictionary) -> int:
	return int(state(pack).get("severity",0))

static func description(pack: Dictionary) -> String:
	var level: int=severity(pack)
	return "" if level==0 else "Sangramento "+str(LABELS[level]).to_lower()

static func add_contact(pack: Dictionary,actual_damage: int) -> int:
	if not pack.get("alive",false) or int(pack.get("hp",0))<=0 or actual_damage<THRESHOLD: return severity(pack)
	var old: Dictionary=state(pack)
	var previous: int=int(old.get("severity",0))
	var level: int=mini(MAX_SEVERITY,previous+(2 if actual_damage>=HEAVY_THRESHOLD else 1))
	pack[KEY]={"severity":level,"remaining":float(DURATIONS[level]),"credit":float(old.get("credit",0.0))}
	return level

static func advance(pack: Dictionary,delta: float) -> int:
	var wound: Dictionary=state(pack)
	if wound.is_empty() or not pack.get("alive",false) or not is_finite(delta) or delta<=0.0: return 0
	var elapsed: float=minf(delta,float(wound.remaining))
	var total: float=float(wound.credit)+elapsed
	var pulses: int=floori((total+0.000001)/INTERVAL)
	var damage: int=pulses*int(wound.severity)
	var left: float=maxf(0.0,float(wound.remaining)-elapsed)
	if left<=0.000001:
		pack.erase(KEY)
	else:
		wound.remaining=left
		wound.credit=clampf(total-float(pulses)*INTERVAL,0.0,INTERVAL-0.000001)
	return damage

static func treat(pack: Dictionary,kind: String) -> int:
	var wound: Dictionary=state(pack)
	var old: int=int(wound.get("severity",0))
	if old==0 or kind not in ["bandage","medkit"]: return 0
	var level: int=0 if kind=="medkit" else old-1
	if level==0: pack.erase(KEY)
	else:
		wound.severity=level
		wound.remaining=minf(float(wound.remaining),float(DURATIONS[level]))
	return old-level
