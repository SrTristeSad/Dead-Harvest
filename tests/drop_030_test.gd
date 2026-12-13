extends SceneTree
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	p.backpack=true
	var id: int=rules.add_tool("local","pick",2,57)
	CARRY.sync(p)
	var slot: int=p.carry_slots.find("item:%d" % id)
	assert(slot>=0)
	var item: Dictionary=CARRY.remove_equipment(p,slot)
	assert(item=={"equipment":{"kind":"pick","tier":2,"wear":57}})
	assert(rules.find_tool("local",id).is_empty() and int(p.active_tool)==-1)
	assert(CARRY.remove_equipment(p,slot).is_empty())
	var saved: Dictionary=bytes_to_var(var_to_bytes(LOOT.ground_contents(item)))
	assert(saved==item)
	assert(CARRY.receive_equipment(p,saved.equipment))
	var recovered: Dictionary=p.tools.back()
	assert(recovered.id!=id and recovered.wear==57 and recovered.tier==2)
	assert(rules.equip_tool("local",int(recovered.id)))
	assert(rules.tool_remaining("local")==123)
	p.owned_weapons.append("pistol")
	p.weapon="pistol"
	p.clip=7
	p.ammo=10
	p.reload_at=12.0
	CARRY.sync(p)
	var gun: Dictionary=CARRY.remove_equipment(p,p.carry_slots.find("gun:pistol"))
	assert(gun=={"equipment":{"kind":"gun","model":"pistol"},"ammo":7})
	assert(p.clip==0 and p.reload_at==0.0 and p.ammo==10 and not rules.gun_owned("local"))
	assert(CARRY.receive_equipment(p,gun.equipment))
	assert(not CARRY.receive_equipment(p,gun.equipment))
	assert(p.clip==0 and p.ammo==10)
	var ammo: Dictionary=CARRY.remove_stack(p,p.carry_slots.find(_stack_for(p,"ammo")))
	assert(ammo=={"ammo":10} and p.ammo==0)
	assert(LOOT.ground_contents(ammo)==ammo and LOOT.contents(ammo).is_empty())
	assert(LOOT.ground_contents({"equipment":{"kind":"gun","model":"legendary"},"xp":999}).is_empty())
	var full: Dictionary=rules.join("full")
	rules.ensure_tools("full")
	CARRY.sync(full)
	assert(not CARRY.receive_equipment(full,item.equipment))
	assert(full.tools.size()==2)
	print("drop_030 checks passed")
	quit()

func _stack_for(p: Dictionary, kind: String) -> String:
	for key in p.carry_stacks:
		if p.carry_stacks[key].kind==kind: return str(key)
	return ""
