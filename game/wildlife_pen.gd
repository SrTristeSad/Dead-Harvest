extends RefCounted
## Ground-floor enclosures are derived from real construction, never a magic zone.
const BUILD = preload("res://game/build_layout.gd")
const MAX_CELLS := 32
const NEIGHBORS := [Vector2i(0,-1),Vector2i(-1,0),Vector2i(0,1),Vector2i(1,0)]
var edges: Dictionary={}
var cache: Dictionary={}

static func cell_at(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x/BUILD.CELL),roundi(point.z/BUILD.CELL))

static func closed_edge(kind: int, open: bool, moving: bool=false) -> bool:
	if kind in [0,5,7,8]: return true
	if kind==6 or BUILD.is_door(kind): return not open and not moving
	return false

func update(pieces: Array) -> void:
	var next: Dictionary={}
	for piece in pieces:
		if not is_instance_valid(piece) or piece.is_queued_for_deletion(): continue
		if piece.level!=0 or piece.preview or piece.hp<=0 or piece.builder_id!="local": continue
		if closed_edge(int(piece.kind),bool(piece.gate_open),bool(piece.door_moving)):
			next[BUILD.edge(piece.cell,piece.turn)]=int(piece.kind)
	if next!=edges:
		edges=next
		cache.clear()

func region(start: Vector2i) -> Dictionary:
	if cache.has(start): return cache[start]
	if edges.is_empty() or absi(start.x)>BUILD.LIMIT or absi(start.y)>BUILD.LIMIT: return {}
	var visited: Dictionary={start:true}
	var queue: Array[Vector2i]=[start]
	var head: int=0
	var has_fence: bool=false
	var enclosed: bool=true
	while head<queue.size():
		var cell: Vector2i=queue[head]
		head+=1
		for turn in range(4):
			var edge: Vector2i=BUILD.edge(cell,turn)
			if edges.has(edge):
				if int(edges[edge]) in [5,6,7,8]: has_fence=true
				continue
			var other: Vector2i=cell+NEIGHBORS[turn]
			if visited.has(other): continue
			if absi(other.x)>BUILD.LIMIT or absi(other.y)>BUILD.LIMIT or visited.size()>=MAX_CELLS:
				enclosed=false
				break
			visited[other]=true
			queue.append(other)
		if not enclosed: break
	var result: Dictionary=visited if enclosed and has_fence else {}
	# Every visited cell is connected, so open regions share the negative result.
	for cell in visited: cache[cell]=result
	return result
