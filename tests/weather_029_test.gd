extends SceneTree
## godot --headless --path . --script tests/weather_029_test.gd
const WEATHER = preload("res://game/weather.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")
const DAY_CYCLE = preload("res://game/day_cycle.gd")
var failures := 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(WEATHER.sample(77,0.0).kind==WEATHER.CLEAR,"clear initial sky")
	var events: Dictionary={}
	for seed_value in range(20):
		for slot in range(1,12):
			var t := float(slot)*WEATHER.SLOT_SECONDS
			var before := WEATHER.sample(seed_value,t-0.001)
			var after := WEATHER.sample(seed_value,t)
			var full := WEATHER.sample(seed_value,t+WEATHER.TRANSITION_SECONDS)
			check(before.kind!=after.kind,"alternating weather")
			check(is_equal_approx(before.cloud,after.cloud) and is_equal_approx(before.rain,after.rain) and is_equal_approx(before.fog,after.fog),"continuous transitions")
			check(full==WEATHER.sample(seed_value,t+WEATHER.TRANSITION_SECONDS),"same seed and time")
			check(full.rain>=0.0 and full.rain<=1.0 and full.fog>=0.0,"bounded intensity")
			events[full.kind]=true
	check(events.size()==4,"all weather kinds available")
	check(GRAPHICS.normalized(-10)==0 and GRAPHICS.normalized(90)==2,"bounded preset")
	var group := Node3D.new()
	root.add_child(group)
	var rain := WEATHER.make_rain(group)
	check(not rain.emitting and rain.multimesh.visible_instance_count==0,"rain starts off, world-space drops")
	check(rain.multimesh.mesh is BoxMesh and rain.material_override is StandardMaterial3D,"rain visual")
	var batch := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=BoxMesh.new()
	multi.instance_count=100
	batch.multimesh=multi
	var cover_material := ShaderMaterial.new()
	cover_material.shader=preload("res://game/ground_cover.gdshader")
	batch.material_override=cover_material
	group.add_child(batch)
	GRAPHICS.apply_cover(group,0)
	check(multi.visible_instance_count==35 and batch.visibility_range_end==35.0,"low preset")
	check(cover_material.get_shader_parameter("wind_enabled")==false,"low disables cosmetic grass wind")
	GRAPHICS.apply_cover(group,2)
	check(multi.visible_instance_count==100 and batch.visibility_range_end==80.0,"high restores full density")
	check(multi.instance_count==100,"preset does not regenerate data")
	check(cover_material.get_shader_parameter("wind_enabled")==true,"high restores grass wind")
	group.free()
	# Integration: ensure the visual sky is driven by the same clock and weather.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world.map_seed=77
	world.graphics_quality=1
	world.make_daylight()
	check(world.daylight_sky is ShaderMaterial,"procedural sky shader bound")
	check(world.daylight_environment.sky.sky_material==world.daylight_sky,"sky material installed")
	for elapsed in [0.0,120.0,300.0,480.0,719.0]:
		world.daylight_elapsed=elapsed
		world.apply_daylight()
		var expected: Dictionary=WEATHER.sample(77,elapsed)
		var cycle: Dictionary=DAY_CYCLE.sample(elapsed)
		check(is_equal_approx(float(world.daylight_sky.get_shader_parameter("cloud_cover")),float(expected.cloud)),"clouds follow weather")
		check(is_equal_approx(world.daylight_environment.fog_density,maxf(0.0008,float(expected.fog))),"haze does not override dense weather")
		check(is_equal_approx(world.daylight_sun.light_energy,float(cycle.sun_energy)*(1.0-float(expected.cloud)*0.65)),"sun energy unchanged")
		var direction: Vector3=world.daylight_sky.get_shader_parameter("sun_direction")
		check(direction.is_equal_approx(world.daylight_sun.transform.basis.z.normalized()),"sun aligned with light")
	world.graphics_quality=0
	world.apply_daylight()
	check(not world.daylight_sun.shadow_enabled,"low preset keeps sun shadows disabled")
	var terrain_mat := ShaderMaterial.new()
	terrain_mat.shader=preload("res://game/terrain.gdshader")
	world.terrain_surface_material=terrain_mat
	world.make_shrub(Vector3(0,0,0),1.0)
	var shrub: MeshInstance3D=world.cosmetic_shrubs.back()
	world.apply_graphics()
	check(int(terrain_mat.get_shader_parameter("detail_level"))==0,"low terrain detail")
	check(int(world.daylight_sky.get_shader_parameter("detail_level"))==0,"low sky detail")
	check(shrub.visibility_range_end==GRAPHICS.SHRUB_RANGE[0],"low decorative shrub range")
	check(shrub.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"low disables shrub shadows")
	var shrub_transform: Transform3D=shrub.transform
	world.graphics_quality=2
	world.apply_graphics()
	check(int(terrain_mat.get_shader_parameter("detail_level"))==2,"high restores terrain detail")
	check(int(world.daylight_sky.get_shader_parameter("detail_level"))==2,"high restores sky detail")
	check(shrub.visibility_range_end==0.0,"high restores unrestricted shrub range")
	check(shrub.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"high restores shrub shadows")
	check(shrub.transform==shrub_transform,"quality does not alter shrub position or dimensions")
	check(is_equal_approx(world.daylight_sun.directional_shadow_max_distance,110.0),"high shadow distance")
	world.free()
	print("Weather and atmosphere failures: ",failures)
	quit(1 if failures else 0)
