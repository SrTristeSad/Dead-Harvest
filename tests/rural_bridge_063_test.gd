extends SceneTree
const BRIDGE = preload("res://game/rural_bridge.gd")
const PATHS = preload("res://game/rural_paths.gd")
const TERRAIN = preload("res://game/terrain.gd")
const SITES = preload("res://game/settlement.gd")
const GROUND = preload("res://game/vehicle_ground.gd")

func _initialize() -> void:
	var terrain := TERRAIN.new()
	terrain.generate(63,false)
	var sites := SITES.choose_sites(terrain,63,5)
	assert(sites==SITES.choose_sites(terrain,63,4))
	assert(BRIDGE.choose(terrain,sites)==BRIDGE.choose(terrain,sites))
	# A controlled flat river valley guarantees an eligible crossing.
	terrain.river_side=1.0
	terrain.river_phase=0.0
	terrain.lake_center=Vector2(-60,0)
	for z in range(TERRAIN.SIDE):
		for x in range(TERRAIN.SIDE):
			var p := Vector2(x*TERRAIN.STEP-TERRAIN.EDGE,z*TERRAIN.STEP-TERRAIN.EDGE)
			terrain.heights[z*TERRAIN.SIDE+x]=terrain.water_profile(p,0.0)
	sites.clear()
	sites.append({"at":Vector3(24,0,0),"area":Rect2(19,-5,10,10)})
	sites.append({"at":Vector3(94,0,0),"area":Rect2(89,-5,10,10)})
	var bridge := BRIDGE.choose(terrain,sites)
	assert(not bridge.is_empty())
	assert(bridge==BRIDGE.choose(terrain,sites))
	terrain.bridge=bridge
	var center := BRIDGE.bounds(bridge).get_center()
	assert(terrain.water_depth(center.x,center.y)>0.0)
	assert(is_equal_approx(terrain.surface_height_at(center.x,center.y),BRIDGE.DECK_Y))
	assert(terrain.height_at(center.x,center.y)<0.0)
	assert(is_equal_approx(terrain.movement_factor(Vector3(center.x,BRIDGE.DECK_Y+0.9,center.y),0.9),1.0))
	var pose := GROUND.contact(terrain,Vector3(center.x,BRIDGE.DECK_Y,center.y),PI/2.0,0.7,1.5)
	assert(pose.near and absf(pose.grade)<0.01)
	var mesh := BRIDGE.deck_mesh(bridge)
	assert(mesh.get_surface_count()==1 and mesh.get_aabb().size.x>=12.0)
	assert(mesh.create_trimesh_shape().get_faces().size()==18)
	assert(BRIDGE.rail_bounds(bridge).size()==2)
	var paths := PATHS.new()
	paths.plan(terrain,sites,bridge)
	assert(not paths.routes.is_empty())
	assert(paths.routes[0][0]==Vector2(bridge.left,bridge.z))
	assert(paths.routes[0][-1]==Vector2(bridge.right,bridge.z))
	assert(paths.near(center))
	paths.plan(terrain,sites)
	for route in paths.routes:
		for p in route: assert(PATHS.passable(terrain,p,sites))
	terrain.generate(63,false)
	assert(terrain.bridge.is_empty())
	print("Rural bridge 0.63 checks passed")
	quit()
