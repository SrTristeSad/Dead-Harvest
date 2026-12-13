extends SceneTree
const RULES=preload("res://game/rules.gd")
const CARRY=preload("res://game/carry_slots.gd")
const LOOT=preload("res://game/loot.gd")
const FURNITURE=preload("res://game/furniture.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	p.backpack=false
	p.wood=6
	p.iron=2
	CARRY.migrate_rod(p,false)
	CARRY.sync(p)
	var before: Dictionary=p.duplicate(true)
	assert(not CARRY.craft_rod(p) and p==before)
	p.backpack=true
	CARRY.sync(p)
	assert(CARRY.craft_rod(p))
	assert(p.wood==0 and p.iron==0)
	var uid: int=int(p.tools.back().id)
	var slot: int=p.carry_slots.find("item:%d" % uid)
	assert(slot>=0)
	assert(CARRY.swap(p,slot,0))
	p.carry_selected=0
	assert(CARRY.selected_rod(p)==uid)
	assert(rules.equip_tool("local",uid))
	assert(not rules.usable_tool("local"))
	assert(not rules.tool_matches("local","wood"))
	assert(not rules.tool_matches("local","stone"))
	assert(RULES.item_name(rules.active_tool("local"))=="Vara de pesca")
	p.wood=6
	p.iron=2
	assert(CARRY.craft_rod(p))
	assert(p.tools.back().id!=uid)
	var stock: Dictionary={}
	assert(FURNITURE.store_equipment(p,stock,0))
	assert(CARRY.selected_rod(p)!=uid and rules.find_tool("local",uid).is_empty())
	assert(FURNITURE.clean_stock(stock)==stock)
	assert(FURNITURE.take_equipment(p,stock,0))
	var recovered: int=int(p.tools.back().id)
	var payload: Dictionary=CARRY.remove_equipment(p,p.carry_slots.find("item:%d" % recovered))
	assert(LOOT.ground_contents(payload)==payload)
	assert(LOOT.describe(payload)=="Vara de pesca")
	assert(CARRY.receive_equipment(p,payload.equipment))
	var old: Dictionary=rules.join("legacy")
	rules.ensure_tools("legacy")
	old.backpack=false
	CARRY.migrate_rod(old,true)
	CARRY.sync(old)
	assert(old.tools.size()==3 and old.carry_overflow.size()==1)
	var restored: Dictionary=bytes_to_var(var_to_bytes(old))
	CARRY.migrate_rod(restored,true)
	assert(restored.tools.size()==3)
	# Once migrated, a stale legacy ownership flag cannot recreate a dropped rod.
	restored.tools.pop_back()
	CARRY.migrate_rod(restored,true)
	assert(restored.tools.size()==2)
	print("rod_slots_036 checks passed")
	quit()
