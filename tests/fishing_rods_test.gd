extends SceneTree
const RULES = preload("res://game/rules.gd")
const RODS = preload("res://game/fishing_rods.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")
const FURNITURE = preload("res://game/furniture.gd")
const GRID = preload("res://game/craft_grid.gd")
const PARTS = preload("res://game/recipe_parts.gd")
const HANDS = preload("res://game/first_person_hands.gd")
const FISH = preload("res://game/fish_population.gd")
const SURVIVAL = preload("res://game/survival.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var recipes: Dictionary={}
	for item in GRID.catalogue(): recipes[item.id]=item
	for tier in range(3):
		var profile: Dictionary=RODS.profile(tier)
		assert(recipes.has(profile.id))
		assert(recipes[profile.id].cost==profile.cost and recipes[profile.id].bench==profile.bench)
		assert(PARTS.sum_parts(PARTS.layout(profile.id,profile.cost))==profile.cost)
	assert(is_equal_approx(RODS.wait_seconds(1,8.0),7.2))
	assert(is_equal_approx(RODS.wait_seconds(2,8.0),6.4))
	assert(is_equal_approx(RODS.reaction_seconds(2,2.0),2.7))
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	p.backpack=true
	p.wood=50
	p.iron=20
	p.hide=8
	p.steel=8
	p.copper=8
	CARRY.migrate_rod(p,false)
	CARRY.sync(p)
	var before: Dictionary=p.duplicate(true)
	assert(not CARRY.craft_rod(p,3) and p==before)
	for tier in [1,2]:
		var original: Dictionary=p.duplicate(true)
		assert(CARRY.craft_rod(p,tier))
		for kind in RODS.cost(tier): assert(int(p[kind])==int(original[kind])-int(RODS.cost(tier)[kind]))
		var uid: int=int(p.tools.back().id)
		assert(p.tools.back().tier==tier and p.tool_tier==0)
		assert(rules.equip_tool("local",uid))
		assert(rules.effective_tool_tier("local")==0 and rules.tool_remaining("local")==0)
		assert(not rules.usable_tool("local") and not rules.wear_tool("local"))
		var slot: int=p.carry_slots.find("item:%d" % uid)
		assert(slot>=0)
		var stock: Dictionary={}
		assert(FURNITURE.store_equipment(p,stock,slot))
		assert(FURNITURE.clean_stock(stock)==stock)
		assert(FURNITURE.take_equipment(p,stock,0))
		uid=int(p.tools.back().id)
		var payload: Dictionary=CARRY.remove_equipment(p,p.carry_slots.find("item:%d" % uid))
		assert(payload.equipment.tier==tier and LOOT.ground_contents(payload)==payload)
		assert(LOOT.describe(payload)==RODS.name_for(tier))
		assert(CARRY.receive_equipment(p,payload.equipment))
		assert(p.tool_tier==0)
		var hands:=HANDS.new()
		root.add_child(hands)
		hands.configure("rod_%d" % tier,Vector3.ZERO)
		assert(hands.left_hand.visible)
		var wrist: Vector3=hands.left_hand.position
		hands.apply_fishing_reel(Vector3(0.0,0.0,0.04))
		assert(hands.left_hand.position.is_equal_approx(wrist+Vector3(0.0,0.0,0.04)))
		hands.free()
	assert(LOOT.ground_contents({"equipment":{"kind":"rod","tier":3}}).is_empty())
	assert(bytes_to_var(var_to_bytes(p))==p)
	# Real rod equipment and fishing session retain the grade.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.rules=rules
	world.terrain.generate(86,false)
	world.make_player()
	world.player.set_physics_process(false)
	world.notice=Label.new()
	world.add_child(world.notice)
	world.survival=SURVIVAL.new()
	world.survival.world=world
	var homestead=world.survival.homestead
	homestead.survival=world.survival
	var snapshot: Dictionary=p.duplicate(true)
	assert(homestead.craft("rod_precision").contains("bancada"))
	assert(p==snapshot)
	var uid: int=int(p.tools.back().id)
	assert(CARRY.swap(p,p.carry_slots.find("item:%d" % uid),0))
	p.carry_selected=0
	assert(rules.equip_tool("local",uid))
	world.player.tool_mode=true
	world.player.empty_hand=false
	world.player.current_model="rod_2"
	world.player.viewmodel.show()
	var rod: Node3D=world.make_fishing_rod(world.player.viewmodel,2)
	assert(rod.has_node("LineTip"))
	var population=FISH.new()
	world.add_child(population)
	population.set_physics_process(false)
	population.initialize(world.terrain,86)
	world.fish_population=population
	var id: int=int(population.slots.keys()[0])
	var at: Vector3=population.position_for(id)
	var cast:=Vector3(at.x,TERRAIN.WATER_Y+0.05,at.z)
	assert(homestead.begin_cast(uid,cast,8.0))
	assert(homestead.fishing_rod_tier==2 and is_equal_approx(homestead.fishing,6.4))
	homestead.cast_left=0.0
	world.update_fishing_line()
	assert(is_instance_valid(world.fishing_line) and world.fishing_line.visible)
	homestead.fishing=0.0
	assert(homestead.begin_bite())
	assert(is_equal_approx(homestead.bite,float(homestead.fishing_profile().window)*1.35))
	homestead.cancel_fishing()
	assert(homestead.fishing_rod_tier==0 and p.tool_tier==0)
	world.survival.free()
	world.survival=null
	world.free()
	print("Fishing rods: recipes, bench restriction, inventory/storage/drop grade, no mining unlock, visual grips and timing passed")
	quit()
