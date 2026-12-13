extends SceneTree
const RULES = preload("res://game/rules.gd")
const INVENTORY = preload("res://game/inventory_view.gd")

func _initialize() -> void:
	var g = RULES.new()
	g.survival_mode=true
	var p: Dictionary=g.join("local")
	p.iron=4
	assert(not g.craft("local") and p.iron==4 and p.ammo==0 and p.xp==0)
	p.iron=10
	var view: Dictionary=INVENTORY.view(g.snapshot("local"),[],"pistol",true,false,0,false)
	assert(view.can_craft and view.cost==5 and view.batch==24 and not view.can_reload)
	assert(g.craft("local") and p.ammo==24 and p.iron==5 and p.xp==3)
	p.owned_weapons=["pistol","rifle"]
	assert(g.equip_gun("local","rifle"))
	assert(g.craft("local") and p.ammo==48 and p.iron==0 and p.xp==6)
	assert(not g.craft("local"))
	assert(g.reload("local"))
	g.tick(1.2)
	assert(p.clip==24 and p.ammo==24)
	assert(g.fire("local")==25 and p.clip==23)
	assert(g.equip_gun("local","pistol") and p.clip==0 and p.ammo==47)
	print("Ammo 0.09.1: shared reserve, inventory, costs and reload checks passed")
	quit()
