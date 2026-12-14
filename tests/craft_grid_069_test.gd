extends SceneTree
const GRID = preload("res://game/craft_grid.gd")
const FURNITURE = preload("res://game/furniture.gd")
const RULES = preload("res://game/rules.gd")

func _initialize() -> void:
	var recipes: Array[Dictionary]=GRID.catalogue()
	var ids: Array[String]=[]
	for item in recipes:
		assert(item.id not in ids)
		ids.append(item.id)
		assert(ResourceLoader.exists("res://assets/ui/%s.svg" % item.icon))
		if item.id.begins_with("place_"): assert(item.cost==FURNITURE.recipe_cost(item.id.trim_prefix("place_")))
	assert("place_bench" in ids and "place_chest" in ids and "backpack" in ids)
	assert(FURNITURE.recipe_cost("bench")=={"wood":12})
	assert(FURNITURE.recipe_cost("chest")=={"wood":12})
	assert(FURNITURE.recipe_cost("unknown").is_empty())
	for key in RULES.GEAR: assert("gear_"+str(key) in ids)
	for key in RULES.MAG_UPGRADES: assert("mag_"+str(key) in ids)
	for key in RULES.ARMOR_RECIPES: assert(key in ids)
	for id in ["rod","ammo","repair_tool","repair_armor","cook_greens","cook_carrot","cook_tomato","cook_fish","cook_egg"]: assert(id in ids)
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
	print("Craft grid catalogue and overflow checks passed")
	quit()
