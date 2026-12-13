extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")
const FURNITURE = preload("res://game/furniture.gd")

func _initialize() -> void:
	var r = RULES.new()
	r.survival_mode=true
	var p: Dictionary=r.join("local")
	p.backpack=false
	p.tools=[{"id":1,"kind":"axe","tier":0,"wear":0}]
	p.armor_tier=1
	p.armor_wear=17
	CARRY.sync(p)
	assert(r.equip_armor("local",0))
	assert("armor:1" in p.carry_slots and p.carry_slots.size()==2)
	assert(CARRY.armor_item(p,"armor:1").wear==17)
	assert(not CARRY.room(p))
	assert(not CARRY.receive_equipment(p,{"kind":"armor","tier":2,"wear":8}))
	assert(r.equip_armor("local",1) and p.armor_wear==17)
	assert(CARRY.receive_equipment(p,{"kind":"armor","tier":2,"wear":8}))
	assert(not CARRY.room(p))
	var before: Dictionary=p.duplicate(true)
	assert(not r.equip_armor("local",0) and p==before)
	var slot: int=p.carry_slots.find("armor:2")
	assert(r.equip_armor("local",2) and p.armor_wear==8)
	assert(p.carry_slots[slot]=="armor:1")
	assert(CARRY.armor_item(p,"armor:1").wear==17)
	var chest: Dictionary={}
	assert(not FURNITURE.store_equipment(p,chest,slot,0))
	assert(FURNITURE.store_equipment(p,chest,slot,1))
	assert(not r.owns_armor("local",1) and chest.equipment[0].wear==17)
	assert(FURNITURE.clean_stock(chest)==chest)
	assert(FURNITURE.take_equipment(p,chest,0))
	assert(chest.is_empty())
	assert(FURNITURE.player_cards(p)[p.carry_slots.find("armor:1")].item.wear==17)
	var payload: Dictionary=CARRY.remove_equipment(p,p.carry_slots.find("armor:1"))
	assert(LOOT.ground_contents(payload)==payload)
	assert(LOOT.describe(payload).contains("83/100"))
	assert(CARRY.receive_equipment(p,payload.equipment))
	assert(not CARRY.receive_equipment(p,payload.equipment))
	assert(r.armor_piece_wear("local",1)==17 and p.armor_wear==8)
	# Old reserve with no free slot remains recoverable, not silently deleted.
	var old: Dictionary={"alive":true,"backpack":false,"tools":[{"id":1,"kind":"axe"},{"id":2,"kind":"pick"}],"armor_tier":1,"armor_wear":12,"armor_reserve":{"2":29}}
	r.players["local"]=old
	CARRY.sync(old)
	assert("armor:2" in old.carry_overflow)
	assert(not r.equip_armor("local",2))
	old.backpack=true
	CARRY.sync(old)
	assert(r.equip_armor("local",2) and old.armor_wear==29)
	assert(CARRY.armor_item(old,"armor:1").wear==12)
	# Craft failure must not consume ingredients when the old piece cannot fit.
	p=r.join("local")
	p.tools=[{"id":1,"kind":"axe","tier":0,"wear":0},{"id":2,"kind":"pick","tier":0,"wear":0}]
	p.armor_tier=1
	p.armor_wear=5
	p.backpack=false
	p.tool_tier=3
	r.gain(p,1000,0)
	p.wood=6
	p.steel=12
	RULES.BLUEPRINTS.learn(p,["steel_armor"])
	CARRY.sync(p)
	before=p.duplicate(true)
	assert(r.craft_armor("local","steel_armor",true).contains("Sem espaço"))
	assert(p==before)
	p.backpack=true
	assert(r.craft_armor("local","steel_armor",true).contains("equipada"))
	assert(p.wood==0 and p.steel==0 and r.armor_piece_wear("local",1)==5)
	print("armor_inventory_040 checks passed")
	quit()
