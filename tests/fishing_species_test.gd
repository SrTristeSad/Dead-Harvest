extends SceneTree
const SPECIES = preload("res://game/fishing_species.gd")
const FISH = preload("res://game/fish_population.gd")
const MOTION = preload("res://game/fishing_motion.gd")
const LINE = preload("res://game/fishing_line.gd")
const SURVIVAL = preload("res://game/survival.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(SPECIES.PROFILES.size()==6)
	assert(SPECIES.profile("unknown")==SPECIES.DEFAULT)
	var windows: Dictionary={}
	for species in SPECIES.PROFILES:
		var profile: Dictionary=SPECIES.profile(species)
		assert(profile.window>=2.0 and profile.window<=4.0)
		assert(profile.strength>=0.7 and profile.strength<=1.4)
		assert(profile.tempo>=0.7 and profile.tempo<=1.4)
		windows[profile.window]=true
		profile.window=0.0
		assert(SPECIES.profile(species).window>0.0)
	assert(windows.size()==6)
	var weak: Dictionary=SPECIES.profile("Tetra")
	var strong: Dictionary=SPECIES.profile("FlowerHorn")
	var small_tug: Dictionary=MOTION.sample(0,0,2,0,0,weak.strength,weak.tempo)
	var large_tug: Dictionary=MOTION.sample(0,0,2,0,0,strong.strength,strong.tempo)
	assert(large_tug.rotation.x<small_tug.rotation.x)
	var tip:=Vector3(0,2,0)
	var cast:=Vector3(0,TERRAIN.WATER_Y+0.05,-6)
	var small_float: Dictionary=LINE.sample(tip,cast,0,0,2,0,0,Vector3.INF,weak.strength,weak.tempo)
	var large_float: Dictionary=LINE.sample(tip,cast,0,0,2,0,0,Vector3.INF,strong.strength,strong.tempo)
	assert(large_float.bobber.y<small_float.bobber.y)
	# Exercise the real bite/capture flow without external mesh dependencies.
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
	var population=FISH.new()
	world.add_child(population)
	population.set_physics_process(false)
	population.initialize(world.terrain,86)
	world.fish_population=population
	var checked: Dictionary={}
	for id in population.slots:
		var species: String=population.species_at(int(id))
		if checked.has(species): continue
		var at: Vector3=population.position_for(int(id))
		homestead.fishing_rod=0
		homestead.fishing_at=world.player.global_position
		homestead.cast_at=Vector3(at.x,TERRAIN.WATER_Y+0.05,at.z)
		assert(homestead.begin_bite())
		assert(homestead.hook_fish==int(id) and homestead.bite_species==species)
		var window: float=SPECIES.profile(species).window
		assert(is_equal_approx(homestead.bite,window))
		assert(world.survival.hint().contains(str(SPECIES.profile(species).label)))
		var previous_stock: Dictionary=population.record()
		homestead.advance_bite(window-0.05)
		assert(homestead.bite>0.0 and homestead.bite_hint().contains("0,1 s"))
		homestead.advance_bite(0.06)
		assert(homestead.bite==0.0 and homestead.hook_fish==-1 and homestead.bite_species=="")
		assert(population.record()==previous_stock and homestead.fish==0)
		checked[species]=true
	assert(checked.size()==SPECIES.PROFILES.size())
	var id: int=int(population.slots.keys()[0])
	var at: Vector3=population.position_for(id)
	homestead.fishing_rod=0
	homestead.fishing_at=world.player.global_position
	homestead.cast_at=Vector3(at.x,TERRAIN.WATER_Y+0.05,at.z)
	assert(homestead.begin_bite())
	var species: String=homestead.bite_species
	homestead.advance_bite(homestead.bite*0.75)
	homestead.start_fishing()
	assert(not population.alive(id) and homestead.fish==1 and int(player_state.xp)==5)
	assert(homestead.bite_species==species and homestead.reel_fish==id)
	homestead.start_fishing()
	assert(homestead.fish==1 and int(player_state.xp)==5)
	homestead.cancel_fishing()
	assert(homestead.bite_species=="" and homestead.fishing_profile()==SPECIES.DEFAULT)
	world.fish_population=null
	homestead.fishing_rod=0
	assert(homestead.begin_bite())
	assert(homestead.bite==3.0 and homestead.bite_species=="")
	homestead.cancel_fishing()
	world.survival.free()
	world.survival=null
	world.free()
	print("Fishing species: six reaction windows, species hints, struggle profiles, expiration, stock and exact-once rewards passed")
	quit()
