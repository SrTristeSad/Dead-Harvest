extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")
const FARM = preload("res://game/survival.gd")

class FarmWorld extends Node3D:
	var rules = RULES.new()
	var player := Node3D.new()
	func _ready() -> void:
		add_child(player)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var w := FarmWorld.new()
	root.add_child(w)
	w.rules.survival_mode=true
	var p: Dictionary=w.rules.join("local")
	w.rules.ensure_tools("local")
	p.tools=[p.tools[0]]
	var farm = FARM.new()
	farm.world=w
	w.add_child(farm)
	var h = farm.homestead
	farm.initialize_farm_inventory(p,true)
	CARRY.sync(p)
	assert(p.carry_slots==["item:1",""])
	assert(h.receive_product("eggs",15)==15)
	assert(h.receive_product("eggs",3)==1)
	assert(h.product_count("eggs")==16)
	assert(h.receive_product("fish",1)==0 and not farm.add_sapling(1))
	var camp := Node3D.new()
	w.add_child(camp)
	farm.camps.append(camp)
	var before: Dictionary=p.duplicate(true)
	h.craft("cook_egg")
	assert(p==before) # Remaining eggs occupy the only resource slot.
	assert(CARRY.remove_stack(p,1)=={"eggs":16})
	assert(h.receive_product("fish",1)==1)
	h.craft("cook_fish")
	assert(h.product_count("fish")==0 and p.food==1)
	assert(CARRY.remove_stack(p,1)=={"food":1})
	assert(farm.add_sapling(32) and not farm.add_sapling(1))
	assert(farm.add_sapling(-1) and farm.sapling_count()==31)
	assert(CARRY.remove_stack(p,1)=={"saplings":31})
	# Migration must be idempotent and preserve overflow in old saves.
	var old: Dictionary={"tools":[],"alive":true,"backpack":false}
	CARRY.migrate_homestead(old,{"fish":25,"eggs":20,"saplings":12})
	CARRY.sync(old)
	assert(old.fish==25 and old.eggs==20 and old.saplings==12)
	assert(not old.resource_overflow.is_empty())
	var restored: Dictionary=bytes_to_var(var_to_bytes(old))
	CARRY.migrate_homestead(restored,{"fish":999})
	CARRY.sync(restored)
	assert(restored.fish==25 and restored.carry_slots==old.carry_slots)
	restored.alive=false
	var drop: Dictionary=LOOT.extract_dead(restored)
	assert(drop=={"fish":25,"eggs":20,"saplings":12})
	assert(LOOT.ground_contents(drop)==drop and LOOT.extract_dead(restored).is_empty())
	assert(not LOOT.describe(drop).is_empty())
	w.free()
	print("production_slots_032 checks passed")
	quit()
