extends RefCounted
## Local inventory reconciliation cache. Compare exact data, never hash-only.
## Keep the original sync implementation authoritative for every changed input.
const CARRY = preload("res://game/carry_slots.gd")
const KEYS := ["tools","owned_weapons","armor_tier","armor_reserve","backpack","backpack_tier","carry_slots","carry_stacks","carry_selected","carry_overflow","resource_overflow","item_hotbar","weapon","next_stack_id"]
var previous: Dictionary={}
var initialized: bool=false
var runs: int=0

static func inputs(p: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for key in KEYS:
		if p.has(key): result[key]=p[key]
	for kind in CARRY.LIMITS:
		if p.has(kind): result[kind]=p[kind]
	return result

func reconcile(p: Dictionary) -> bool:
	if p.is_empty():
		initialized=false
		previous.clear()
		return false
	var current: Dictionary=inputs(p)
	if initialized and current==previous: return false
	CARRY.sync(p)
	# Deep copy after synchronization. In-place stack and tool changes must
	# remain detectable on the following frame.
	previous=inputs(p).duplicate(true)
	initialized=true
	runs+=1
	return true
