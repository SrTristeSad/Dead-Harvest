extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	CARRY.sync(p)
	assert(p.carry_slots==["item:1","item:2"])
	assert(not p.backpack and CARRY.quick_count(p)==2)
	p.wood=50
	p.stone=50
	assert(rules.craft_gear("local","stone_tool",false).contains("Sem espaço"))
	assert(p.wood==50 and p.stone==50 and rules.tool_items("local").size()==2)
	assert(CARRY.craft_pack(p))
	assert(p.wood==38 and p.stone==50 and p.carry_slots.size()==18 and CARRY.quick_count(p)==8)
	assert(not CARRY.craft_pack(p))
	assert(rules.craft_gear("local","stone_tool",false).contains("fabricada"))
	assert(rules.craft_gear("local","stone_tool",false).contains("fabricada"))
	assert("item:3" in p.carry_slots and "item:4" in p.carry_slots)
	var source: int=p.carry_slots.find("item:3")
	assert(CARRY.swap(p,source,17))
	assert(p.carry_slots[17]=="item:3" and p.carry_slots[source]=="")
	var saved: Dictionary=p.duplicate(true)
	CARRY.sync(saved)
	assert(saved.carry_slots==p.carry_slots)
	assert(not CARRY.swap(saved,2,18))
	var old: Dictionary=rules.join("old")
	rules.ensure_tools("old")
	for i in range(20): rules.add_tool("old","pick",1)
	CARRY.sync(old,true)
	assert(old.backpack and old.carry_slots.size()==18 and old.carry_overflow.size()==4)
	var overflow: String=old.carry_overflow[0]
	var displaced: String=old.carry_slots[0]
	assert(CARRY.recover_overflow(old,overflow,0))
	assert(old.carry_slots[0]==overflow and displaced in old.carry_overflow)
	assert(CARRY.catalog(old).size()==22)
	print("carry_028 checks passed")
	quit()
