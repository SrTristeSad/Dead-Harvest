extends RefCounted
## Equipment references and individual stacks. Resource totals stay authoritative
## while older crafting, storage and farming systems are migrated.
const HANDS := 2
const PACK := 16 # Legacy basic pack size.
const MAX_PACK := 32
const PACK_SIZES := [0,16,24,32]
const PACK_NAMES := ["Sem mochila","Mochila básica","Mochila reforçada","Mochila grande"]
const PACK_RECIPES := [{},{"wood":12},{"wood":24,"iron":4},{"wood":32,"steel":6}]
const HIDE_PACK_RECIPES := [{},{"hide":4},{"hide":6,"iron":4},{"hide":8,"steel":6}]
const QUICK := 8
const PACK_WOOD := 12
const PACK_STONE := 0
const PROTECTION = preload("res://game/protection.gd")
const RODS = preload("res://game/fishing_rods.gd")
const ARMOR_LIFE = PROTECTION.LIFE
const LIMITS := {"gear":32,"plate":32,"wire":32,"furniture_pump":1,"furniture_shower":1,"furniture_switch":1,"furniture_floodlight":1,"scrap_iron":32,"scrap_steel":32,"scrap_copper":32,"scrap_glass":32,"scrap_wood":32,"scrap_cloth":32,"scrap_engine":32,"scrap_battery":32,"scrap_tire":32,"scrap_tank":32,"furniture_recycler":1,"wood":32,"stone":32,"raw_iron":32,"iron":32,"coal":32,"steel":32,"raw_copper":32,"copper":32,"glass":32,"fuel":10,"food":16,"ammo":64,"seed_greens":32,"seed_carrot":32,"seed_tomato":32,"greens":16,"carrot":16,"tomato":16,"fish":16,"eggs":16,"saplings":32,"raw_meat":16,"hide":16,"milk":8,"water":12,"clean_water":12,"furniture_bench":1,"furniture_chest":1,"furniture_bed":1,"furniture_furnace":1,"furniture_generator":1,"furniture_lamp":1,"furniture_sprinkler":1,"furniture_trough_feed":1,"furniture_trough_water":1,"furniture_rain_collector":1,"furniture_water_station":1,"furniture_water_tank":1,"pipe_kit":8,"part_handle":8,"part_handle_reinforced":8,"part_axe_wood":8,"part_pick_wood":8,"part_axe_stone":8,"part_pick_stone":8,"part_handle_heavy":8,"part_axe_iron":8,"part_pick_iron":8,"part_axe_steel":8,"part_pick_steel":8,"part_plank":8,"furniture_table":1,"furniture_chair":1,"furniture_shelf":1,"furniture_sofa":1,"furniture_torch":1,"hand_lantern":1,"cloth":16,"bandage":6,"medkit":2,"part_vehicle_engine":1,"part_vehicle_battery":1,"part_vehicle_tank":1,"part_vehicle_tire":1}

static func catalog(p: Dictionary) -> Array[String]:
	var result: Array[String]=[]
	for item in p.get("tools",[]):
		var key := "item:%d" % int(item.id)
		if key not in result: result.append(key)
	for gun in p.get("owned_weapons",[]):
		var key := "gun:%s" % str(gun)
		if key not in result: result.append(key)
	var reserve: Variant=p.get("armor_reserve",{})
	if reserve is Dictionary:
		for tier in [1,2]:
			if tier!=int(p.get("armor_tier",0)) and reserve.has(str(tier)):
				result.append("armor:%d" % tier)
	return result

static func armor_item(p: Dictionary, key: String) -> Dictionary:
	if not key.begins_with("armor:"): return {}
	var tier: int=int(key.trim_prefix("armor:"))
	if tier not in [1,2] or tier==int(p.get("armor_tier",0)): return {}
	var reserve: Variant=p.get("armor_reserve",{})
	if not reserve is Dictionary or not reserve.has(str(tier)): return {}
	return {"kind":"armor","tier":tier,"wear":clampi(int(reserve[str(tier)]),0,ARMOR_LIFE[tier])}

# Older saves contain only the boolean. Keep it authoritative for equipped state.
static func pack_tier(p: Dictionary) -> int:
	return clampi(int(p.get("backpack_tier",1)),1,PACK_SIZES.size()-1) if p.get("backpack",false) else 0

static func pack_size(p: Dictionary) -> int:
	return int(PACK_SIZES[pack_tier(p)])

static func capacity(p: Dictionary) -> int:
	return HANDS+pack_size(p)

