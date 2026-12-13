extends SceneTree
const CARRY = preload("res://game/carry_slots.gd")

func _initialize() -> void:
	var p: Dictionary={"alive":true,"tools":[{"id":1,"kind":"axe","tier":0,"wear":0}],"wood":12,"iron":0,"steel":0}
	CARRY.sync(p)
	assert(CARRY.capacity(p)==2 and CARRY.quick_count(p)==2)
	assert(CARRY.craft_pack(p))
	assert(p.backpack_tier==1 and p.wood==0 and CARRY.capacity(p)==18)
	assert(CARRY.quick_count(p)==8)
	p.wood=24
	p.iron=3
	CARRY.sync(p)
	var before: Dictionary=p.duplicate(true)
	assert(not CARRY.upgrade_pack(p) and p==before)
	p.iron=4
	p.stone=48
	CARRY.sync(p)
	var axe: int=p.carry_slots.find("item:1")
	assert(CARRY.swap(p,axe,17))
	assert(CARRY.upgrade_pack(p))
	assert(p.wood==0 and p.iron==0 and p.stone==48)
	assert(CARRY.capacity(p)==26 and p.carry_slots[17]=="item:1")
	p.wood=32
	p.steel=6
	assert(CARRY.upgrade_pack(p))
	assert(CARRY.capacity(p)==34 and CARRY.quick_count(p)==8)
	assert(p.wood==0 and p.steel==0 and p.stone==48)
	assert(p.carry_slots[17]=="item:1")
	before=p.duplicate(true)
	assert(not CARRY.upgrade_pack(p) and p==before)
	var saved: Dictionary=p.duplicate(true)
	CARRY.sync(saved)
	assert(saved.backpack_tier==3 and saved.carry_slots==p.carry_slots)
	var old: Dictionary={"backpack":true,"wood":10}
	CARRY.sync(old)
	assert(old.backpack_tier==1 and CARRY.capacity(old)==18 and old.wood==10)
	print("backpack_tiers_038 checks passed")
	quit()
