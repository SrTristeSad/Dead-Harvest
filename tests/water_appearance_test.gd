extends SceneTree
const TERRAIN = preload("res://game/terrain.gd")
const APPEARANCE = preload("res://game/water_appearance.gd")
const WEATHER = preload("res://game/weather.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var terrain=TERRAIN.new()
	for seed_value in [86,971,12345]:
		terrain.generate(seed_value,false)
		var heights: PackedFloat32Array=terrain.heights.duplicate()
		var mesh: ArrayMesh=terrain.make_water_mesh()
		var arrays: Array=mesh.surface_get_arrays(0)
		var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		assert(vertices.size()==TERRAIN.SIDE*TERRAIN.SIDE)
		assert(uv.size()==vertices.size())
		var river_count: int=0
		var lake_count: int=0
		for i in range(uv.size()):
			assert(is_equal_approx(uv[i].x,TERRAIN.WATER_Y-heights[i]))
			assert(uv[i].y>=0.0 and uv[i].y<=1.0)
			if uv[i].x>0.4:
				if uv[i].y>0.95: river_count+=1
				elif uv[i].y<0.05: lake_count+=1
		assert(river_count>0 and lake_count>0)
		assert(terrain.river_influence(terrain.lake_center)==0.0)
		for z in [-100.0,0.0,100.0]:
			assert(terrain.river_influence(Vector2(terrain.river_x(z),z))==1.0)
		assert(terrain.heights==heights)
		var clear: Dictionary=APPEARANCE.sample(seed_value,120.0,{"cloud":0.0,"rain":0.0},1.0,Color.WHITE,2)
		var rain: Dictionary=APPEARANCE.sample(seed_value,120.0,{"cloud":0.9,"rain":1.0},0.5,Color.GRAY,2)
		assert(clear.rain_strength==0.0 and rain.rain_strength==1.0)
		assert(rain.wind_strength>clear.wind_strength)
		assert(clear.daylight>rain.daylight)
		assert(clear.wind_direction==rain.wind_direction)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.map_seed=86
	world.terrain.generate(86,false)
	world.make_daylight()
	world.make_water_surface()
	var surface: MeshInstance3D=world.get_node("WaterSurface")
	var material: ShaderMaterial=surface.material_override
	assert(material==world.water_surface_material)
	assert(is_equal_approx(surface.position.y,TERRAIN.WATER_Y))
	assert(surface.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(is_equal_approx(float(material.get_shader_parameter("river_side")),world.terrain.river_side))
	assert(is_equal_approx(float(material.get_shader_parameter("river_phase")),world.terrain.river_phase))
	for quality in [0,1,2]:
		world.graphics_quality=quality
		world.daylight_elapsed=101.0
		world.apply_graphics()
		assert(int(material.get_shader_parameter("detail_level"))==quality)
		assert(is_equal_approx(float(material.get_shader_parameter("rain_strength")),float(world.weather_state.rain)))
		assert(material.get_shader_parameter("wind_direction").is_normalized())
		assert(surface.mesh is ArrayMesh)
	world.free()
	print("Water appearance: depth and river attributes, non-solid surface, weather and quality settings passed")
	quit()
