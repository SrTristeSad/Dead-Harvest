extends SceneTree
const LIGHTING = preload("res://game/underwater_lighting.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sun:=Vector3(0.4,0.8,0.3).normalized()
	var clear: Dictionary=LIGHTING.sample(1.0,sun,{},2)
	var rain: Dictionary=LIGHTING.sample(1.0,sun,{"cloud":0.9,"rain":1.0},2)
	var night: Dictionary=LIGHTING.sample(0.0,-sun,{},2)
	var horizon: Dictionary=LIGHTING.sample(1.0,Vector3.RIGHT,{},2)
	var low: Dictionary=LIGHTING.sample(1.0,sun,{},0)
	var medium: Dictionary=LIGHTING.sample(1.0,sun,{},1)
	assert(clear.caustic_strength>medium.caustic_strength)
	assert(medium.caustic_strength>rain.caustic_strength)
	assert(night.caustic_strength==0.0 and low.caustic_strength==0.0 and horizon.caustic_strength==0.0)
	for data in [clear,rain,night,horizon,low,medium]:
		assert(data.caustic_strength>=0.0 and data.caustic_strength<=0.5)
		assert(data.caustic_projection.length()<=2.201)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.map_seed=86
	world.terrain.generate(86,false)
	world.make_daylight()
	world.terrain_surface_material=ShaderMaterial.new()
	world.terrain_surface_material.shader=preload("res://game/terrain.gdshader")
	world.make_water_surface()
	var heights: PackedFloat32Array=world.terrain.heights.duplicate()
	var surface_mesh: Mesh=world.get_node("WaterSurface").mesh
	var plants: ShaderMaterial=world.aquatic_cover.get_meta("plant_material")
	var stones: ShaderMaterial=world.aquatic_cover.get_meta("stone_material")
	assert(plants!=stones)
	for q in [0,1,2]:
		world.graphics_quality=q
		world.daylight_elapsed=120.0
		world.apply_graphics()
		var expected: Dictionary=LIGHTING.sample(world.ambient_sun_energy,world.daylight_sun.transform.basis.z.normalized(),world.weather_state,q)
		for material in [world.terrain_surface_material,plants,stones]:
			assert(is_equal_approx(float(material.get_shader_parameter("caustic_strength")),float(expected.caustic_strength)))
			assert(material.get_shader_parameter("caustic_projection").is_equal_approx(expected.caustic_projection))
			assert(int(material.get_shader_parameter("caustic_detail"))==q)
			assert(is_equal_approx(float(material.get_shader_parameter("water_level")),TERRAIN.WATER_Y))
		assert(plants.get_shader_parameter("motion_enabled")== (q>0))
		assert(stones.get_shader_parameter("motion_enabled")==false)
		assert(world.terrain.heights==heights and world.get_node("WaterSurface").mesh==surface_mesh)
	world.daylight_elapsed=480.0
	world.apply_daylight()
	for material in [world.terrain_surface_material,plants,stones]:
		assert(float(material.get_shader_parameter("caustic_strength"))==0.0)
	world.free()
	print("Underwater lighting: shared shader parameters, day/night, weather, quality and unchanged geometry passed")
	quit()