static func next_pack_recipe(p: Dictionary, use_hide: bool=false) -> Dictionary:
	var target: int=pack_tier(p)+1
	var recipes: Array=HIDE_PACK_RECIPES if use_hide else PACK_RECIPES
	return recipes[target].duplicate() if target<recipes.size() else {}

static func can_upgrade_pack(p: Dictionary, use_hide: bool=false) -> bool:
	if p.is_empty() or not p.get("alive",true): return false
	var recipe := next_pack_recipe(p,use_hide)
	if recipe.is_empty(): return false
	for kind in recipe:
		if int(p.get(kind,0))<int(recipe[kind]): return false
	return true

# Upgrade the equipped pack in place; no shrinking or extra loose pack item.
# Check the entire recipe before consuming anything, then grow the slot array.
static func upgrade_pack(p: Dictionary, use_hide: bool=false) -> bool:
	if not can_upgrade_pack(p,use_hide): return false
	var target: int=pack_tier(p)+1
	var recipe: Dictionary=next_pack_recipe(p,use_hide)
	for kind in recipe:
		p[kind]=int(p.get(kind,0))-int(recipe[kind])
	p.backpack=true
	p.backpack_tier=target
	sync(p)
	return true

static func quick_count(p: Dictionary) -> int:
	return QUICK if p.get("backpack",false) else HANDS

static func stack(p: Dictionary, key: String) -> Dictionary:
	return p.get("carry_stacks",{}).get(key,{})

# Read-only: only a stack in the selected quick slot can appear in the hands.
static func selected_stack_kind(p: Dictionary) -> String:
	var slots: Array=p.get("carry_slots",[])
	var selected: int=int(p.get("carry_selected",0))
	if selected<0 or selected>=mini(slots.size(),quick_count(p)): return ""
	var record: Dictionary=stack(p,str(slots[selected]))
	var kind: String=str(record.get("kind",""))
	return kind if LIMITS.has(kind) and int(record.get("count",0))>0 and int(p.get(kind,0))>0 else ""

static func new_stack(p: Dictionary, kind: String, amount: int) -> String:
	var uid: int=maxi(1,int(p.get("next_stack_id",1)))
	while p.carry_stacks.has("stack:%d" % uid): uid+=1
	p.next_stack_id=uid+1
	var key := "stack:%d" % uid
	p.carry_stacks[key]={"kind":kind,"count":amount}
	return key

static func sync(p: Dictionary, legacy: bool=false) -> void:
	if p.is_empty(): return
	var owned := catalog(p)
	if not p.has("backpack"): p.backpack=legacy
	p.backpack_tier=pack_tier(p)
	if not p.get("carry_stacks") is Dictionary: p.carry_stacks={}
	var source: Array=p.get("carry_slots",p.get("item_hotbar",[]))
	var slots: Array[String]=[]
	var used: Array[String]=[]
	var remaining: Dictionary={}
	for kind in LIMITS: remaining[kind]=maxi(0,int(p.get(kind,0)))
	var kept: Dictionary={}
	for i in range(capacity(p)):
		var key: String=str(source[i]) if i<source.size() else ""
		if key=="weapon": key="gun:%s" % str(p.get("weapon","pistol"))
		if key in used: key=""
		elif key.begins_with("stack:"):
			var record := stack(p,key)
			var kind: String=str(record.get("kind",""))
			var amount: int=mini(mini(maxi(0,int(record.get("count",0))),int(LIMITS.get(kind,0))),int(remaining.get(kind,0)))
			if amount<=0: key=""
			else:
				kept[key]={"kind":kind,"count":amount}
				remaining[kind]-=amount
		elif key not in owned: key=""
		slots.append(key)
		if not key.is_empty(): used.append(key)
	p.carry_stacks=kept
	var overflow: Array[String]=[]
	for key in owned:
		if key in used: continue
		var free := slots.find("")
		if free>=0: slots[free]=key
		else: overflow.append(key)
	# First fill existing partial stacks; only allocate new slots when needed.
	for key in slots:
		if not kept.has(key): continue
		var record: Dictionary=kept[key]
		var kind: String=record.kind
		var add: int=mini(int(remaining[kind]),int(LIMITS[kind])-int(record.count))
		record.count+=add
		remaining[kind]-=add
	var excess: Dictionary={}
	for kind in LIMITS:
		while int(remaining[kind])>0:
			var free := slots.find("")
			if free<0:
				excess[kind]=remaining[kind]
				break
			var amount: int=mini(int(remaining[kind]),int(LIMITS[kind]))
			slots[free]=new_stack(p,kind,amount)
			remaining[kind]-=amount
	p.carry_slots=slots
	p.carry_overflow=overflow
	p.resource_overflow=excess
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

