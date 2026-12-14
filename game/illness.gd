extends RefCounted
## Fictional survival balance, advanced only in active simulation.
const KEY := "illness"
const RAW_FOOD := ["raw_meat","fish","eggs","milk"]
const DURATION := {"food":75.0,"water":60.0}
const RISK := {"food":0.50,"water":0.25}
const DRAIN := {"food":Vector2(0.18,0.12),"water":Vector2(0.0,0.24)}

static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in value:
		if not DURATION.has(key): return false
		var left: Variant=value[key]
		if not (left is int or left is float) or not is_finite(float(left)) or float(left)<=0.0 or float(left)>float(DURATION[key]): return false
	return true

static func state(pack: Dictionary) -> Dictionary:
	var value: Variant=pack.get(KEY,{})
	return value if valid(value) else {}

static func expose(pack: Dictionary,kind: String,roll: float) -> bool:
	if not pack.get("alive",false) or not RISK.has(kind) or not is_finite(roll) or roll<0.0 or roll>=float(RISK[kind]): return false
	var conditions: Dictionary=state(pack)
	conditions[kind]=float(DURATION[kind])
	pack[KEY]=conditions
	return true

static func advance(pack: Dictionary,dt: float) -> Vector2:
	if not pack.get("alive",false) or not is_finite(dt) or dt<=0.0: return Vector2.ZERO
	var conditions: Dictionary=state(pack)
	var drain:=Vector2.ZERO
	for kind in conditions.keys():
		var elapsed: float=minf(dt,float(conditions[kind]))
		drain+=Vector2(DRAIN[kind])*elapsed
		var left: float=float(conditions[kind])-elapsed
		if left<=0.000001: conditions.erase(kind)
		else: conditions[kind]=left
	if conditions.is_empty(): pack.erase(KEY)
	return drain

static func description(pack: Dictionary) -> String:
	var conditions: Dictionary=state(pack)
	var labels:=PackedStringArray()
	if conditions.has("food"): labels.append("Intoxicação alimentar")
	if conditions.has("water"): labels.append("Mal-estar por água imprópria")
	return " • ".join(labels)
