extends RefCounted
## Deterministic dirt tracks. No changes to heights, collision or existing layouts.
const STEP := 2.0
const HALF_WIDTH := 2.0
const LIMIT := 58
const MAP_EDGE := 120.0
const MASK_SIZE := 480
var cells: Dictionary = {}
var routes: Array[PackedVector2Array] = []

static func point(id: Vector2i) -> Vector2:
	return Vector2(id)*STEP

static func grid_id(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x/STEP),roundi(p.y/STEP))

static func passable(terrain, p: Vector2, sites: Array) -> bool:
	if not terrain.dry_area(p,HALF_WIDTH+0.5): return false
	var h: float=terrain.height_at(p.x,p.y)
	for d in [Vector2(2,0),Vector2(-2,0),Vector2(0,2),Vector2(0,-2)]:
		if absf(terrain.height_at(p.x+d.x,p.y+d.y)-h)>0.85: return false
	for site in sites:
		var area: Rect2=site.area
		if area.grow(HALF_WIDTH+0.1).has_point(p): return false
	return true

func plan(terrain, sites: Array, bridge: Dictionary={}) -> void:
	cells.clear()
	routes.clear()
	if sites.is_empty(): return
	var grid := AStarGrid2D.new()
	grid.region=Rect2i(-LIMIT,-LIMIT,LIMIT*2+1,LIMIT*2+1)
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	for z in range(-LIMIT,LIMIT+1):
		for x in range(-LIMIT,LIMIT+1):
			var id := Vector2i(x,z)
			var p := point(id)
			if not passable(terrain,p,sites):
				grid.set_point_solid(id)
			else:
				var h: float=terrain.height_at(p.x,p.y)
				grid.set_point_weight_scale(id,1.0+maxf(0.0,h)*0.12)
	# Each entrance faces +Z. Join the closest reachable earlier destination;
	# isolated banks may form their own network without crossing water.
	var endpoints: Array[Vector2i]=[]
	var start := Vector2i(0,4)
	if not grid.is_point_solid(start): endpoints.append(start)
	if not bridge.is_empty():
		var left := grid_id(Vector2(bridge.left,bridge.z))
		var right := grid_id(Vector2(bridge.right,bridge.z))
		if grid.region.has_point(left) and grid.region.has_point(right) and not grid.is_point_solid(left) and not grid.is_point_solid(right):
			# Explicit straight span, never let A* turn into the water.
			var crossing := PackedVector2Array()
			for x in range(left.x,right.x+1):
				var id := Vector2i(x,left.y)
				cells[id]=true
				crossing.append(point(id))
			routes.append(crossing)
			if not endpoints.is_empty():
				for bank in [left,right]:
					var approach := grid.get_id_path(start,bank)
					if approach.size()<2: continue
					var route := PackedVector2Array()
					for id in approach:
						cells[id]=true
						route.append(point(id))
					routes.append(route)
					break
			endpoints.append(left)
			endpoints.append(right)
	for site in sites:
		var at: Vector3=site.at
		var entry := grid_id(Vector2(at.x,at.z+8))
		if not grid.region.has_point(entry) or grid.is_point_solid(entry): continue
		var candidates := endpoints.duplicate()
		candidates.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
			var da := a.distance_squared_to(entry)
			var db := b.distance_squared_to(entry)
			if da!=db: return da<db
			return a.x<b.x if a.x!=b.x else a.y<b.y)
		for other in candidates:
			var ids := grid.get_id_path(entry,other)
			if ids.size()<2: continue
			var route := PackedVector2Array()
			for id in ids:
				cells[id]=true
				route.append(point(id))
			routes.append(route)
			break
		endpoints.append(entry)

func near(p: Vector2, clearance: float=0.0) -> bool:
	if cells.is_empty(): return false
	var reach := HALF_WIDTH+maxf(0.0,clearance)+STEP*0.5
	var center := grid_id(p)
	var span := ceili(reach/STEP)+1
	for z in range(-span,span+1):
		for x in range(-span,span+1):
			var id := center+Vector2i(x,z)
			if cells.has(id) and p.distance_squared_to(point(id))<=reach*reach: return true
	return false

static func stamp(image: Image, p: Vector2) -> void:
	var scale := MASK_SIZE/(MAP_EDGE*2.0)
	var center := (p+Vector2.ONE*MAP_EDGE)*scale
	var radius := ceili((HALF_WIDTH+0.45)*scale)
	for y in range(maxi(0,floori(center.y)-radius),mini(MASK_SIZE,ceili(center.y)+radius+1)):
		for x in range(maxi(0,floori(center.x)-radius),mini(MASK_SIZE,ceili(center.x)+radius+1)):
			var distance := (Vector2(x+0.5,y+0.5)-center).length()/scale
			var strength := 1.0-smoothstep(HALF_WIDTH-0.4,HALF_WIDTH+0.35,distance)
			if strength>image.get_pixel(x,y).r: image.set_pixel(x,y,Color(strength,0,0))

func make_mask() -> Image:
	var image := Image.create(MASK_SIZE,MASK_SIZE,false,Image.FORMAT_R8)
	image.fill(Color.BLACK)
	for route in routes:
		for i in range(route.size()-1):
			for step in range(5): stamp(image,route[i].lerp(route[i+1],step/4.0))
	return image
