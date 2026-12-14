extends SceneTree
const FISH = preload("res://game/fish_population.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func first_school(fish) -> int:
	for driver in fish.schools:
		if fish.schools[driver].size()>1: return int(driver)
	return -1

func check_group(fish,driver: int,terrain) -> void:
	var members: Array=fish.schools[driver]
	assert(members.size()==2)
	var a: Vector3=fish.position_for(int(members[0]))
	var b: Vector3=fish.position_for(int(members[1]))
	var separation: float=Vector2(a.x-b.x,a.z-b.z).length()
	assert(separation>0.23 and separation<1.90)
	for at in [a,b]:
		assert(at.y<terrain.WATER_Y and at.y>terrain.height_at(at.x,at.z))
		assert(fish.wet_footprint(Vector2(at.x,at.z)))

func run() -> void:
	var terrain=TERRAIN.new()
	for seed_value in [86,971,12345,26026]:
		terrain.generate(seed_value,false)
		var fish=FISH.new()
		fish.initialize(terrain,seed_value)
		var driver: int=first_school(fish)
		assert(driver>=0)
		var member: int=int(fish.schools[driver][1])
		assert(fish.slots[driver].species=="Tetra" and fish.slots[member].species=="Tetra")
		assert(fish.slots.size()<=FISH.MAX_SLOTS)
		var total: int=0
		for key in fish.schools: total+=fish.schools[key].size()
		assert(total==fish.slots.size())
		for frame in range(100):
			fish.step(0.1)
			check_group(fish,driver,terrain)
		var accelerated: bool=false
		var previous: Vector3=fish.position_for(driver)
		for frame in range(12):
			var threat: Vector3=fish.position_for(driver)
			fish.step(0.1,threat,1.0)
			assert(fish.startled.has(driver))
			assert(fish.position_for(driver).distance_to(previous)<0.55)
			previous=fish.position_for(driver)
			if absf(float(fish.phase_rates[driver]))>FISH.base_rate(driver)*1.3: accelerated=true
			check_group(fish,driver,terrain)
		assert(accelerated)
		fish.step(FISH.ALERT_HOLD+1.0)
		assert(not fish.startled.has(driver))
		assert(is_equal_approx(float(fish.phase_rates[driver]),FISH.base_rate(driver)))
		var at: Vector3=fish.position_for(driver)
		assert(fish.catch_fish(driver,at))
		assert(not fish.alive(driver) and fish.alive(member))
		var member_before: Vector3=fish.position_for(member)
		fish.step(0.5)
		assert(not fish.position_for(member).is_equal_approx(member_before))
		assert(not fish.catch_fish(driver,at))
		var saved: Dictionary=fish.record()
		var copy=FISH.new()
		copy.initialize(terrain,seed_value,saved)
		assert(copy.record()==saved)
		assert(copy.position_for(member).is_equal_approx(fish.position_for(member)))
		assert(not copy.alive(driver) and copy.alive(member))
		copy.step(FISH.RESPAWN_SECONDS)
		assert(copy.alive(driver))
		check_group(copy,driver,terrain)
		fish.free()
		copy.free()
	# Exercise the actual local player gate: dry banks are not a threat.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.map_seed=86
	world.terrain.generate(86,false)
	world.rules.survival_mode=true
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	var fish=FISH.new()
	fish.world=world
	world.add_child(fish)
	fish.set_physics_process(false)
	fish.initialize(world.terrain,86)
	var driver: int=first_school(fish)
	var at: Vector3=fish.position_for(driver)
	world.player.global_position=Vector3.ZERO+Vector3.UP*0.9
	fish._physics_process(0.1)
	assert(fish.startled.is_empty())
	world.player.global_position=at+Vector3.UP*0.45
	world.player.velocity=Vector3(2.0,0.0,0.0)
	fish._physics_process(0.1)
	assert(fish.startled.has(driver))
	world.player.global_position=Vector3.ZERO+Vector3.UP*0.9
	fish._physics_process(FISH.ALERT_HOLD+1.0)
	assert(fish.startled.is_empty())
	world.free()
	print("Fish schools: shared safe patrols, swimmer alarm, bounded motion, capture, saved phases and respawn passed")
	quit()
