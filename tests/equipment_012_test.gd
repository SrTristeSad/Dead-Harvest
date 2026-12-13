extends SceneTree
const RULES = preload("res://game/rules.gd")

func _initialize() -> void:
	var rules = RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	p.backpack=true # Physical armor storage requires room for the tested equipment.
	assert(rules.tool_remaining("local")==0 and not rules.wear_tool("local"))
	rules.add_tool("local","pick",1,89)
	assert(rules.wear_tool("local"))
	assert(not rules.usable_tool("local") and not rules.mine_raw("local",2))
	assert(not rules.wear_tool("local"))
	p.stone=4
	assert(rules.repair_tool("local",false).contains("bancada") and p.stone==4)
	assert(rules.repair_tool("local",true).contains("reparada") and p.stone==0)
	assert(rules.tool_remaining("local")==90)
	rules.add_tool("local","pick",2,179)
	assert(rules.wear_tool("local"))
	assert(not rules.usable_tool("local") and not rules.mine_raw("local",2))
	assert(not rules.wear_tool("local"))
	p.iron=6
	assert(rules.repair_tool("local",true).contains("reparada") and p.iron==0)
	p.iron=26
	p.wood=10
	rules.gain(p,1000,0)
	assert(rules.craft_armor("local","iron_armor",false).contains("bancada") and p.iron==26)
	assert(rules.craft_armor("local","iron_armor",true).contains("equipada") and p.iron==8)
	assert(rules.armor_remaining("local")==100)
	assert(not rules.hurt("local",20) and p.hp==85 and rules.armor_remaining("local")==95)
	assert(not rules.hurt("local",3,"",false) and p.hp==82 and rules.armor_remaining("local")==95)
	p.armor_wear=99
	assert(not rules.hurt("local",20) and p.hp==63 and rules.armor_remaining("local")==0)
	assert(rules.repair_armor("local",false).contains("bancada") and p.iron==8)
	assert(rules.repair_armor("local",true).contains("reparada") and p.iron==0)
	assert(rules.armor_remaining("local")==100)
	rules.add_tool("local","pick",3)
	p.steel=12
	RULES.BLUEPRINTS.learn(p,["steel_armor"])
	assert(rules.craft_armor("local","steel_armor",true).contains("equipada") and p.steel==0)
	assert(not rules.hurt("local",20) and p.hp==51 and rules.armor_remaining("local")==212)
	assert(rules.snapshot("local").equipment_status.contains("Armadura balística"))
	print("Equipment 0.12 checks passed")
	quit()
