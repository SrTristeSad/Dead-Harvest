extends RefCounted
## Equipment slot references; owned tool and gun records remain authoritative.
const HANDS := 2
const PACK := 16
const QUICK := 8
const PACK_WOOD := 12
const PACK_STONE := 4

static func catalog(p: Dictionary) -> Array[String]:
	var result: Array[String]=[]
	for item in p.get("tools",[]):
		var key := "item:%d" % int(item.id)
		if key not in result: result.append(key)
	for gun in p.get("owned_weapons",[]):
		var key := "gun:%s" % str(gun)
		if key not in result: result.append(key)
	return result

static func capacity(p: Dictionary) -> int:
	return HANDS+PACK if p.get("backpack",false) else HANDS

static func quick_count(p: Dictionary) -> int:
	return QUICK if p.get("backpack",false) else HANDS

static func sync(p: Dictionary, legacy: bool=false) -> void:
	if p.is_empty(): return
	var owned := catalog(p)
	if not p.has("backpack"): p.backpack=legacy
	var source: Array=p.get("carry_slots",p.get("item_hotbar",[]))
	var slots: Array[String]=[]
	var used: Array[String]=[]
	for i in range(capacity(p)):
		var key: String=str(source[i]) if i<source.size() else ""
		if key=="weapon": key="gun:%s" % str(p.get("weapon","pistol"))
		if key not in owned or key in used: key=""
		slots.append(key)
		if not key.is_empty(): used.append(key)
	var overflow: Array[String]=[]
	for key in owned:
		if key in used: continue
		var free := slots.find("")
		if free>=0: slots[free]=key
		else: overflow.append(key)
	p.carry_slots=slots
	p.carry_overflow=overflow
	p.carry_selected=clampi(int(p.get("carry_selected",0)),0,quick_count(p)-1)

static func swap(p: Dictionary, a: int, b: int) -> bool:
	sync(p)
	var slots: Array=p.carry_slots
	if a<0 or b<0 or a>=slots.size() or b>=slots.size(): return false
	var old: String=slots[a]
	slots[a]=slots[b]
	slots[b]=old
	return true

static func room(p: Dictionary) -> bool:
	sync(p)
	return "" in p.carry_slots

static func craft_pack(p: Dictionary) -> bool:
	if p.get("backpack",false) or int(p.get("wood",0))<PACK_WOOD or int(p.get("stone",0))<PACK_STONE: return false
	p.wood-=PACK_WOOD
	p.stone-=PACK_STONE
	p.backpack=true
	sync(p)
	return true

static func recover_overflow(p: Dictionary, key: String, target: int) -> bool:
	sync(p)
	if target<0 or target>=p.carry_slots.size() or key not in p.carry_overflow: return false
	p.carry_slots[target]=key
	sync(p)
	return true
