extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const FURNITURE = preload("res://game/furniture.gd")
const VEHICLES = preload("res://game/vehicle_survival.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	p.tools=[p.tools[0]]
	p.backpack=false
	# New player: one tool and a single empty hand.
	for key in CARRY.LIMITS: p[key]=0
	CARRY.sync(p)
	var stock: Dictionary={"eggs":20,"seed_carrot":10}
	assert(FURNITURE.transfer(p,stock,"eggs",99,false)==16)
	assert(p.eggs==16 and stock.eggs==4)
	assert(FURNITURE.transfer(p,stock,"seed_carrot",10,false)==0)
	assert(FURNITURE.transfer(p,stock,"eggs",16,true)==16)
	assert(FURNITURE.transfer(p,stock,"seed_carrot",10,false)==10)
	assert(p.seed_carrot==10 and stock.seed_carrot==0)
	# Recover all products, as long as a slot is available.
	p.backpack=true
	CARRY.sync(p)
	for key in ["fish","saplings","tomato","carrot","greens","seed_tomato","seed_greens"]:
		stock[key]=4
		assert(FURNITURE.transfer(p,stock,key,4,false)==4)
		assert(FURNITURE.transfer(p,stock,key,4,true)==4)
	# Each tool is stored separately and keeps its exact wear.
	var uid: int=rules.add_tool("local","pick",2,57)
	CARRY.sync(p)
	var cargo: Dictionary={}
	assert(FURNITURE.store_equipment(p,cargo,p.carry_slots.find("item:%d" % uid),VEHICLES.capacity(0)))
	assert(FURNITURE.total(cargo)==1 and rules.find_tool("local",uid).is_empty())
	assert(FURNITURE.take_equipment(p,cargo,0))
	assert(p.tools.back().wear==57 and p.tools.back().tier==2)
	assert(FURNITURE.total(cargo)==0)
	# Failed loaded-gun deposit must not consume the weapon or its magazine.
	p.owned_weapons.append("pistol")
	p.weapon="pistol"
	p.clip=7
	CARRY.sync(p)
	var gun_slot: int=p.carry_slots.find("gun:pistol")
	assert(not FURNITURE.store_equipment(p,cargo,gun_slot,7))
	assert(p.clip==7 and "pistol" in p.owned_weapons and cargo.is_empty())
	assert(FURNITURE.store_equipment(p,cargo,gun_slot,8))
	assert(p.clip==0 and cargo.ammo==7 and FURNITURE.total(cargo)==8)
	assert(FURNITURE.transfer(p,cargo,"wood",1,true,8)==0)
	var saved: Dictionary=bytes_to_var(var_to_bytes(cargo))
	assert(FURNITURE.clean_stock(saved)==cargo)
	assert(FURNITURE.take_equipment(p,saved,0))
	assert(p.clip==0 and saved.ammo==7 and FURNITURE.total(saved)==7)
	# Old overflow is preserved and blocks deposits until withdrawn.
	var legacy: Dictionary=FURNITURE.clean_stock({"wood":300,"eggs":4})
	assert(FURNITURE.total(legacy)==304)
	assert(FURNITURE.transfer(p,legacy,"seed_carrot",1,true)==0)
	p.alive=false
	assert(FURNITURE.transfer(p,legacy,"wood",1,false)==0)
	assert(not FURNITURE.store_equipment(p,legacy,0))
	print("storage_slots_033 checks passed")
	quit()