static func space_for(p: Dictionary, kind: String) -> int:
	if not p.has("carry_slots") or not LIMITS.has(kind): return 2147483647
	sync(p)
	if int(p.resource_overflow.get(kind,0))>0: return 0
	var free: int=0
	for key in p.carry_slots:
		if key=="": free+=int(LIMITS[kind])
		else:
			var record := stack(p,key)
			if record.get("kind","")==kind: free+=int(LIMITS[kind])-int(record.count)
	return free

# Apply multi-item recipes/harvests atomically: consume inputs before checking
# outputs, and never change the live inventory when a result will not fit.
static func try_change(p: Dictionary, changes: Dictionary) -> bool:
	if p.is_empty(): return false
	var trial: Dictionary=p.duplicate(true)
	for kind in changes:
		if not LIMITS.has(kind): return false
		var delta: int=int(changes[kind])
		if delta<0:
			if int(trial.get(kind,0)) < -delta: return false
			trial[kind]=int(trial.get(kind,0))+delta
	for kind in changes:
		var delta: int=int(changes[kind])
		if delta<=0: continue
		if space_for(trial,str(kind))<delta: return false
		trial[kind]=int(trial.get(kind,0))+delta
	for kind in changes: p[kind]=int(trial.get(kind,0))
	if p.has("carry_slots"): sync(p)
	return true

# Import legacy farming counters once. Existing overflow is preserved by sync.
static func migrate_farming(p: Dictionary, totals: Dictionary) -> void:
	if p.get("farm_slots",false): return
	for kind in ["seed_greens","seed_carrot","seed_tomato","greens","carrot","tomato"]:
		p[kind]=maxi(0,int(totals.get(kind,0)))
	p.farm_slots=true

# Legacy production counters are imported exactly once, independently of crops.
static func migrate_homestead(p: Dictionary, totals: Dictionary) -> void:
	if p.get("homestead_slots",false): return
	for kind in ["fish","eggs","saplings"]:
		p[kind]=maxi(0,int(totals.get(kind,0)))
	p.homestead_slots=true

static func split(p: Dictionary, index: int) -> bool:
	sync(p)
	if index<0 or index>=p.carry_slots.size(): return false
	var record := stack(p,p.carry_slots[index])
	var free: int=p.carry_slots.find("")
	if free<0 or int(record.get("count",0))<2: return false
	var half: int=floori(float(record.count)/2.0)
	record.count-=half
	p.carry_slots[free]=new_stack(p,str(record.kind),half)
	return true

static func merge_or_swap(p: Dictionary, a: int, b: int) -> bool:
	sync(p)
	if a<0 or b<0 or a>=p.carry_slots.size() or b>=p.carry_slots.size() or a==b: return false
	var x := stack(p,p.carry_slots[a])
	var y := stack(p,p.carry_slots[b])
	if not x.is_empty() and x.get("kind")==y.get("kind"):
		var count: int=mini(int(x.count),int(LIMITS[x.kind])-int(y.count))
		if count<=0: return false
		x.count-=count
		y.count+=count
		if int(x.count)==0:
			p.carry_stacks.erase(p.carry_slots[a])
			p.carry_slots[a]=""
		return true
	return swap(p,a,b)

static func remove_stack(p: Dictionary,index: int) -> Dictionary:
	sync(p)
	if index<0 or index>=p.carry_slots.size(): return {}
	var key: String=p.carry_slots[index]
	var record := stack(p,key)
	if record.is_empty(): return {}
	var kind: String=record.kind
	var count: int=record.count
	p[kind]=maxi(0,int(p.get(kind,0))-count)
	p.carry_slots[index]=""
	p.carry_stacks.erase(key)
	sync(p)
	var result: Dictionary={}
	result[kind]=count
	return result

static func craft_pack(p: Dictionary) -> bool:
	if pack_tier(p)!=0: return false
	return upgrade_pack(p)

static func recover_overflow(p: Dictionary, key: String, target: int) -> bool:
	sync(p)
	if target<0 or target>=p.carry_slots.size() or key not in p.carry_overflow: return false
	if not stack(p,p.carry_slots[target]).is_empty(): return false
	p.carry_slots[target]=key
	sync(p)
	return true

