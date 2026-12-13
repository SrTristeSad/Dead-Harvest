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
	print("Craft grid 0.69 catalogue checks passed")
	quit()
