extends SceneTree
const WIND = preload("res://game/vegetation_wind.gd")
const WEATHER = preload("res://game/weather.gd")
const COVER = preload("res://game/ground_cover.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for seed_value in [0,86,971,-123]:
		for t in [0.0,89.99,90.0,102.0,200.0,900.0]:
			var weather: Dictionary=WEATHER.sample(seed_value,t)
			var state: Dictionary=WIND.sample(seed_value,t,weather)
			assert(state==WIND.sample(seed_value,t,weather))
			var direction: Vector2=state.direction
			assert(direction.is_normalized())
			assert(state.strength>=0.12 and state.strength<=1.0)
		var clear: Dictionary=WIND.sample(seed_value,100.0,{"cloud":0.0,"rain":0.0})
		var rainy: Dictionary=WIND.sample(seed_value,100.0,{"cloud":0.9,"rain":1.0})
		assert(rainy.strength>clear.strength)
		assert(clear.direction==rainy.direction)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.set_process(false)
	world.map_seed=86
	world.layout.generate(86)
	world.terrain.generate(86,false)
	world.make_daylight()
	world.make_tree(Vector3(15,0,15),4.5,false)
	world.make_tree(Vector3(19,0,15),4.5,true)
	world.make_shrub(Vector3(13,0,15),0.7)
	var key: String=world.resource_key("wood",Vector3(15,0,15))
	var entry: Dictionary=world.resource_nodes[key]
	var visual: MeshInstance3D=entry.node.get_node("TreeVisual")
	var shrub: MeshInstance3D=world.cosmetic_shrubs.back()
	var material: ShaderMaterial=world.vegetation.wind_material()
	assert(visual.material_override==material and shrub.material_override==material)
	assert(entry.body.collision_layer!=0 and entry.capacity==36)
	var before: Transform3D=entry.body.transform
	var mesh_before: Mesh=visual.mesh
	world.ground_cover=Node3D.new()
	world.add_child(world.ground_cover)
	var allow: Callable=func(_p: Vector3,_r: float) -> bool: return true
	COVER.populate(world.ground_cover,[world.layout.lots[0]],86,world.terrain,allow)
	var cover_material: ShaderMaterial=world.ground_cover.get_meta("wind_material")
	for quality in [0,1,2]:
		world.graphics_quality=quality
		world.daylight_elapsed=101.0
		world.apply_graphics()
		var state: Dictionary=WIND.sample(86,101.0,world.weather_state)
		for mat in [material,cover_material]:
			assert(mat.get_shader_parameter("wind_enabled")== (quality>0))
			assert(mat.get_shader_parameter("wind_direction").is_equal_approx(state.direction))
			assert(is_equal_approx(float(mat.get_shader_parameter("wind_strength")),float(state.strength)*(0.8 if quality==1 else 1.0)))
		assert(entry.body.transform==before and visual.mesh==mesh_before)
	world.free()
	print("Vegetation wind: deterministic weather, shared materials, quality and unchanged collision passed")
	quit()
