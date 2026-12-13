extends SceneTree
const RULES = preload("res://game/rules.gd")
const FURNITURE = preload("res://game/furniture.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	var rules = RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	assert(not rules.mine_raw("local",5))
	assert(rules.gather_wood("local",1) and p.wood==1)
	assert(not rules.gather_wood("local",0) and p.wood==1)
	rules.equip_tool_kind("local","pick")
	assert(rules.gather_stone("local",2) and p.stone==2)
	rules.add_tool("local","pick",1)
	assert(rules.mine_raw("local",10) and p.raw_iron==10 and p.iron==0)
	var station: Dictionary={}
	assert(not rules.start_smelting("local",station))
	p.wood=4
	assert(rules.start_smelting("local",station))
	assert(p.wood==2 and p.raw_iron==5 and station.smelt_left==10.0)
	assert(not rules.start_smelting("local",station))
	assert(not rules.collect_smelting("local",station) and p.iron==0)
	station.smelt_left=0.0
	assert(not rules.start_smelting("local",station))
	assert(rules.collect_smelting("local",station) and p.iron==5)
	assert(not rules.collect_smelting("local",station))
	assert(not rules.craft("local",false))
	assert(rules.craft("local",true) and p.iron==0)
	var stock: Dictionary={}
	assert(FURNITURE.transfer(p,stock,"raw_iron",3,true)==3 and p.raw_iron==2)
	assert(LOOT.contents(p).get("raw_iron",0)==2)
	print("Resource 0.10 checks passed")
	quit()