# Ground equipment contains its own condition, not a reference to a player slot.
# Weapons are still unique by model. Unload their magazine into the same crate.
static func remove_equipment(p: Dictionary, index: int) -> Dictionary:
	sync(p)
	if index<0 or index>=p.carry_slots.size(): return {}
	var key: String=p.carry_slots[index]
	var result: Dictionary={}
	if key.begins_with("item:"):
		var uid: int=int(key.trim_prefix("item:"))
		for item in p.tools:
			if int(item.id)!=uid: continue
			result.equipment={"kind":str(item.kind),"tier":int(item.tier),"wear":int(item.wear)}
			p.tools.erase(item)
			if int(p.get("active_tool",-1))==uid:
				p.active_tool=-1
				p.tool_wear=0
			break
	elif key.begins_with("armor:"):
		var armor := armor_item(p,key)
		if armor.is_empty(): return {}
		result.equipment=armor
		p.armor_reserve.erase(str(armor.tier))
	elif key.begins_with("gun:"):
		var gun: String=key.trim_prefix("gun:")
		if gun not in p.owned_weapons: return {}
		result.equipment={"kind":"gun","model":gun}
		p.owned_weapons.erase(gun)
		if str(p.get("weapon",""))==gun:
			if int(p.get("clip",0))>0: result.ammo=int(p.clip)
			p.clip=0
			p.reload_at=0.0
	if result.is_empty(): return {}
	p.carry_slots[index]=""
	sync(p)
	return result

static func receive_equipment(p: Dictionary, item: Dictionary) -> bool:
	var kind: String=str(item.get("kind",""))
	if kind not in ["axe","pick","rod","gun","armor"] or not room(p): return false
	if kind=="armor":
		var tier: int=int(item.get("tier",0))
		if tier not in [1,2] or tier==int(p.get("armor_tier",0)): return false
		if not p.get("armor_reserve") is Dictionary: p.armor_reserve={}
		if p.armor_reserve.has(str(tier)): return false
		p.armor_reserve[str(tier)]=clampi(int(item.get("wear",0)),0,ARMOR_LIFE[tier])
	elif kind=="gun":
		var gun: String=str(item.get("model",""))
		if gun not in ["pistol","rifle","heavy"] or gun in p.get("owned_weapons",[]): return false
		p.owned_weapons.append(gun)
	else:
		var tier: int=int(item.get("tier",-1))
		if tier<0 or tier>3 or (kind=="rod" and not RODS.valid_tier(tier)): return false
		var uid: int=maxi(1,int(p.get("next_tool_id",1)))
		while ("item:%d" % uid) in catalog(p): uid+=1
		p.next_tool_id=uid+1
		p.tools.append({"id":uid,"kind":kind,"tier":tier,"wear":0 if kind=="rod" else clampi(int(item.get("wear",0)),0,[0,90,180,300][tier])})
		if kind!="rod": p.tool_tier=maxi(int(p.get("tool_tier",0)),tier)
	sync(p)
	return true


# One-time conversion of the legacy ownership flag. Preserve an old rod even
# if all slots are occupied; sync places it in compatibility overflow.
static func migrate_rod(p: Dictionary, owned: bool) -> void:
	if p.get("rod_slots",false): return
	p.rod_slots=true
	if not owned: return
	for item in p.get("tools",[]):
		if item.get("kind","")=="rod": return
	var uid: int=maxi(1,int(p.get("next_tool_id",1)))
	while ("item:%d" % uid) in catalog(p): uid+=1
	p.next_tool_id=uid+1
	p.tools.append({"id":uid,"kind":"rod","tier":0,"wear":0})

static func selected_rod(p: Dictionary) -> int:
	var slots: Array=p.get("carry_slots",[])
	var index: int=int(p.get("carry_selected",0))
	if index<0 or index>=mini(slots.size(),quick_count(p)): return -1
	var key: String=str(slots[index])
	if not key.begins_with("item:"): return -1
	var uid: int=int(key.trim_prefix("item:"))
	for item in p.get("tools",[]):
		if int(item.id)==uid and item.get("kind","")=="rod": return uid
	return -1

static func craft_rod(p: Dictionary,tier: int=0) -> bool:
	if not p.get("alive",false) or not RODS.valid_tier(tier): return false
	var trial: Dictionary=p.duplicate(true)
	if not try_change(trial,RODS.debit(tier)): return false
	if not receive_equipment(trial,{"kind":"rod","tier":tier,"wear":0}): return false
	p.merge(trial,true)
	return true
