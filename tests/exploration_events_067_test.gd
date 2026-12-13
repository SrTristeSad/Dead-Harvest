extends SceneTree
const EVENTS = preload("res://game/exploration_events.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	var sites: Array[Dictionary]=[]
	for i in range(6):
		sites.append({"id":i,"at":Vector3(40+i*25,0,0)})
	var plan := EVENTS.plan(sites,67)
	assert(plan.size()==3 and plan==EVENTS.plan(sites,67))
	assert(EVENTS.plan([],67).is_empty())
	var ids: Array[int]=[]
	for item in plan:
		assert(int(item.id) not in ids)
		ids.append(int(item.id))
		assert(EVENTS.supplies(item.kind)==LOOT.contents(EVENTS.supplies(item.kind)))
	assert(plan[1].kind=="guarded")
	var controller := EVENTS.new()
	controller.configure(sites,67)
	assert(controller.nearby(plan[0].at).id==plan[0].id)
	controller.activated.append(int(plan[0].id))
	assert(controller.nearby(plan[0].at).is_empty())
	assert(controller.nearby(Vector3.ZERO).is_empty())
	var clear := func(_p: Vector3) -> bool: return true
	var blocked := func(_p: Vector3) -> bool: return false
	var center := Vector3(60,0,60)
	var here := Vector3(60,0,60)
	var slot := EVENTS.find_slot(center,here,67,[10.0],9.0,20.0,clear,[])
	assert(slot!=Vector3.INF)
	assert(is_equal_approx(EVENTS.distance_xz(slot,here),10.0))
	assert(slot==EVENTS.find_slot(center,here,67,[10.0],9.0,20.0,clear,[]))
	assert(EVENTS.find_slot(center,here,67,[10.0],14.0,20.0,clear,[])==Vector3.INF)
	assert(EVENTS.find_slot(center,here,67,[10.0],9.0,20.0,blocked,[])==Vector3.INF)
	var other := EVENTS.find_slot(center,here,67,[10.0],9.0,20.0,clear,[slot])
	assert(other!=Vector3.INF and EVENTS.distance_xz(other,slot)>=EVENTS.SEPARATION)
	# A reload near the old guard home must try another safe position instead of
	# indefinitely postponing the guard. A blocked area still defers the spawn.
	var preferred := center+Vector3(18,0,0)
	assert(EVENTS.restore_slot(preferred,center,here,67,clear)==preferred)
	var fallback := EVENTS.restore_slot(here,center,here,67,clear)
	assert(fallback!=Vector3.INF and EVENTS.distance_xz(fallback,here)>=14.0)
	assert(EVENTS.restore_slot(here,center,here,67,blocked)==Vector3.INF)
	var guard_id: int=int(plan[1].id)
	controller.restore_state({"activated":[guard_id,guard_id,999],"next_at":9999.0,"guards":[{"id":guard_id,"at":plan[1].at,"kind":"common","hp":30},{"id":999,"at":Vector3.ZERO,"kind":"common","hp":30}]},100.0)
	assert(controller.activated==[guard_id])
	assert(controller.next_at==100.0+EVENTS.COOLDOWN)
	assert(controller.pending_guards.size()==1 and int(controller.pending_guards[0].hp)==30)
	controller.restore_state({},200.0)
	assert(controller.activated.is_empty() and controller.pending_guards.is_empty() and controller.next_at==200.0)
	print("Exploration events 0.67 checks passed")
	quit()
