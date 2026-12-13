extends SceneTree
const RULES = preload("res://game/rules.gd")
const INVENTORY = preload("res://game/inventory_view.gd")

func _initialize() -> void:
	var g = RULES.new()
	g.survival_mode=true
	var p: Dictionary=g.join("local")
	p.iron=4
	assert(not g.craft("local",true) and p.iron==4 and p.ammo==0 and p.xp==0)
	p.iron=10
	var view: Dictionary=INVENTORY.view(g.snapshot("local"),[],"pistol",true,false,0,false)
	assert(not view.can_craft and view.cost==5 and view.batch==24 and not view.can_reload)
	assert(not g.craft("local") and p.iron==10 and p.ammo==0 and p.xp==0)
	assert(g.craft("local",true) and p.ammo==24 and p.iron==5 and p.xp==3)
	p.owned_weapons=["pistol","rifle"]
	assert(g.equip_gun("local","rifle"))
	assert(not g.craft("local") and p.iron==5 and p.ammo==24 and p.xp==3)
	assert(g.craft("local",true) and p.ammo==48 and p.iron==0 and p.xp==6)
	assert(not g.craft("local",true))
	assert(g.reload("local"))
	g.tick(1.2)
	assert(p.clip==24 and p.ammo==24)
	assert(g.fire("local")==25 and p.clip==23)
	assert(g.equip_gun("local","pistol") and p.clip==0 and p.ammo==47)
	# Current physical inventory: an axe and an iron stack fill both hands.
	var limited: Dictionary=g.join("capacity")
	g.ensure_tools("capacity")
	limited.tools=[limited.tools[0]]
	limited.iron=10
	RULES.CARRY.sync(limited)
	assert(g.survival_ammo_error("capacity",true).contains("Sem espaço"))
	assert(not g.craft("capacity",true) and limited.iron==10 and limited.ammo==0)
	# Consuming the entire iron stack releases a slot for the ammunition.
	limited.iron=RULES.SURVIVAL_AMMO_COST
	RULES.CARRY.sync(limited)
	assert(g.survival_ammo_error("capacity",true).is_empty())
	assert(g.craft("capacity",true) and limited.iron==0 and limited.ammo==RULES.SURVIVAL_AMMO_BATCH)
	assert(limited.resource_overflow.is_empty())
	print("Ammo 0.09.2: bench requirement, inventory, costs and reload checks passed")
	quit()
