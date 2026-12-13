extends SceneTree
const NAVIGATION = preload("res://game/navigation.gd")
var failures := 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
func _initialize() -> void:
	var nav = NAVIGATION.new()
	var obstacle := Rect2(-4, -4, 8, 8)
	nav.configure([obstacle])
	check(nav.grid.is_point_solid(Vector2i.ZERO), "building center blocked")
	check(not nav.grid.is_point_solid(Vector2i(8, 0)), "road remains open")
	var route: PackedVector3Array = nav.route(Vector3(-10, 1, 0), Vector3(10, 1, 0))
	check(route.size() > 0, "path around building")
	for p in route:
		check(not obstacle.grow(nav.CLEARANCE).has_point(Vector2(p.x, p.z)), "waypoint outside building")
	if route.size() > 0:
		check(route[-1].distance_to(Vector3(10, 1, 0)) < nav.CELL, "path reaches destination")
	var snapped: Vector2i = nav.closest_cell(Vector3.ZERO)
	check(not nav.grid.is_point_solid(snapped), "blocked destination resolves to nearby road")
	print("Navigation failures: ", failures)
	quit(1 if failures else 0)
