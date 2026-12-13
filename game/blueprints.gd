extends RefCounted
## Persistent knowledge, never a tradable or droppable inventory resource.
const ORDER := ["rifle", "heavy", "steel_armor"]
const NAMES := {"rifle":"Rifle", "heavy":"Arma pesada", "steel_armor":"Armadura balística"}

static func for_site(site_id: int, site_count: int) -> Array[String]:
	var result: Array[String]=[]
	if site_id<0 or site_id>=site_count or site_id>=ORDER.size(): return result
	result.append(str(ORDER[site_id]))
	# The last available location holds any remaining designs.
	if site_id==site_count-1:
		for i in range(site_id+1,ORDER.size()): result.append(str(ORDER[i]))
	return result

static func known(state: Dictionary, key: String) -> bool:
	return not NAMES.has(key) or key in state.get("blueprints",[])

static func learn(state: Dictionary, keys: Array) -> Array[String]:
	var added: Array[String]=[]
	if state.is_empty(): return added
	var previous: Array=state.get("blueprints",[])
	var learned: Array[String]=[]
	for key in ORDER:
		if key in previous: learned.append(str(key))
	for key in keys:
		if NAMES.has(key) and key not in learned:
			learned.append(str(key))
			added.append(str(key))
	state["blueprints"]=learned
	return added

static func describe(keys: Array) -> String:
	var names := PackedStringArray()
	for key in keys:
		if NAMES.has(key): names.append(str(NAMES[key]))
	return ", ".join(names)

static func migrate(state: Dictionary, recovered: Array, site_count: int) -> void:
	# Existing equipment and previously recovered sites count as known recipes.
	var keys: Array=[]
	for key in state.get("owned_weapons",[]):
		if NAMES.has(key): keys.append(key)
	if int(state.get("armor_tier",0))>=2 or state.get("armor_reserve",{}).has("2"): keys.append("steel_armor")
	for site_id in recovered: keys.append_array(for_site(int(site_id),site_count))
	# Rare procedural failure must not block progression.
	if site_count==0: keys.append_array(ORDER)
	learn(state,keys)
