extends RefCounted
## Harvest is separate from crate quotas. Raw meat requires cooking.
const CARRY = preload("res://game/carry_slots.gd")
const YIELDS := {
	"deer": [5,3], "wolf": [2,2], "fox": [1,1],
	"cow": [8,5], "bull": [8,5], "horse": [6,4],
	"donkey": [4,3], "alpaca": [3,3], "dog": [2,1]
}
const LABELS := {"deer":"Cervo","wolf":"Lobo","fox":"Raposa","cow":"Vaca","bull":"Touro","horse":"Cavalo","donkey":"Burro","alpaca":"Alpaca","dog":"Cachorro"}
const CORPSE_SECONDS := 300.0

static func resources(kind: String, infected: bool, juvenile: bool) -> Dictionary:
	# Do not grant contaminated meat or hides that can be confused with safe resources.
	if infected or not YIELDS.has(kind): return {}
	var amounts: Array = YIELDS[kind]
	return {"raw_meat":maxi(1,floori(float(amounts[0]) / 2.0)) if juvenile else int(amounts[0]),"hide":maxi(1,floori(float(amounts[1]) / 2.0)) if juvenile else int(amounts[1])}

static func take(state: Dictionary, remaining: Dictionary) -> Dictionary:
	var taken: Dictionary = {}
	if not state.get("alive",false): return taken
	for key in ["raw_meat","hide"]:
		var amount: int = mini(maxi(0,int(remaining.get(key,0))),CARRY.space_for(state,key))
		if amount <= 0: continue
		if not CARRY.try_change(state,{key:amount}): continue
		taken[key] = amount
		remaining[key] = int(remaining[key]) - amount
		if int(remaining[key]) == 0: remaining.erase(key)
	return taken
