extends RefCounted
## Lightweight planar A* for the existing city. Coordinates are meters in X/Z.
const LAYOUT = preload("res://game/map_layout.gd")
const CELL := 0.75
const LIMIT := 158 # (120 m edge - 1.5 m margin) / 0.75 m
const CLEARANCE := 0.43
var grid := AStarGrid2D.new()
var revision: int=0

func configure(buildings: Array, clearance: float=CLEARANCE) -> void:
	# Reset prior solids when a destructible structure disappears.
	revision+=1
	grid.clear()
	grid.region = Rect2i(-LIMIT, -LIMIT, LIMIT * 2 + 1, LIMIT * 2 + 1)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	# Rasterize only occupied rectangles, not every cell against every building.
	for raw in buildings:
		var rect: Rect2 = raw.grow(clearance)
		var low := Vector2i(maxi(-LIMIT,ceili(rect.position.x/CELL)),maxi(-LIMIT,ceili(rect.position.y/CELL)))
		var high := Vector2i(mini(LIMIT,floori(rect.end.x/CELL)),mini(LIMIT,floori(rect.end.y/CELL)))
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				grid.set_point_solid(Vector2i(x,z))

func walkable_cell(cell: Vector2i) -> bool:
	return grid.region.has_point(cell) and not grid.is_point_solid(cell)

# A visible player through a window is not necessarily reachable in a straight line.
# Use the same inflated obstacle grid and diagonal rule as route().
func segment_clear(origin: Vector3,destination: Vector3) -> bool:
	var a := Vector2(origin.x,origin.z)/CELL
	var b := Vector2(destination.x,destination.z)/CELL
	var count: int=maxi(1,ceili(a.distance_to(b)*3.0))
	var previous := Vector2i(roundi(a.x),roundi(a.y))
	if not walkable_cell(previous): return false
	for i in range(1,count+1):
		var sample: Vector2=a.lerp(b,float(i)/float(count))
		var cell := Vector2i(roundi(sample.x),roundi(sample.y))
		if not walkable_cell(cell): return false
		if cell.x!=previous.x and cell.y!=previous.y:
			if not walkable_cell(Vector2i(cell.x,previous.y)) or not walkable_cell(Vector2i(previous.x,cell.y)): return false
		previous=cell
	return true

func closest_cell(p: Vector3) -> Vector2i:
	var origin := Vector2i(clampi(roundi(p.x / CELL), -LIMIT, LIMIT), clampi(roundi(p.z / CELL), -LIMIT, LIMIT))
	if not grid.is_point_solid(origin):
		return origin
	var best := origin
	var distance := INF
	for x in range(-12, 13):
		for z in range(-12, 13):
			var candidate := origin + Vector2i(x, z)
			if not grid.region.has_point(candidate) or grid.is_point_solid(candidate):
				continue
			var d := Vector2(candidate).distance_squared_to(Vector2(p.x, p.z) / CELL)
			if d < distance:
				distance = d
				best = candidate
	return best

func route(origin: Vector3, destination: Vector3, allow_partial: bool=false) -> PackedVector3Array:
	var start := closest_cell(origin)
	var finish := closest_cell(destination)
	var result := PackedVector3Array()
	if grid.is_point_solid(start) or grid.is_point_solid(finish):
		return result
	var points := grid.get_point_path(start, finish, allow_partial)
	for i in range(points.size()):
		var p := points[i]
		var next := Vector3(p.x, origin.y, p.y)
		if i == 0 and next.distance_to(origin) < 0.35:
			continue
		result.append(next)
	return result
