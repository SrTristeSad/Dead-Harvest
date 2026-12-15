extends SceneTree
const SITES=preload("res://game/settlement.gd")
const SUPPLIES=preload("res://game/site_supplies.gd")
const LOOT=preload("res://game/loot.gd")

func _initialize() -> void:
	for id in range(SITES.SITE_NAMES.size()):
		var reward: Dictionary=SITES.reward_for(id)
		var plan: Array[Dictionary]=SITES.cache_plan(id)
		assert(plan.size()==(3 if SUPPLIES.EXTRA_FIXTURES.has(id) else 2) and plan==SITES.cache_plan(id))
		assert(plan[0].at.distance_to(plan[1].at)>1.0)
		var total: Dictionary={}
		var seen_categories: Array[String]=[]
		var seen_fixtures: Array[int]=[]
		for item in plan:
			assert(item.kind not in seen_categories)
			seen_categories.append(item.kind)
			if item.has("fixture"):
				assert(int(item.fixture) not in seen_fixtures)
				seen_fixtures.append(int(item.fixture))
			assert(item.at.is_finite() and item.loot==LOOT.contents(item.loot))
			assert(not item.loot.is_empty() and SUPPLIES.valid_kind(item.kind))
			assert(ResourceLoader.exists(SUPPLIES.MODELS[item.kind]))
			assert(not SUPPLIES.label(item.kind).is_empty())
			for key in item.loot: total[key]=int(total.get(key,0))+int(item.loot[key])
		assert(total==reward)
		assert(plan[0].kind!=plan[1].kind)
		if SUPPLIES.FIXTURE_SLOTS.has(id):
			var index: int=int(plan[1].fixture)
			var interiors: Array[Dictionary]=SITES.interior_items(id)
			assert(index==int(SUPPLIES.FIXTURE_SLOTS[id]) and plan[1].at==interiors[index].at)
			assert(SITES.INTERIORS.FIXTURE_LABELS.has(interiors[index].asset))
			assert(not SITES.cache_plan(id,SITES.LEGACY_LAYOUT)[1].has("fixture"))
		else: assert(not plan[1].has("fixture"))
		var legacy: Array[Dictionary]=SITES.cache_plan(id,SITES.LEGACY_LAYOUT)
		assert(legacy.size()==2 and legacy==SUPPLIES.plan(id,reward,SITES.loot_offset(id)))
		if SUPPLIES.EXTRA_FIXTURES.has(id):
			var spec: Array=SUPPLIES.EXTRA_FIXTURES[id]
			var extra: Dictionary=plan[2]
			var slot: int=int(spec[0])
			var items: Array[Dictionary]=SITES.interior_items(id)
			assert(extra.fixture==slot and extra.at==items[slot].at and extra.kind==spec[2])
			assert(SITES.INTERIORS.FIXTURE_LABELS.has(items[slot].asset))
			for key in extra.loot: assert(key in spec[3])
			var donor: Dictionary=legacy[int(spec[1])].loot.duplicate(true)
			for key in extra.loot:
				assert(donor[key]==extra.loot[key])
				donor.erase(key)
			assert(plan[int(spec[1])].loot==donor and not donor.is_empty())
			assert(SUPPLIES.fallback_offset(id,slot).distance_to(SUPPLIES.secondary_offset(id))>0.8)
			assert(SUPPLIES.fallback_offset(id,slot).distance_to(SITES.loot_offset(id))>0.8)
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
	var body:=StaticBody3D.new()
	var cache:=Node3D.new()
	cache.set_meta("loot",{"food":1})
	cache.set_meta("site_fixture_body",body)
	body.set_meta("site_fixture_cache",cache)
	assert(SUPPLIES.linked_cache(body,[cache])==cache and SUPPLIES.linked_body(cache)==body)
	assert(SUPPLIES.linked_cache(body,[])==null)
	cache.set_meta("loot",{})
	assert(SUPPLIES.linked_cache(body,[cache])==null)
	cache.free()
	assert(SUPPLIES.linked_cache(body,[])==null)
	body.free()
	print("Site supplies: 13 conserved budgets, 8 extra furniture caches, distinct fallback positions, legacy plans and completion counts")
	quit()
