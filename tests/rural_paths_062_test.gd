extends SceneTree
const PATHS = preload("res://game/rural_paths.gd")
const TERRAIN = preload("res://game/terrain.gd")
const SITES = preload("res://game/settlement.gd")

func _initialize() -> void:
	var terrain := TERRAIN.new()
	var found_route := false
	for seed_value in range(4):
		terrain.generate(seed_value,false)
		var sites := SITES.choose_sites(terrain,seed_value,4)
		assert(sites==SITES.choose_sites(terrain,seed_value,3))
		var paths := PATHS.new()
		paths.plan(terrain,sites)
		var copy := PATHS.new()
		copy.plan(terrain,sites)
		assert(paths.routes==copy.routes and paths.cells==copy.cells)
		for route in paths.routes:
			found_route=true
			assert(route.size()>=2)
			for i in range(route.size()):
				var p: Vector2=route[i]
				assert(PATHS.passable(terrain,p,sites))
				assert(paths.near(p))
				if i>0: assert(is_equal_approx(route[i-1].distance_to(p),PATHS.STEP))
		if not paths.routes.is_empty():
			var image := paths.make_mask()
			var first: Vector2=paths.routes[0][0]
			var pixel := Vector2i((first+Vector2.ONE*PATHS.MAP_EDGE)*2.0)
			assert(image.get_pixelv(pixel).r>0.9)
		paths.plan(terrain,[])
		assert(paths.routes.is_empty() and paths.cells.is_empty() and not paths.near(Vector2.ZERO))
	assert(found_route)
	print("Rural tracks 0.62 checks passed")
	quit()
