extends SceneTree
const LINE = preload("res://game/fishing_line.gd")
const FISH = preload("res://game/fish_population.gd")
const MOTION = preload("res://game/fishing_motion.gd")
const SURVIVAL = preload("res://game/survival.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var tip:=Vector3(0,1.7,0)
	var cast:=Vector3(3,TERRAIN.WATER_Y+0.05,5)
	var fish_at:=Vector3(3,TERRAIN.WATER_Y-0.55,5.4)
	var bite: Dictionary=LINE.sample(tip,cast,0,0,2,0,0.2,fish_at)
	assert(bite.fish==fish_at)
	var reel_start: Dictionary=LINE.sample(tip,cast,0,0,0,MOTION.REEL_TIME,0.2,fish_at)
	assert(reel_start.fish.is_equal_approx(fish_at))
	var reel: Dictionary=LINE.sample(tip,cast,0,0,0,MOTION.REEL_TIME*0.25,0.2,fish_at)
	assert(reel.fish.distance_to(tip)<fish_at.distance_to(tip)*0.35)
	assert(not LINE.sample(tip,cast,0,5,0,0,0.2,fish_at).fish.is_finite())
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.rules.survival_mode=true
	var player_state: Dictionary=world.rules.join("local")
	world.terrain.generate(86,false)
	world.make_player()
	world.player.set_physics_process(false)
	world.notice=Label.new()
	world.add_child(world.notice)
	world.survival=SURVIVAL.new()
	world.survival.world=world
	var homestead=world.survival.homestead
	homestead.survival=world.survival
	homestead.rod=true
	world.player.tool_mode=true
	world.player.empty_hand=false
	world.player.current_model="rod_0"
	world.player.viewmodel.show()
	world.make_fishing_rod(world.player.viewmodel)
	var population=FISH.new()
	world.add_child(population)
	population.set_physics_process(false)
	population.initialize(world.terrain,86)
	world.fish_population=population
	var id: int=int(population.slots.keys()[0])
	var original: Vector3=population.position_for(id)
	# Use the existing visual-node interface without requiring external models.
	# This test-only node is not a substitute asset in the game.
	var body:=Node3D.new()
	population.add_child(body)
	population.visuals[id]=body
	body.global_position=original
	homestead.cast_at=Vector3(original.x,TERRAIN.WATER_Y+0.05,original.z)
	homestead.fishing_at=world.player.global_position
	homestead.fishing_rod=0
	homestead.hook_fish=id
	homestead.bite=2.0
	world.player.motion_phase=0.2
	world.update_fishing_line()
	var fx=world.fishing_line
	assert(is_instance_valid(fx) and fx.visible)
	assert(fx.segment_transforms.size()==LINE.MAX_SEGMENTS)
	assert(population.displayed_fish==id and body.visible)
	assert(body.global_position.is_equal_approx(original) and absf(body.rotation.z)>0.01)
	assert(population.alive(id) and homestead.fish==0)
	var last: Transform3D=fx.segment_transforms.back()
	assert((fx.global_position+last.origin+last.basis.y*0.5).distance_to(body.global_position)<0.0001)
	homestead.start_fishing()
	assert(homestead.fish==1 and int(player_state.xp)==5)
	assert(not population.alive(id) and homestead.reel_fish==id)
	assert(homestead.reel_fish_at.is_equal_approx(original))
	var count: int=population.get_child_count()
	homestead.reel_left=MOTION.REEL_TIME*0.5
	world.update_fishing_line()
	assert(body.visible and population.displayed_fish==id)
	assert(body.global_position.is_equal_approx(fx.fish_position))
	assert(body.global_position.distance_to(original)>0.1)
	assert(population.get_child_count()==count)
	homestead.start_fishing()
	assert(homestead.fish==1 and not population.alive(id))
	homestead.cancel_fishing()
	world.update_fishing_line()
	assert(not body.visible and population.displayed_fish==-1 and not fx.visible)
	assert(homestead.reel_fish==-1 and homestead.reel_fish_at==Vector3.INF)
	population.step(FISH.RESPAWN_SECONDS)
	assert(population.alive(id))
	# Replenishment normally re-shows models through the active world.
	body.show()
	homestead.cast_at=Vector3(original.x,TERRAIN.WATER_Y+0.05,original.z)
	homestead.fishing_rod=0
	homestead.hook_fish=id
	homestead.bite=2.0
	world.update_fishing_line()
	homestead.cancel_fishing()
	world.update_fishing_line()
	assert(body.visible and population.alive(id) and population.displayed_fish==-1)
	assert(body.rotation.x==0.0 and body.rotation.z==0.0)
	world.survival.free()
	world.survival=null
	world.free()
	print("Fishing hook: linked original visual, exact-once stock and XP, reel animation and release passed")
	quit()
