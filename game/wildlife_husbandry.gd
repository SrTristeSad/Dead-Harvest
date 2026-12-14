extends RefCounted
## Feeding builds trust, not immunity to danger. No new animal models.
const CARRY = preload("res://game/carry_slots.gd")
const NEEDS = preload("res://game/wildlife_needs.gd")
const FEED_KEYS := ["greens","carrot","tomato"]
const TRUST_MAX := 3
const FEED_REST := 20.0
const GUIDE_SECONDS := 90.0
const GUIDE_RANGE := 18.0
const REACH := 3.0

static func eligible(entry: Dictionary) -> bool:
	return entry.get("model") in ["Cow","Bull"] and not bool(entry.get("juvenile",false)) and not bool(entry.get("dead",false)) and not bool(entry.get("infected",false)) and float(entry.get("incubation",0.0))<=0.0

static func feed(state: Dictionary, entry: Dictionary, food: String) -> bool:
	if not state.get("alive",false) or not eligible(entry) or food not in FEED_KEYS or float(entry.get("feed_rest",0.0))>0.0: return false
	if CARRY.selected_stack_kind(state)!=food or not CARRY.try_change(state,{food:-1}): return false
	entry.trust=mini(TRUST_MAX,int(entry.get("trust",0))+1)
	entry.feed_rest=FEED_REST
	entry.satiety=minf(100.0,float(entry.get("satiety",100.0))+NEEDS.FEED_GAIN)
	return true

static func tame(entry: Dictionary) -> bool:
	return eligible(entry) and int(entry.get("trust",0))>=TRUST_MAX
