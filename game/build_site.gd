extends RefCounted
## Construction height is independent of storey number. Grid vertices match
## Terrain.height_at, including the diagonal intersections at metre intervals.
const B=preload("res://game/build_layout.gd")
const FRAME=preload("res://game/build_frame.gd")
const STABILITY=preload("res://game/build_stability.gd")
const MAX_DROP:=1.60
const MAX_INTRUSION:=0.075

static func terrain_range(terrain,cell: Vector2i,triangle: bool=false,turn: int=0) -> Vector2:
	var limits:=Vector2(INF,-INF)
	var center:=B.center(cell)
	var step:=1 if triangle else 2
	for x in range(-2,3,step):
		for z in range(-2,3,step):
			if triangle and B.triangle_distance(Vector3(x,0,z),turn)>0.001: continue
			var y: float=terrain.height_at(center.x+x,center.z+z)
			limits.x=minf(limits.x,y)
			limits.y=maxf(limits.y,y)
	return limits

static func covers(slab,side: int) -> bool:
	if not is_instance_valid(slab) or not B.is_floor(slab.kind): return false
	return slab.kind!=B.TRIANGLE or B.solid_edge(slab.turn,side)

static func profile(world,cell: Vector2i,kind: int,turn: int,level: int,owner: String,cottage: bool=false) -> Dictionary:
	if kind==B.POST: return FRAME.post_site(world,cell,turn,level,owner)
	if kind==B.BEAM: return FRAME.beam_site(world,cell,turn,level,owner)
	var ground=world.piece_at(B.key(cell,2,0))
	var placing:=B.is_floor(kind) and level==0
	var triangle: bool=kind==B.TRIANGLE if placing else (is_instance_valid(ground) and ground.kind==B.TRIANGLE)
	var orientation: int=ground.turn if triangle and not placing else turn
	var limits:=terrain_range(world.terrain,cell,triangle,orientation)
	var base:=maxf(0.0,limits.y)
	var error:=""
	var fixed:=false
	if is_instance_valid(ground):
		base=ground.base_y
		fixed=true
	# A balcony above a slope follows the adjacent deck, not the hill.
	if not fixed and level>0:
		var under=world.piece_at(B.key(cell,2,0,level))
		if is_instance_valid(under) and under.kind in [2,3] and under.builder_id==owner:
			base=under.base_y
			fixed=true
	if not fixed and (kind==3 or (kind==2 and level>0)):
		var storey:=level if kind==3 else level-1
		for side in 4:
			var anchor:=STABILITY.anchor(world,cell,side,owner,storey)
			if not is_instance_valid(anchor): continue
			if fixed and absf(base-anchor.base_y)>0.005:
				error="Os pisos vizinhos estão em alturas diferentes"
				break
			base=anchor.base_y
			fixed=true
		if fixed and limits.y>base+(storey+1)*B.HEIGHT-0.1:
			error="Terreno acima do piso"
	# Only a shared, solid edge can transfer elevation. Reject a join between
	# two different heights instead of silently inserting a step.
	if placing or cottage or B.is_wall(kind) or kind==B.HALF_WALL:
		for side in 4:
			if (B.is_wall(kind) or kind==B.HALF_WALL) and not cottage and side!=turn: continue
			if triangle and not B.solid_edge(orientation,side): continue
			var adjacent:=B.edge(cell,side)-cell
			var neighbor=world.piece_at(B.key(adjacent,2,0))
			if not covers(neighbor,(side+2)%4) or neighbor.builder_id!=owner: continue
			if fixed and absf(base-neighbor.base_y)>0.005:
				error="As fundações vizinhas têm alturas diferentes"
				break
			base=neighbor.base_y
			fixed=true
	var raised:=limits.y>0.04 or limits.x< -0.04 or (fixed and absf(base)>0.001)
	if not fixed and not raised: base=0.0
	if placing or cottage:
		if limits.y>base+MAX_INTRUSION: error="Terreno acima do piso. Comece pela parte mais alta"
		elif base-limits.x>MAX_DROP: error="Desnível maior que 1,60 m"
		if placing:
			if triangle and (is_instance_valid(world.piece_at(B.key(cell,4,0))) or is_instance_valid(world.piece_at(B.key(cell,2,0,1)))):
				error="Já existe uma escada, rampa ou cobertura neste módulo"
			for side in 4:
				if triangle and not B.solid_edge(orientation,side): continue
				var wall=world.piece_at(B.key(cell,0,side))
				if is_instance_valid(wall) and absf(wall.base_y-base)>0.005:
					error="A parede existente está em outra altura"
					break
	if B.is_floor(kind) or kind==3:
		for index in 4:
			if triangle and index==(orientation+2)%4: continue
			var post=world.piece_at(B.key(cell,B.POST,index,level+1 if kind==3 else level))
			if is_instance_valid(post) and absf(post.base_y-base)>0.005:
				error="O pilar existente está em outra altura"
				break
	if not placing and not cottage and not fixed and raised:
		error="Coloque uma fundação primeiro"
	elif kind in [5,6,7,8] and raised:
		error="Defesa apenas em solo plano"
	if (B.is_wall(kind) or kind==B.HALF_WALL) and level==0 and fixed and not cottage:
		var neighbor=world.piece_at(B.key(B.edge(cell,turn)-cell,2,0))
		if not covers(ground,turn) and not covers(neighbor,(turn+2)%4):
			error="Use a parede diagonal na borda do triângulo"
	if triangle and not placing and not cottage and (kind in [2,3,4,B.STAIRS,B.PITCHED_ROOF] or (kind==B.TRIANGLE and turn!=orientation)):
		error="Selecione o piso triangular no andar de cima"
	if kind==B.TRIANGLE and level>0 and not triangle:
		error="Precisa de uma base triangular abaixo"
	return {"base":base,"depth":maxf(0,base-limits.x) if placing else 0.0,"error":error}

static func floor_at(world,at: Vector3) -> int:
	var cell:=B.snap_cell(at,2,0)
	var slab=world.piece_at(B.key(cell,2,0))
	if not is_instance_valid(slab):
		for level in range(B.MAX_LEVEL,0,-1):
			var platform=world.piece_at(B.key(cell,2,0,level))
			if is_instance_valid(platform) and platform.kind in [2,3] and at.y>=platform.base_y+level*B.HEIGHT:
				return level
	var y: float=slab.base_y if is_instance_valid(slab) else world.terrain.height_at(at.x,at.z)
	return clampi(floori((at.y-y)/B.HEIGHT),0,B.MAX_LEVEL)

# Match the adjacent ridge when possible, otherwise join at the eaves.
static func roof_turn(world,cell: Vector2i,level: int,base: float,fallback: int) -> int:
	var result:=fallback
	for side in 4:
		var adjacent:=B.edge(cell,side)-cell
		var roof=world.piece_at(B.key(adjacent,B.PITCHED_ROOF,0,level))
		if not is_instance_valid(roof) or roof.kind!=B.PITCHED_ROOF or absf(roof.base_y-base)>0.005: continue
		result=roof.turn
		if side%2!=result%2: break
	return result
