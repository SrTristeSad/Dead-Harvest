extends SceneTree
const RULES = preload("res://game/rules.gd")
const GOALS = preload("res://game/objectives.gd")

func _initialize() -> void:
	var r = RULES.new()
	r.survival_mode=true
	var p: Dictionary=r.join("local")
	p.backpack=true # Physical armor storage requires room for the tested equipment.
	assert(not r.equip_armor("local",1))
	r.gain(p,1000,0)
	p.tool_tier=3
	p.wood=10
	p.iron=18
	p.steel=12
	RULES.BLUEPRINTS.learn(p,["steel_armor"])
	assert(r.craft_armor("local","iron_armor",true).contains("equipada"))
	assert(not r.hurt("local",20) and p.hp==85 and p.armor_wear==5)
	assert(r.equip_armor("local",0) and r.owns_armor("local",1))
	assert(r.armor_remaining("local")==0 and r.armor_piece_wear("local",1)==5)
	assert(not r.hurt("local",20) and p.hp==65)
	assert(r.repair_armor("local",true).contains("nao precisa"))
	assert(r.craft_armor("local","iron_armor",true).contains("ja fabricada"))
	assert(r.craft_armor("local","steel_armor",true).contains("equipada"))
	assert(r.armor_piece_wear("local",1)==5)
	assert(not r.hurt("local",20) and p.hp==53 and p.armor_wear==8)
	assert(r.equip_armor("local",1) and p.armor_wear==5)
	assert(r.armor_piece_wear("local",2)==8)
	assert(r.equip_armor("local",0))
	assert(GOALS.new().values(p,[],0,0,false).armor==2)
	var saved: Dictionary=p.duplicate(true)
	r.players["local"]=saved
	assert(r.owns_armor("local",1) and r.owns_armor("local",2))
	assert(r.equip_armor("local",2) and saved.armor_wear==8)
	assert(r.equip_armor("local",0))
	var old: Dictionary={"alive":true,"armor_tier":1,"armor_wear":13}
	r.players["local"]=old
	assert(r.armor_remaining("local")==87)
	assert(r.equip_armor("local",0) and r.equip_armor("local",1) and old.armor_wear==13)
	print("armor_slots_039 checks passed")
	quit()
