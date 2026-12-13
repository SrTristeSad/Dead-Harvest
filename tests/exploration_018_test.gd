extends SceneTree
const SITES = preload("res://game/settlement.gd")
const TERRAIN = preload("res://game/terrain.gd")
const LOOT = preload("res://game/loot.gd")
const BP = preload("res://game/blueprints.gd")

func _initialize() -> void:
	assert(SITES.site_limit(1)==3 and SITES.site_limit(2)==6)
	assert(SITES.reward_for(-1).is_empty() and SITES.reward_for(13).is_empty())
	assert(SITES.reward_for(3).food==6)
	assert(SITES.reward_for(4).raw_iron==15)
	assert(SITES.reward_for(5).copper==4)
	assert(SITES.xp_for(3)==30 and SITES.xp_for(5)==40)
	assert(BP.for_site(3,6).is_empty())
	for id in range(6):
		var reward: Dictionary=SITES.reward_for(id)
		assert(reward==LOOT.contents(reward))
		var state: Dictionary={"alive":true}
		assert(LOOT.grant(state,reward))
		for key in reward: assert(state[key]==reward[key])
	var expanded_count: int=0
	for seed_value in range(12):
		var terrain=TERRAIN.new()
		terrain.generate(seed_value,false)
		var legacy: Array[Dictionary]=SITES.choose_sites(terrain,seed_value,1)
		var expanded: Array[Dictionary]=SITES.choose_sites(terrain,seed_value,2)
		assert(legacy.size()<=3 and expanded.size()<=6)
		assert(expanded==SITES.choose_sites(terrain,seed_value,2))
		assert(expanded.size()>=legacy.size())
		for i in range(legacy.size()): assert(legacy[i]==expanded[i])
		for i in range(expanded.size()):
			var site: Dictionary=expanded[i]
			assert(site.id==i and terrain.flat_area(site.area))
			assert(terrain.dry_area(Vector2(site.at.x,site.at.z),7))
			for j in range(i): assert(site.at.distance_to(expanded[j].at)>=27.0)
		if expanded.size()>3: expanded_count+=1
	assert(expanded_count>0)
	print("Exploration 0.18 checks passed")
	quit()
