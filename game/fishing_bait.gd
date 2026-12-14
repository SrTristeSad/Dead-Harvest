extends RefCounted
## Optional bait uses existing inventory stacks. No additional saved item type.
## Affinities are gameplay tuning, not a biological simulation.
const CARRY = preload("res://game/carry_slots.gd")
const ORDER := ["","seed_greens","raw_meat"]
const BAITS := {
	"":{"label":"Sem isca","wait":1.0,"affinity":{}},
	"seed_greens":{"label":"Sementes","wait":0.80,"affinity":{"Koi":1.85,"Goldfish":1.90,"Tetra":1.40}},
	"raw_meat":{"label":"Carne crua","wait":0.68,"affinity":{"ArmoredCatfish":1.55,"Betta":1.85,"FlowerHorn":2.05}}
}

static func profile(kind: String) -> Dictionary:
	var data: Dictionary=BAITS.get(kind,BAITS[""])
	return data.duplicate(true)

static func next_available(p: Dictionary,current: String) -> String:
	var index: int=ORDER.find(current)
	for i in range(1,ORDER.size()+1):
		var kind: String=ORDER[posmod(index+i,ORDER.size())]
		if kind.is_empty() or int(p.get(kind,0))>0: return kind
	return ""

static func consume(p: Dictionary,kind: String) -> bool:
	if p.is_empty() or not p.get("alive",false) or not BAITS.has(kind): return false
	if kind.is_empty(): return true
	return CARRY.try_change(p,{kind:-1})

static func wait_seconds(kind: String,base: float) -> float:
	return maxf(0.75,base*float(profile(kind).wait))

static func preference_score(kind: String,species: String,distance: float) -> float:
	var affinities: Dictionary=BAITS.get(kind,BAITS[""]).affinity
	return maxf(0.0,distance)/maxf(1.0,float(affinities.get(species,1.0)))

static func label(kind: String) -> String:
	return str(BAITS.get(kind,BAITS[""]).label)
