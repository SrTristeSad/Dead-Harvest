extends SceneTree
const PARKING = preload("res://game/roadside_vehicles.gd")
const PATHS = preload("res://game/rural_paths.gd")

func _initialize() -> void:
	var paths := PATHS.new()
	var route := PackedVector2Array()
	for x in range(-90,91,2):
		var point := Vector2(x,30)
		route.append(point)
		paths.cells[PATHS.grid_id(point)]=true
	paths.routes.append(route)
	var clear := func(_p: Vector2) -> bool: return true
	var blocked := func(_p: Vector2) -> bool: return false
	var slots := PARKING.plan(paths,65,clear)
	assert(slots.size()==3)
	assert(slots==PARKING.plan(paths,65,clear))
	assert(PARKING.plan(paths,65,blocked).is_empty())
	assert(PARKING.plan(paths,65,clear,0).is_empty())
	for i in range(slots.size()):
		var slot: Dictionary=slots[i]
		var p: Vector2=slot.point
		assert(is_equal_approx(p.distance_to(slot.road),PARKING.OFFSET))
		assert(not paths.near(p,1.5))
		assert(is_equal_approx(absf(sin(slot.yaw)),1.0))
		assert(slot.fuel>=10 and slot.fuel<=25 and not slot.cargo.is_empty())
		for j in range(i): assert(p.distance_to(slots[j].point)>=PARKING.SEPARATION)
	paths.routes.clear()
	paths.cells.clear()
	assert(PARKING.plan(paths,65,clear).is_empty())
	print("Roadside vehicle checks passed")
	quit()
