extends SceneTree
const BAIT = preload("res://game/fishing_bait.gd")
const CARRY = preload("res://game/carry_slots.gd")
const FISH = preload("res://game/fish_population.gd")
const SURVIVAL = preload("res://game/survival.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(is_equal_approx(BAIT.wait_seconds("",8.0),8.0))
	assert(is_equal_approx(BAIT.wait_seconds("seed_greens",8.0),6.4))
	assert(is_equal_approx(BAIT.wait_seconds("raw_meat",8.0),5.44))
	assert(BAIT.preference_score("seed_greens","Koi",3.0)<BAIT.preference_score("seed_greens","Betta",3.0))
	assert(BAIT.preference_score("raw_meat","FlowerHorn",3.0)<BAIT.preference_score("raw_meat","Goldfish",3.0))
	assert(BAIT.preference_score("","Tetra",3.0)==3.0)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.rules.survival_mode=true
	var p: Dictionary=world.rules.join("local")
	p.seed_greens=2
	p.raw_meat=2
	p.backpack=true
	p.backpack_tier=1
	CARRY.sync(p)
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
	var id: int=int(population.slots.keys()[0])
	var at: Vector3=population.position_for(id)
	var cast:=Vector3(at.x,TERRAIN.WATER_Y+0.05,at.z)
	assert(population.bait_target(cast,"")==population.nearest_fish(cast))
	assert(population.bait_target(Vector3.INF,"raw_meat")==-1)
	var old_record: Dictionary=population.record()
	assert(homestead.selected_bait=="")
	assert(homestead.begin_cast(0,cast,8.0))
	assert(homestead.fishing==8.0 and homestead.active_bait=="")
	assert(p.seed_greens==2 and p.raw_meat==2)
	homestead.cancel_fishing()
	homestead.cycle_bait()
	assert(homestead.selected_bait=="seed_greens" and homestead.bait_label().contains("(2)"))
	assert(not homestead.begin_cast(0,Vector3.INF,8.0))
	assert(p.seed_greens==2)
	for key in population.slots: population.slots[key].cooldown=FISH.RESPAWN_SECONDS
	assert(not homestead.begin_cast(0,cast,8.0))
	assert(p.seed_greens==2)
	for key in population.slots: population.slots[key].cooldown=0.0
	assert(population.record()==old_record)
	assert(homestead.begin_cast(0,cast,8.0))
	assert(is_equal_approx(homestead.fishing,6.4) and homestead.active_bait=="seed_greens")
	assert(p.seed_greens==1 and p.raw_meat==2)
	assert(not homestead.begin_cast(0,cast,8.0))
	homestead.cycle_bait()
	assert(homestead.selected_bait=="seed_greens" and p.seed_greens==1)
	homestead.cancel_fishing()
	assert(homestead.active_bait=="" and homestead.selected_bait=="seed_greens")
	assert(p.seed_greens==1 and population.record()==old_record)
	assert(homestead.begin_cast(0,cast,8.0))
	assert(p.seed_greens==0)
	homestead.cancel_fishing()
	assert(not homestead.begin_cast(0,cast,8.0))
	assert(p.seed_greens==0 and not homestead.fishing_active())
	homestead.cycle_bait()
	assert(homestead.selected_bait=="raw_meat")
	assert(homestead.begin_cast(0,cast,8.0))
	assert(is_equal_approx(homestead.fishing,5.44) and p.raw_meat==1)
	var expected: int=population.bait_target(cast,"raw_meat")
	assert(expected>=0 and population.catchable(expected,cast))
	# Simulate the existing wait expiring and then a successful click.
	homestead.fishing=0.0
	homestead.cast_left=0.0
	assert(homestead.begin_bite() and homestead.hook_fish==expected)
	assert(population.alive(expected) and p.raw_meat==1)
	homestead.start_fishing()
	assert(not population.alive(expected) and homestead.fish==1 and int(p.xp)==5 and p.raw_meat==1)
	homestead.start_fishing()
	assert(homestead.fish==1 and p.raw_meat==1)
	homestead.cancel_fishing()
	var meat_total: int=0
	for stack in p.carry_stacks.values():
		if stack.kind=="raw_meat": meat_total+=int(stack.count)
	assert(meat_total==1)
	var saved: Dictionary=homestead.record()
	homestead.restore(saved)
	assert(homestead.selected_bait=="" and homestead.active_bait=="")
	assert(p.seed_greens==0 and p.raw_meat==1)
	world.survival.free()
	world.survival=null
	world.free()
	print("Fishing bait: explicit selection, validated debit, wait balance, target limits, stack conservation and capture passed")
	quit()
