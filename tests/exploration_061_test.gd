extends SceneTree
const SITES = preload("res://game/settlement.gd")
const TERRAIN = preload("res://game/terrain.gd")
const LOOT = preload("res://game/loot.gd")
const BP = preload("res://game/blueprints.gd")

func _initialize() -> void:
	assert(SITES.site_limit(1)==3 and SITES.site_limit(2)==6 and SITES.site_limit(3)==9)
	assert(SITES.reward_for(6).seed_carrot==3)
	assert(SITES.reward_for(7).fuel==2)
	assert(SITES.reward_for(8).food==8)
	assert(SITES.reward_for(13).is_empty() and SITES.xp_for(13)==0)
	for id in range(6,9):
		assert(SITES.reward_for(id)==LOOT.contents(SITES.reward_for(id)))
		assert(BP.for_site(id,9).is_empty())
	var has_new := false
	for seed_value in range(12):
		var terrain=TERRAIN.new()
		terrain.generate(seed_value,false)
		var old: Array[Dictionary]=SITES.choose_sites(terrain,seed_value,2)
		var rural: Array[Dictionary]=SITES.choose_sites(terrain,seed_value,3)
		assert(rural==SITES.choose_sites(terrain,seed_value,3))
		assert(rural.size()>=old.size() and rural.size()<=9)
		for i in range(old.size()): assert(old[i]==rural[i])
		for i in range(rural.size()):
			var site: Dictionary=rural[i]
			assert(site.id==i and terrain.flat_area(site.area))
			assert(terrain.dry_area(Vector2(site.at.x,site.at.z),7))
			for j in range(i): assert(site.at.distance_to(rural[j].at)>=(22.0 if i>=6 else 27.0))
		if rural.size()>6: has_new=true
	assert(has_new)
	print("Rural exploration 0.61 checks passed")
	quit()
