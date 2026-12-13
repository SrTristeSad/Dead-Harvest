extends SceneTree
const SITES = preload("res://game/settlement.gd")
const COMMUNITY = preload("res://game/community_sites.gd")
const INTERIORS = preload("res://game/site_interiors.gd")
const TERRAIN = preload("res://game/terrain.gd")
const NAV = preload("res://game/navigation.gd")
const LOOT = preload("res://game/loot.gd")

class FlatTerrain extends RefCounted:
	func dry_area(_p: Vector2,_r: float) -> bool: return true
	func flat_area(_r: Rect2) -> bool: return true

func _initialize() -> void:
	assert(SITES.COMMUNITY_LAYOUT==8)
	assert(SITES.site_limit(7)==11 and SITES.site_limit(8)==13)
	var flat := FlatTerrain.new()
	var legacy := SITES.choose_sites(flat,70,7)
	var current := SITES.choose_sites(flat,70,8)
	assert(legacy.size()==11 and current.size()==13)
	assert(current.slice(0,11)==legacy)
	var complete: int=0
	for seed_value in [0,1,17,68,70,26026,90117,99999]:
		var terrain := TERRAIN.new()
		terrain.generate(seed_value,false)
		legacy=SITES.choose_sites(terrain,seed_value,7)
		current=SITES.choose_sites(terrain,seed_value,8)
		assert(current.size()>=legacy.size() and current.size()<=13)
		assert(current.slice(0,legacy.size())==legacy)
		assert(current==SITES.choose_sites(terrain,seed_value,8))
		for i in range(11,current.size()):
			var site: Dictionary=current[i]
			var at: Vector3=site.at
			assert(site.id==i and terrain.flat_area(site.area))
			assert(terrain.dry_area(Vector2(at.x,at.z),7))
			for j in range(i): assert(at.distance_to(current[j].at)>=22.0)
		if current.size()==13: complete+=1
		print("Community sites seed ",seed_value,": ",current.size()," locations")
	assert(complete>0)
	var area := Rect2(-5,-5,10,10)
	var aisle := Rect2(-1.15,-3.6,2.3,8.6)
	for id in COMMUNITY.IDS:
		var reward: Dictionary=SITES.reward_for(id)
		assert(reward==LOOT.contents(reward) and not reward.is_empty())
		assert(SITES.xp_for(id)>0 and SITES.loot_offset(id)==COMMUNITY.LOOT_AT)
		var obstacles: Array[Rect2]=[]
		var covers: int=0
		for piece in COMMUNITY.parts(id):
			var rect: Rect2=INTERIORS.footprint(piece)
			assert(area.encloses(rect))
			if piece.roof:
				assert(rect.has_point(Vector2(0,-2.75)))
				assert(not piece.nav)
				covers+=1
			if piece.nav:
				assert(not aisle.intersects(rect))
				obstacles.append(rect)
		assert(covers==1)
		var furnishings: Array[Rect2]=[]
		for item in COMMUNITY.furniture(id):
			var rect: Rect2=INTERIORS.footprint(item)
			assert(area.encloses(rect) and not aisle.intersects(rect))
			for obstacle in obstacles: assert(not obstacle.intersects(rect))
			for old in furnishings: assert(not old.intersects(rect))
			furnishings.append(rect)
			assert(ResourceLoader.exists(INTERIORS.ASSET_ROOT+str(item.asset)))
			if not str(item.prop).is_empty(): assert(ResourceLoader.exists(INTERIORS.PROP_ROOT+str(item.prop)))
		obstacles.append_array(furnishings)
		var navigation := NAV.new()
		navigation.configure(obstacles)
		for z in range(-4,8): assert(not navigation.grid.is_point_solid(Vector2i(0,z)))
		assert(navigation.route(COMMUNITY.ENTRY,COMMUNITY.LOOT_AT).size()>1)
	assert(SITES.reward_for(COMMUNITY.FUEL_STATION).fuel==8)
	assert(SITES.reward_for(13).is_empty())
	print("Community sites 0.70 checks passed; full layouts ",complete,"/8")
	quit()
