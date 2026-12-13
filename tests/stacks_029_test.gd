extends SceneTree
const CARRY = preload("res://game/carry_slots.gd")
const RULES = preload("res://game/rules.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	p.tools=[p.tools[0]]
	CARRY.sync(p)
	assert(p.carry_slots==["item:1",""])
	assert(CARRY.space_for(p,"wood")==32)
	p.wood=12
	CARRY.sync(p)
	assert(CARRY.stack(p,p.carry_slots[1]).count==12)
	assert(CARRY.space_for(p,"stone")==0)
	assert(CARRY.space_for(p,"wood")==20)
	assert(CARRY.craft_pack(p))
	assert(p.wood==0 and p.carry_slots.size()==18)
	p.wood=48
	CARRY.sync(p)
	var a: int=-1
	# Stack identifiers are implementation details; locate by resource instead.
	for i in range(p.carry_slots.size()):
		if CARRY.stack(p,p.carry_slots[i]).get("kind","")=="wood":
			a=i
			break
	assert(a>=0 and CARRY.stack(p,p.carry_slots[a]).count==32)
	assert(CARRY.split(p,a))
	assert(CARRY.stack(p,p.carry_slots[a]).count==16 and p.wood==48)
	var b: int=-1
	for i in range(p.carry_slots.size()):
		if i!=a and CARRY.stack(p,p.carry_slots[i]).get("kind","")=="wood":
			b=i
			break
	assert(b>=0 and CARRY.merge_or_swap(p,a,b))
	assert(p.wood==48 and p.carry_slots[a]=="")
	var dropped: Dictionary=CARRY.remove_stack(p,b)
	assert(dropped.wood==32 and p.wood==16)
	var restored: Dictionary=p.duplicate(true)
	CARRY.sync(restored)
	assert(restored.carry_slots==p.carry_slots and restored.carry_stacks==p.carry_stacks)
	p.wood=10000
	CARRY.sync(p)
	assert(CARRY.space_for(p,"wood")==0 and p.resource_overflow.wood>0)
	var total: int=int(p.resource_overflow.wood)
	for record in p.carry_stacks.values():
		if record.kind=="wood": total+=int(record.count)
	assert(total==10000)
	print("stacks_029 checks passed")
	quit()
