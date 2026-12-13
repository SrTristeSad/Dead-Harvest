extends SceneTree
const RULES = preload("res://game/rules.gd")
const INV = preload("res://game/inventory_view.gd")

func _initialize() -> void:
	var g = RULES.new()
	g.survival_mode=true
	var p: Dictionary=g.join("local")
	g.gain(p,1000,0)
	p.tool_tier=2
	p.wood=100
	p.iron=100
	assert(g.upgrade_magazine("local","pistol",true).contains("primeiro"))
	assert(g.craft_gear("local","pistol",true).ends_with("fabricada!"))
	var iron: int=p.iron
	assert(g.upgrade_magazine("local","pistol",false).contains("bancada"))
	assert(p.iron==iron and g.magazine_capacity("local")==12)
	assert(g.upgrade_magazine("local","pistol",true).begins_with("Melhoria instalada"))
	assert(p.iron==iron-6 and p.clip==0 and g.magazine_capacity("local")==16)
	assert(g.upgrade_magazine("local","pistol",true).contains("ja instalada"))
	assert(p.iron==iron-6)
	assert(g.spend_skill("local","reload"))
	p.ammo=20
	assert(g.reload("local"))
	assert(is_equal_approx(float(p.reload_duration),0.99))
	g.tick(1.0)
	assert(p.clip==16 and p.ammo==4)
	assert(not g.reload("local"))
	var view: Dictionary=INV.view(g.snapshot("local"),[],"pistol",false,false,0,false)
	assert(view.capacity==16 and not view.can_reload)
	RULES.BLUEPRINTS.learn(p,["rifle"])
	assert(g.craft_gear("local","rifle",true).ends_with("fabricada!"))
	assert(g.magazine_capacity("local")==24 and p.ammo==20 and p.clip==0)
	assert(g.equip_gun("local","pistol") and g.magazine_capacity("local")==16)
	assert(g.spend_skill("local","maintenance"))
	var equipped: Dictionary=g.active_tool("local")
	equipped.wear=180
	p.tool_wear=180
	iron=p.iron
	assert(g.repair_tool("local",true).ends_with("reparada!"))
	assert(p.iron==iron-5 and p.tool_wear==0)
	assert(g.repair_discount("local",1)==1)
	var restored: Dictionary=bytes_to_var(var_to_bytes(p))
	g.players["local"]=restored
	assert(g.magazine_capacity("local")==16 and g.skill_rank("local","reload")==1)
	g.gain(restored,100000,0)
	assert(restored.level==28)
	var legacy = RULES.new()
	legacy.join("local")
	assert(legacy.magazine_capacity("local")==12)
	assert(not legacy.magazine_upgraded("local","pistol"))
	print("Weapon upgrades 0.17 checks passed")
	quit()
