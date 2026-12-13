extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")
const FARM = preload("res://game/survival.gd")

class FarmWorld extends Node:
	var rules = preload("res://game/rules.gd").new()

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
	# New characters keep one hand available for wood, not hidden seeds.
	farm.initialize_farm_inventory(p,true)
	CARRY.sync(p)
	assert(p.carry_slots==["item:1",""] and farm.seed_count("greens")==0)
	assert(farm.add_seed("carrot",2))
	assert(farm.seed_count("carrot")==2 and CARRY.space_for(p,"wood")==0)
	assert(not farm.add_seed("tomato",1))
	assert(farm.seed_count("tomato")==0)
	var before: Dictionary=p.duplicate(true)
	assert(not CARRY.try_change(p,{"carrot":2,"seed_carrot":1}))
	assert(p==before)
	assert(not farm.add_seed("carrot",-3))
	assert(farm.add_seed("carrot",-2) and CARRY.room(p))
	# A mature harvest grants both outputs, or neither.
	p.wood=12
	assert(CARRY.craft_pack(p))
	assert(CARRY.try_change(p,{"carrot":2,"seed_carrot":1}))
	assert(farm.crop_count("carrot")==2 and farm.seed_count("carrot")==1)
	assert(CARRY.try_change(p,{"carrot":-2,"food":1}))
	assert(farm.crop_count("carrot")==0 and p.food==1)
	assert(farm.add_seed("tomato",40))
	assert(CARRY.LIMITS.seed_tomato==32 and CARRY.LIMITS.tomato==16)
	var slot: int=-1
	for i in range(p.carry_slots.size()):
		if CARRY.stack(p,p.carry_slots[i]).get("kind","")=="seed_tomato":
			slot=i
			break
	assert(slot>=0)
	var drop: Dictionary=CARRY.remove_stack(p,slot)
	assert(drop=={"seed_tomato":32} and farm.seed_count("tomato")==8)
	assert(LOOT.ground_contents(drop)==drop)
	assert(CARRY.try_change(p,drop) and farm.seed_count("tomato")==40)
	var restored: Dictionary=bytes_to_var(var_to_bytes(p))
	CARRY.migrate_farming(restored,{"seed_tomato":999})
	CARRY.sync(restored)
	assert(restored.seed_tomato==40 and restored.carry_slots==p.carry_slots)
	# Legacy saves may exceed capacity, but no resources may disappear.
	var old: Dictionary={"tools":[],"backpack":false}
	CARRY.migrate_farming(old,{"seed_greens":5,"tomato":100})
	CARRY.sync(old)
	assert(old.seed_greens==5 and old.tomato==100 and int(old.resource_overflow.tomato)>0)
	CARRY.migrate_farming(old,{"tomato":1000})
	assert(old.tomato==100)
	old.alive=false
	assert(LOOT.extract_dead(old)=={"seed_greens":5,"tomato":100})
	assert(LOOT.extract_dead(old).is_empty())
	farm.free()
	w.queue_free()
	print("farming_slots_031 checks passed")
	quit()
