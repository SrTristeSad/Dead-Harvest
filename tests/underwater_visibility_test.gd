extends SceneTree
const VIEW = preload("res://game/underwater_visibility.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var surface:=Environment.new()
	surface.fog_density=0.001
	surface.fog_light_color=Color("c1d6df")
	surface.ambient_light_color=Color.WHITE
	surface.ambient_light_energy=0.65
	var top: Dictionary=VIEW.sample(0.0,0.0,1.0,{},surface)
	assert(is_equal_approx(float(top.density),surface.fog_density))
	assert(top.fog_color==surface.fog_light_color)
	assert(top.ambient_color==surface.ambient_light_color)
	assert(is_equal_approx(float(top.ambient_energy),surface.ambient_light_energy))
	assert(top.overlay.a==0.0)
	var shallow: Dictionary=VIEW.sample(0.35,0.0,1.0,{},surface)
	var deep: Dictionary=VIEW.sample(3.0,0.0,1.0,{},surface)
	var river: Dictionary=VIEW.sample(0.35,1.0,1.0,{},surface)
	var rain: Dictionary=VIEW.sample(0.35,1.0,1.0,{"rain":1.0,"cloud":0.9},surface)
	var night: Dictionary=VIEW.sample(0.35,0.0,0.0,{},surface)
	assert(shallow.density<0.085 and deep.density>shallow.density)
	assert(deep.ambient_energy<shallow.ambient_energy)
	assert(river.density>shallow.density and rain.density>river.density)
	assert(night.fog_color.get_luminance()<shallow.fog_color.get_luminance())
	assert(shallow.overlay.a<deep.overlay.a)
	var previous: float=0.0
	for i in range(81):
		var state: Dictionary=VIEW.sample(float(i)*0.05,0.0,1.0,{},surface)
		assert(float(state.density)>=previous-0.00001)
		assert(float(state.density)<=0.14 and state.overlay.a<=0.13)
		previous=float(state.density)
	# Real world camera: depth changes only its local environment.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.map_seed=86
	world.terrain.generate(86,false)
	world.make_daylight()
	world.make_player()
	world.player.set_process(false)
	world.player.set_physics_process(false)
	world.underwater_overlay=ColorRect.new()
	world.add_child(world.underwater_overlay)
	world.underwater_overlay.hide()
	world.daylight_elapsed=120.0
	world.apply_daylight()
	var center: Vector2=world.terrain.lake_center
	var dry_fog: float=world.daylight_environment.fog_density
	var dry_color: Color=world.daylight_environment.fog_light_color
	var saved_air: float=world.player.aquatic.air
	var flashlight_range: float=world.player.flashlight.spot_range
	world.player.global_position=Vector3(center.x,TERRAIN.WATER_Y-0.35-world.player.camera.position.y,center.y)
	world.update_underwater_view(true)
	var underwater: Environment=world.player.camera.environment
	assert(underwater==world.underwater_environment and underwater!=world.daylight_environment)
	assert(world.underwater_overlay.visible)
	var shallow_fog: float=underwater.fog_density
	var shallow_alpha: float=world.underwater_overlay.color.a
	world.player.global_position.y-=2.0
	world.update_underwater_view(true)
	assert(world.player.camera.environment==underwater)
	assert(underwater.fog_density>shallow_fog)
	assert(world.underwater_overlay.color.a>shallow_alpha)
	assert(is_equal_approx(world.daylight_environment.fog_density,dry_fog))
	assert(world.daylight_environment.fog_light_color==dry_color)
	assert(world.player.aquatic.air==saved_air and world.player.flashlight.spot_range==flashlight_range)
	world.update_underwater_view(false)
	assert(world.player.camera.environment==null and not world.underwater_overlay.visible)
	# An existing camera environment is restored rather than discarded.
	var custom:=Environment.new()
	world.player.camera.environment=custom
	world.update_underwater_view(true)
	world.update_underwater_view(true)
	world.update_underwater_view(false)
	assert(world.player.camera.environment==custom)
	world.update_underwater_view(false)
	assert(world.player.camera.environment==custom)
	world.free()
	print("Underwater visibility: continuous depth, local fog, weather, day/night and camera restoration passed")
	quit()
