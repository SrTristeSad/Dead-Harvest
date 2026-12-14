extends SceneTree
const FINISH = preload("res://game/site_finish.gd")
const HOUSES = preload("res://game/rural_houses.gd")
const INTERIORS = preload("res://game/site_interiors.gd")
const SITES = preload("res://game/settlement.gd")
const TERRAIN = preload("res://game/terrain.gd")
const NAV = preload("res://game/navigation.gd")
const LOOT = preload("res://game/loot.gd")

class FlatTerrain:
	extends RefCounted
	func dry_area(_point: Vector2, _radius: float) -> bool: return true
	func flat_area(_area: Rect2) -> bool: return true

func _initialize() -> void:
	assert(SITES.RESIDENTIAL_LAYOUT==7)
	for version in range(3,7): assert(SITES.site_limit(version)==9)
	assert(SITES.site_limit(7)==11)
	var flat := FlatTerrain.new()
	var original := SITES.choose_sites(flat,66,6)
	var expanded := SITES.choose_sites(flat,66,7)
	assert(original.size()==9 and expanded.size()==11)
	assert(expanded==SITES.choose_sites(flat,66,7))
	for i in range(original.size()): assert(original[i]==expanded[i])
	for seed_value in range(6):
		var terrain := TERRAIN.new()
		terrain.generate(seed_value,false)
		var old := SITES.choose_sites(terrain,seed_value,6)
		var current := SITES.choose_sites(terrain,seed_value,7)
		assert(current.size()>=old.size() and current.size()<=11)
		for i in range(old.size()): assert(old[i]==current[i])
		for i in range(9,current.size()):
			assert(int(current[i].id)==i and terrain.flat_area(current[i].area))
			assert(terrain.dry_area(Vector2(current[i].at.x,current[i].at.z),7))
			for j in range(i): assert(current[i].at.distance_to(current[j].at)>=22.0)
	var room := Rect2(-3.95,-3.65,7.9,7.3)
	var aisle := Rect2(-1.0,-3.65,2.0,7.3)
	for id in HOUSES.IDS:
		assert(SITES.reward_for(id)==LOOT.contents(SITES.reward_for(id)))
		assert(SITES.xp_for(id)>0)
		assert(SITES.loot_offset(id)==HOUSES.LOOT_AT)
		var obstacles: Array[Rect2]=[]
		for section in HOUSES.wall_parts():
			if section.nav: obstacles.append(INTERIORS.footprint(section))
		var prior: Array[Rect2]=[]
		for item in HOUSES.furniture(id):
			var rect := INTERIORS.footprint(item)
			assert(room.encloses(rect) and not aisle.intersects(rect))
			for other in obstacles: assert(not rect.intersects(other))
			for other in prior: assert(not rect.intersects(other))
			prior.append(rect)
			assert(ResourceLoader.exists(INTERIORS.ASSET_ROOT+str(item.asset)))
			if not str(item.prop).is_empty(): assert(ResourceLoader.exists(INTERIORS.PROP_ROOT+str(item.prop)))
		obstacles.append_array(prior)
		var navigation := NAV.new()
		navigation.configure(obstacles)
		for z in range(-4,8):
			assert(not navigation.grid.is_point_solid(Vector2i(0,z)))
		assert(navigation.route(Vector3(0,0,5.25),HOUSES.LOOT_AT).size()>1)
	assert(SITES.loot_offset(0)==Vector3(0,0,0.5))
	assert(SITES.reward_for(13).is_empty())
	# Verify the new visual-only gables and shared material catalogue.
	var tint := Color("a49b86")
	var plaster := FINISH.material_for(tint,FINISH.PLASTER)
	assert(plaster==FINISH.material_for(tint,FINISH.PLASTER))
	assert(plaster!=FINISH.material_for(tint,FINISH.ROOF))
	assert(int(plaster.get_shader_parameter("finish"))==FINISH.PLASTER)
	var visual_parent := Node3D.new()
	FINISH.gable(visual_parent,3.8,tint)
	assert(visual_parent.get_child_count()==1)
	var gable: MeshInstance3D=visual_parent.get_child(0)
	assert(gable.mesh.get_surface_count()==1)
	var bounds: AABB=gable.mesh.get_aabb()
	assert(is_equal_approx(bounds.size.x,8.3))
	assert(is_equal_approx(bounds.size.y,1.35))
	assert(gable.material_override==plaster)
	assert(visual_parent.find_children("*","CollisionShape3D",true,false).is_empty())
	visual_parent.free()
	print("Residential houses and visual finishes checks passed")
	quit()
