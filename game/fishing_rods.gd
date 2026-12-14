extends RefCounted
## Rod grades use the existing equipment tier field, but do not unlock
## mining, combat tools or armor. Rods have no durability system yet.
const PROFILES := [
	{"id":"rod","name":"Vara de pesca","cost":{"wood":6,"iron":2},"bench":false,"wait":1.0,"window":1.0,"shaft":Color("96744c"),"tip":Color("bca479"),"reel":Color("505b62")},
	{"id":"rod_reinforced","name":"Vara reforçada","cost":{"wood":8,"iron":4,"hide":2},"bench":true,"wait":0.90,"window":1.18,"shaft":Color("526366"),"tip":Color("b58a4e"),"reel":Color("7f8d8e")},
	{"id":"rod_precision","name":"Vara de precisão","cost":{"wood":6,"steel":4,"copper":2},"bench":true,"wait":0.80,"window":1.35,"shaft":Color("303d44"),"tip":Color("b9cbcb"),"reel":Color("b67a49")}
]

static func valid_tier(tier: int) -> bool:
	return tier>=0 and tier<PROFILES.size()

static func profile(tier: int) -> Dictionary:
	return PROFILES[clampi(tier,0,PROFILES.size()-1)].duplicate(true)

static func tier_for(recipe: String) -> int:
	for i in range(PROFILES.size()):
		if PROFILES[i].id==recipe: return i
	return -1

static func name_for(tier: int) -> String:
	return str(profile(tier).name)

static func cost(tier: int) -> Dictionary:
	return profile(tier).cost if valid_tier(tier) else {}

static func debit(tier: int) -> Dictionary:
	var out: Dictionary={}
	var recipe: Dictionary=cost(tier)
	for key in recipe: out[key]=-int(recipe[key])
	return out

static func wait_seconds(tier: int,seconds: float) -> float:
	return maxf(0.75,seconds*float(profile(tier).wait))

static func reaction_seconds(tier: int,seconds: float) -> float:
	return seconds*float(profile(tier).window)

static func equipment_tier(p: Dictionary,uid: int) -> int:
	for item in p.get("tools",[]):
		if int(item.id)==uid and item.get("kind","")=="rod":
			return clampi(int(item.get("tier",0)),0,PROFILES.size()-1)
	return 0

static func condition(tier: int) -> String:
	var data: Dictionary=profile(tier)
	if tier<=0: return "Básica"
	return "-%d%% espera / +%d%% reação" % [roundi((1.0-float(data.wait))*100.0),roundi((float(data.window)-1.0)*100.0)]
