extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")
const PROTECTION = preload("res://game/protection.gd")
const BP = preload("res://game/blueprints.gd")

func _initialize() -> void:
	assert(RULES.ARMOR_NAMES[1]=="Colete improvisado")
	assert(RULES.ARMOR_NAMES[2]=="Armadura balística")
	assert(BP.NAMES.steel_armor==PROTECTION.NAMES[2])
	assert(PROTECTION.icon(1)!=PROTECTION.icon(2))
	for tier in [0,1,2]:
		assert(ResourceLoader.exists("res://assets/ui/%s.svg" % PROTECTION.icon(tier)))
	var r = RULES.new()
	r.survival_mode=true
	var p: Dictionary=r.join("local")
	p.backpack=true
	p.armor_tier=1
	p.armor_wear=17
	p.armor_reserve={"2":8}
	CARRY.sync(p)
	assert(r.armor_remaining("local")==83)
	assert(LOOT.describe({"equipment":CARRY.armor_item(p,"armor:2")})=="Armadura balística (212/220)")
	assert(r.equip_armor("local",2))
	assert(p.armor_wear==8 and r.armor_piece_wear("local",1)==17)
	assert(LOOT.describe({"equipment":CARRY.armor_item(p,"armor:1")})=="Colete improvisado (83/100)")
	assert(not r.hurt("local",20) and p.hp==88 and p.armor_wear==16)
	assert(r.equip_armor("local",1))
	assert(not r.hurt("local",20) and p.hp==73 and p.armor_wear==22)
	assert(not r.hurt("local",3,"",false) and p.armor_wear==22)
	print("protection_041 checks passed")
	quit()
