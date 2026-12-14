extends SceneTree
const SITES=preload("res://game/settlement.gd")
const SUPPLIES=preload("res://game/site_supplies.gd")
const LOOT=preload("res://game/loot.gd")

func _initialize() -> void:
	for id in range(SITES.SITE_NAMES.size()):
		var reward: Dictionary=SITES.reward_for(id)
		var plan: Array[Dictionary]=SITES.cache_plan(id)
		assert(plan.size()==2 and plan==SITES.cache_plan(id))
		assert(plan[0].at.distance_to(plan[1].at)>1.0)
		var total: Dictionary={}
		for item in plan:
			assert(item.at.is_finite() and item.loot==LOOT.contents(item.loot))
			assert(not item.loot.is_empty() and SUPPLIES.valid_kind(item.kind))
			assert(ResourceLoader.exists(SUPPLIES.MODELS[item.kind]))
			assert(not SUPPLIES.label(item.kind).is_empty())
			for key in item.loot: total[key]=int(total.get(key,0))+int(item.loot[key])
		assert(total==reward)
		assert(plan[0].kind!=plan[1].kind)
	assert(SITES.cache_plan(-1).is_empty() and SITES.cache_plan(13).is_empty())
	var crates: Array=[]
	for id in [0,0,1]:
		var node:=Node3D.new()
		node.set_meta("site_id",id)
		node.set_meta("loot",{"wood":2})
		crates.append(node)
	assert(SUPPLIES.count_remaining(crates,0)==2)
	assert(SUPPLIES.count_remaining(crates,0,crates[0])==1)
	crates[1].set_meta("loot",{})
	assert(SUPPLIES.count_remaining(crates,0,crates[0])==0)
	crates[1].free()
	assert(SUPPLIES.count_remaining(crates,0)==1)
	crates[0].free()
	crates[2].free()
	print("Site supplies: all 13 finite budgets, themed models and completion counts")
	quit()
