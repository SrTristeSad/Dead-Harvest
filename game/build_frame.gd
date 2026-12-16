extends RefCounted
## A post is a shared vertex. A beam spans one edge at ceiling height.
## Half walls use the wall slot below a beam, never the beam's support slot.
const B=preload("res://game/build_layout.gd")

static func post_site(world,cell: Vector2i,turn: int,level: int,owner: String,excluded: Node3D=null) -> Dictionary:
	var vertex:=B.corner(cell,turn)
	var at:=B.location(cell,B.POST,turn)
	var height: float=world.terrain.height_at(at.x,at.z)
	var result:={"base":0.0,"depth":0.0,"error":""}
	var found:=false
	var missing_corner:=false
	for index in 4:
		var candidate: Vector2i=(vertex-B.corner(Vector2i.ZERO,index))/2
		var slab=world.piece_at(B.key(candidate,2,0,level),excluded)
		if not is_instance_valid(slab) or slab.kind not in [2,3,B.TRIANGLE]: continue
		if slab.kind==B.TRIANGLE and index==(slab.turn+2)%4:
			if candidate==cell: missing_corner=true
			continue
		if slab.builder_id!=owner:
			result.error="Este piso não é seu"
			return result
		if found and absf(result.base-slab.base_y)>0.005:
			result.error="Os pisos deste canto estão em alturas diferentes"
			return result
		result.base=slab.base_y
		found=true
	if not found:
		if missing_corner: result.error="Escolha um dos três cantos do triângulo"
		elif level>0: result.error="Coloque o pilar no canto de um piso seu"
		elif absf(height)>0.04: result.error="Nivele o terreno com uma fundação antes do pilar"
	return result

static func post_count(world,cell: Vector2i,turn: int,level: int,owner: String,base: float,excluded: Node3D=null) -> int:
	var count:=0
	for index in [turn,(turn+3)%4]:
		var post=world.piece_at(B.key(cell,B.POST,index,level),excluded)
		if not is_instance_valid(post) or post.builder_id!=owner: continue
		if base==INF: base=post.base_y
		if absf(post.base_y-base)<0.005: count+=1
	return count

static func beam_site(world,cell: Vector2i,turn: int,level: int,owner: String) -> Dictionary:
	var result:={"base":0.0,"depth":0.0,"error":""}
	for index in [turn,(turn+3)%4]:
		var post=world.piece_at(B.key(cell,B.POST,index,level))
		if is_instance_valid(post):
			result.base=post.base_y
			break
	var wall=world.piece_at(B.key(cell,0,turn,level))
	if is_instance_valid(wall) and wall.kind!=B.HALF_WALL:
		result.error="A borda já está ocupada. Use uma borda livre ou uma meia parede"
	elif is_instance_valid(wall) and (wall.builder_id!=owner or absf(wall.base_y-result.base)>0.005):
		result.error="Meia parede incompatível com esta viga"
	return result

static func nearest_corner(point: Vector3,slab) -> int:
	var best:=0
	var distance:=INF
	for i in 4:
		if slab.kind==B.TRIANGLE and i==(slab.turn+2)%4: continue
		var score:=point.distance_squared_to(B.location(slab.cell,B.POST,i))
		if score<distance:
			distance=score
			best=i
	return best

# Aiming at a post chooses a free span with a matching second post.
# At a junction, prefer the direction of the hit relative to the post.
static func beam_from_post(world,post,point: Vector3) -> Dictionary:
	var best: Dictionary={}
	var score:=-INF
	for i in 4:
		var cell: Vector2i=post.cell
		var side: int=(post.turn+i%2)%4
		if i>=2:
			var across: int=(post.turn+1-i%2)%4
			cell=B.edge(cell,across)-cell
		if is_instance_valid(world.piece_at(B.key(cell,B.BEAM,side,post.level))): continue
		var edge=world.piece_at(B.key(cell,0,side,post.level))
		if is_instance_valid(edge) and edge.kind!=B.HALF_WALL: continue
		if post_count(world,cell,side,post.level,"local",post.base_y)!=2: continue
		var toward: Vector3=B.location(cell,B.BEAM,side,post.level)-post.position
		toward.y=0.0
		var weight: float=toward.dot(point-post.position)
		if weight>score:
			best={"cell":cell,"turn":side}
			score=weight
	return best
