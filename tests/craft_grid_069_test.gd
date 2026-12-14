extends SceneTree
const GRID = preload("res://game/craft_grid.gd")
const FURNITURE = preload("res://game/furniture.gd")
const RULES = preload("res://game/rules.gd")
const PARTS = preload("res://game/recipe_parts.gd")

func _initialize() -> void:
	var recipes: Array[Dictionary]=GRID.catalogue()
	var ids: Array[String]=[]
	for item in recipes:
		assert(item.id not in ids)
		ids.append(item.id)
		assert(ResourceLoader.exists("res://assets/ui/%s.svg" % item.icon))
		assert(PARTS.sum_parts(PARTS.layout(str(item.id),item.cost))==item.cost)
		if item.id.begins_with("place_"): assert(item.cost==FURNITURE.recipe_cost(item.id.trim_prefix("place_")))
	assert("place_bench" in ids and "place_chest" in ids and "backpack" in ids)
	assert(FURNITURE.recipe_cost("bench")=={"wood":12})
	assert(FURNITURE.recipe_cost("chest")=={"wood":12})
	assert(FURNITURE.recipe_cost("unknown").is_empty())
	for key in RULES.GEAR: assert("gear_"+str(key) in ids)
	for key in RULES.MAG_UPGRADES: assert("mag_"+str(key) in ids)
	for key in RULES.ARMOR_RECIPES: assert(key in ids)
	for id in ["rod","ammo","repair_tool","repair_armor","cook_greens","cook_carrot","cook_tomato","cook_fish","cook_egg","cook_raw_meat","cook_milk","backpack_hide","place_trough_feed","place_trough_water"]: assert(id in ids)
	# Distinct layouts for identical costs, with one shared resource budget.
	var pick_cells: Array[Dictionary]=PARTS.layout("gear_wood_pick",{"wood":4})
	var axe_cells: Array[Dictionary]=PARTS.layout("gear_wood_axe",{"wood":4})
	assert(pick_cells!=axe_cells and pick_cells.size()==4 and axe_cells.size()==4)
	assert(pick_cells[3].purpose=="Cabo" and axe_cells[0].purpose=="Lâmina")
	assert(PARTS.sum_parts(pick_cells)=={"wood":4})
	assert(PARTS.sum_parts(PARTS.layout("gear_stone_tool",{"wood":4,"stone":8}))=={"wood":4,"stone":8})
	var available: Dictionary={"wood":3}
	var reserved: Dictionary=PARTS.filled(pick_cells,available)
	assert(PARTS.reserved_for(pick_cells,reserved,"wood")==3)
	assert(PARTS.missing({"wood":4},available)=={"wood":1})
	assert(PARTS.reserved_for(pick_cells,PARTS.clamp_reservations(pick_cells,{0:99,1:99,3:99},available),"wood")==3)
	assert(available=={"wood":3})
	for pack_cost in RULES.CARRY.PACK_RECIPES:
		assert(PARTS.sum_parts(PARTS.layout("backpack",pack_cost))==pack_cost)
	# Full hands: a failed ground placement must not spend ingredients.
	var rules := RULES.new()
	rules.survival_mode=true
	var state: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	state.tools=[state.tools[0]]
	state.wood=8
	RULES.CARRY.sync(state)
	assert(RULES.CARRY.capacity(state)==2 and not RULES.CARRY.room(state))
	var rejected: String=rules.craft_gear("local","wood_pick",false,func(_items: Dictionary): return false)
	assert(rejected.contains("Sem espaço") and state.wood==8 and state.tools.size()==1)
	var drops: Array[Dictionary]=[]
	var accepted: String=rules.craft_gear("local","wood_pick",false,func(items: Dictionary):
		drops.append(items.duplicate(true))
		return true)
	assert(accepted.contains("chão") and state.wood==4 and state.tools.size()==1)
	assert(drops.size()==1 and drops[0].equipment=={"kind":"pick","tier":0,"wear":0})
	var next: String=rules.craft_gear("local","wood_pick",false,func(_items: Dictionary): return false)
	assert(next.ends_with("fabricada!") and state.wood==0 and state.tools.size()==2)
	var pack: Dictionary={"alive":true,"wood":12,"carry_slots":[],"backpack":false}
	assert(FURNITURE.craft_item(pack,"bench").contains("inventário"))
	assert(int(pack.get("furniture_bench",0))==1 and pack.wood==0)
	var full: Dictionary={"alive":true,"wood":32,"stone":32,"carry_slots":[],"backpack":false}
	var furniture_drops: Array[Dictionary]=[]
	assert(FURNITURE.craft_item(full,"bench",func(items: Dictionary):
		furniture_drops.append(items)
		return true).contains("chão"))
	assert(full.wood==20 and furniture_drops[0]=={"furniture_bench":1})
	var freed=Node3D.new()
	freed.free()
	var actor=preload("res://game/actor.gd").new()
	assert(not actor.valid_prey(freed))
	assert(not actor.strike_prey(freed,2.0))
	actor.free()
	# Both crafting paths have exactly the same raw cost.
	for key in RULES.TOOL_PARTS.ASSEMBLY:
		var raw: Dictionary={}
		for material in ["wood","stone","iron","steel"]:
			if int(RULES.GEAR[key].get(material,0))>0: raw[material]=int(RULES.GEAR[key][material])
		assert(RULES.TOOL_PARTS.raw_cost(key)==raw)
		assert("assemble_"+str(key) in ids)
	for key in RULES.TOOL_PARTS.PARTS:
		assert(key in ids and RULES.CARRY.LIMITS.has(key))
	var crafter: Dictionary=rules.join("components")
	rules.ensure_tools("components")
	crafter.backpack=true
	crafter.wood=4
	RULES.CARRY.sync(crafter)
	assert(rules.craft_component("components","part_handle").contains("inventário"))
	assert(rules.craft_component("components","part_pick_wood").contains("inventário"))
	assert(crafter.wood==0 and int(crafter.part_handle)==1 and int(crafter.part_pick_wood)==1)
	assert(rules.craft_gear("components","wood_axe",false,Callable(),true).contains("insuficientes"))
	assert(rules.craft_gear("components","wood_pick",false,Callable(),true).contains("fabricada"))
	assert(crafter.wood==0 and crafter.part_handle==0 and crafter.part_pick_wood==0 and rules.tool_items("components").size()==3)
	assert(rules.craft_gear("components","wood_pick",false,Callable(),true).contains("insuficientes"))
	assert(preload("res://game/loot.gd").ground_contents({"part_axe_stone":2})=={"part_axe_stone":2})
	var blocked: Dictionary=rules.join("component_overflow")
	rules.ensure_tools("component_overflow")
	blocked.tools=[blocked.tools[0]]
	blocked.wood=8
	RULES.CARRY.sync(blocked)
	assert(rules.craft_component("component_overflow","part_handle",func(_items: Dictionary): return false).contains("Sem espaço"))
	assert(blocked.wood==8 and int(blocked.get("part_handle",0))==0)
	var ground_parts: Array[Dictionary]=[]
	assert(rules.craft_component("component_overflow","part_handle",func(items: Dictionary):
		ground_parts.append(items)
		return true).contains("chão"))
	assert(blocked.wood==7 and ground_parts==[{"part_handle":1}])
	print("Craft grid catalogue, physical assembly, material conservation and overflow checks passed")
	quit()
