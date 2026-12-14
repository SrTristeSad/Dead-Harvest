extends SceneTree
const ANIMAL = preload("res://game/wildlife_actor.gd")
const POPULATION = preload("res://game/wildlife_population.gd")
const ECOLOGY = preload("res://game/wildlife_ecology.gd")
var failures: int=0

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func animal_at(population: Node3D,kind: String,at: Vector3,young: bool=false) -> Node3D:
	# Physics fixture only. The production spawner requires the real imported models.
	var animal=ANIMAL.new()
	animal.species=kind
	animal.juvenile=young
	animal.hp=80
	animal.collision_layer=2
	animal.collision_mask=15
	var shape:=BoxShape3D.new()
	shape.size=Vector3(0.7,0.9,1.0)
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	animal.add_child(collider)
	population.add_child(animal)
	animal.global_position=at
	animal.set_physics_process(false)
	population.get("animals").append(animal)
	return animal

func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.rules.survival_mode=true
	world.rules.join("local")
	world.safe=0.0
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(0,0.9,80)
	world.collider(world,Vector3(0,-0.5,0),Vector3(200,1,200))
	world.terrain.generate(86,false)
	world.navigation.configure([])
	world.boss_navigation.configure([])
	var population=POPULATION.new()
	population.world=world
	world.wildlife=population
	world.add_child(population)
	population.set_physics_process(false)
	var cow: Node3D=animal_at(population,"cow",Vector3(0,0.9,8))
	world.spawn_mob(Vector3.ZERO,false,"common")
	var mob=world.mobs.back()
	mob.set_physics_process(false)
	mob.rotation.y=0.0
	await physics_frame
	await physics_frame
	mob.update_activity()
	check(not mob.distant_idle,"healthy nearby animal wakes zombie far from player")
	mob.find_prey()
	check(mob.prey==cow and mob.seen_now,"visible healthy animal acquired")
	population.choose_target(cow,world.player)
	check(cow.get("target")==mob,"healthy animal notices zombie")
	var wall: StaticBody3D=world.collider(world,Vector3(0,1.5,4),Vector3(8,3,0.3))
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(not mob.seen_now,"wall hides wildlife")
	check(not mob.strike_prey(cow,12.0) and int(cow.get("hp"))==80,"wall prevents wildlife damage")
	wall.queue_free()
	cow.global_position=Vector3(0,0.9,1.4)
	await physics_frame
	await physics_frame
	check(mob.strike_prey(cow,1.9),"successful human zombie contact")
	check(int(cow.get("hp"))==71 and float(cow.get("incubation_left"))==ECOLOGY.INCUBATION_SECONDS,"bite damages and begins incubation")
	var calf: Node3D=animal_at(population,"cow",Vector3(1.5,0.65,1.5),true)
	cow.set("calf",calf)
	calf.set("mother",cow)
	await physics_frame
	await physics_frame
	population.choose_target(cow,world.player)
	check(cow.get("target")==mob and bool(cow.get("defend_calf")),"mother protects calf against human zombie")
	var hp_before: int=mob.hp
	population._on_attack(mob,5,cow)
	check(mob.hp==hp_before-5,"defensive attack damages zombie")
	var xp_before: int=int(world.rules.players.local.xp)
	cow.call("become_infected")
	check(not mob.valid_prey(cow),"infected animal no longer valid prey")
	population.choose_target(cow,world.player)
	check(cow.get("target")!=mob,"infected animal ignores human zombie")
	population._on_attack(mob,5,cow)
	check(mob.hp==hp_before-5,"infected animal cannot damage zombie")
	check(int(world.rules.players.local.xp)==xp_before,"animal attacks do not award player XP")
	world.free()
	await process_frame
	print("Wildlife-human zombie failures: ",failures)
	quit(1 if failures else 0)
