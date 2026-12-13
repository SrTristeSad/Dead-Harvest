extends SceneTree
const RULES = preload("res://game/rules.gd")
const LOOT = preload("res://game/loot.gd")
const FURNITURE = preload("res://game/furniture.gd")

func _initialize() -> void:
	var g = RULES.new()
	g.survival_mode=true
	var p: Dictionary=g.join("local")
	assert(p.level==1 and p.skill_points==0 and not g.gun_owned("local"))
	assert(g.fire("local")==0 and not g.craft("local"))
	assert(g.craft_gear("local","stone_tool",false)=="Materiais insuficientes")
	g.gather_wood("local")
	for i in range(3): g.gather_stone("local")
	assert(p.wood==4 and p.stone==9)
	assert(g.craft_gear("local","stone_tool",false).ends_with("fabricada!"))
	assert(p.stone==1 and p.wood==0 and g.tool_tier("local")==1)
	g.gain(p,60,0)
	assert(p.skill_points==int(p.level)-1)
	var points: int=p.skill_points
	assert(g.spend_skill("local","gather"))
	assert(p.skill_points==points-1 and g.wood_amount("local")==8)
	assert(not g.spend_skill("local","unknown"))
	p.iron=80
	p.wood=80
	var iron: int=p.iron
	assert(g.craft_gear("local","pistol",false).begins_with("Aproxime"))
	assert(p.iron==iron and not g.gun_owned("local"))
	assert(g.craft_gear("local","pistol",true).ends_with("fabricada!"))
	assert(g.gun_owned("local") and p.iron==iron-14 and p.clip==0)
	assert(not g.craft("local"))
	assert(g.craft("local",true) and p.ammo==24)
	assert(g.reload("local"))
	g.tick(1.2)
	assert(p.clip==12 and p.ammo==12 and g.fire("local")==20)
	g.gain(p,2000,0)
	assert(g.spend_skill("local","combat") and g.tool_damage("local")==21)
	assert(g.spend_skill("local","vitality") and g.max_health("local")==115)
	assert(g.craft_gear("local","iron_tool",true).ends_with("fabricada!"))
	assert(g.craft_gear("local","rifle",true).ends_with("fabricada!"))
	assert(p.ammo==23 and p.clip==0 and p.weapon=="rifle")
	assert(g.equip_gun("local","pistol") and p.ammo==23)
	assert(not g.equip_gun("local","heavy"))
	assert(g.next_evolution("local").is_empty())
	assert(LOOT.grant(p,{"stone":5}))
	var stock: Dictionary={}
	assert(FURNITURE.transfer(p,stock,"stone",3,true)==3 and stock.stone==3)
	g.gain(p,100000,0)
	assert(p.level==22)
	for key in RULES.SKILLS:
		while g.skill_rank("local",key)<3: assert(g.spend_skill("local",key))
	assert(p.skill_points==0 and not g.spend_skill("local","vitality"))
	print("Survival 0.09: progression, crafting, equipment, ammunition and storage checks passed")
	quit()
