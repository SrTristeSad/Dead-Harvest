extends SceneTree
const RULES = preload("res://game/rules.gd")
const FURNITURE = preload("res://game/furniture.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	var rules = RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	assert(not rules.mine_coal("local",5))
	rules.add_tool("local","pick",1)
	assert(rules.mine_coal("local",5) and p.coal==5)
	assert(rules.mine_raw("local",5))
	var station: Dictionary={}
	assert(rules.start_smelting("local",station,"iron","coal"))
	assert(p.coal==4 and p.raw_iron==0 and station.smelt_left==10.0)
	assert(not rules.collect_smelting("local",station))
	station.smelt_left=0.0
	assert(rules.collect_smelting("local",station) and p.iron==5)
	assert(not rules.collect_smelting("local",station))
	assert(not rules.start_smelting("local",station,"steel","coal"))
	rules.add_tool("local","pick",2)
	rules.gain(p,300,0)
	assert(not rules.start_smelting("local",station,"steel","wood"))
	assert(rules.start_smelting("local",station,"steel","coal"))
	assert(p.iron==0 and p.coal==2 and station.smelt_left==18.0)
	assert(not rules.start_smelting("local",station,"iron","coal"))
	station.smelt_left=0.0
	assert(rules.collect_smelting("local",station) and p.steel==3)
	assert(not rules.collect_smelting("local",station))
	p.steel=9
	p.wood=6
	assert(rules.craft_gear("local","steel_tool",false).contains("bancada"))
	assert(p.steel==9 and p.wood==6)
	assert(rules.craft_gear("local","steel_tool",true).contains("fabricada"))
	assert(rules.tool_tier("local")==3 and p.steel==0 and p.wood==0)
	assert(rules.tool_damage("local")==40 and rules.mining_amount("local")==8)
	var stock: Dictionary={}
	assert(FURNITURE.transfer(p,stock,"coal",1,true)==1 and p.coal==1)
	assert(LOOT.contents(p).coal==1)
	assert(rules.snapshot("local").coal==1)
	print("Metals 0.11 checks passed")
	quit()
