extends RefCounted
## Preview-only snapping and presentation. World.build_error remains authoritative.
const BUILD = preload("res://game/build_layout.gd")
const EDGE_ZONE: float=0.70
const NAMES := ["madeira","ferro","cobre"]
const VALID_COLOR := Color(0.18,0.95,0.70,0.96)
const INVALID_COLOR := Color(1.0,0.28,0.20,0.96)

static func is_edge(kind: int) -> bool:
	return BUILD.is_edge(kind)

static func slab_height(kind: int,level: int) -> int:
	return level+(1 if BUILD.is_roof(kind) else 0)

# When aiming at a slab at the selected level, honor its explicit cell.
# The chosen Q rotation is preserved, including the hinge direction.
# Aiming near the opposite parallel edge chooses its equivalent adjacent cell.
static func snap_on_slab(point: Vector3,kind: int,turn: int,level: int,slab_cell: Vector2i,source_kind: int,source_level: int) -> Vector2i:
	var surface: int=slab_height(source_kind,source_level)
	if (BUILD.is_floor(kind) or BUILD.is_roof(kind)) and slab_height(kind,level)==surface:
		return BUILD.slab_extension(point,slab_cell)
	if is_edge(kind) and level==surface:
		var normal: Vector2i=BUILD.edge(Vector2i.ZERO,turn)
		var offset: Vector3=point-BUILD.center(slab_cell)
		var along: float=Vector2(offset.x,offset.z).dot(Vector2(normal))
		if along<=-BUILD.CELL*0.5+EDGE_ZONE: return slab_cell-normal
		return slab_cell
	if kind in [4,BUILD.STAIRS] and level==surface: return slab_cell
	return BUILD.snap_cell(point,kind,turn)

static func costs(kind: int,material: int=0) -> Dictionary:
	return BUILD.material_costs(kind,material)

static func material_text(kind: int,state: Dictionary,material: int=0) -> String:
	var parts := PackedStringArray()
	var required:=BUILD.payment(costs(kind,material),state)
	var labels := {"wood":"madeira","stone":"pedra","iron":"ferro","copper":"cobre","part_plank":"tábuas"}
	for key in required:
		parts.append("%s %d/%d" % [labels[key],maxi(0,int(state.get(key,0))),int(required[key])])
	return " | ".join(parts)

static func support_text(kind: int,level: int,walls: int,has_slab: bool) -> String:
	if BUILD.is_roof(kind) or (BUILD.is_floor(kind) and level>0):
		return "Apoio: %d/2 paredes próprias" % mini(walls,2)
	if level>0: return "Apoio: piso presente" if has_slab else "Apoio: precisa de piso neste andar"
	return ""

static func preview_text(kind: int,level: int,state: Dictionary,walls: int,has_slab: bool,error: String,material: int=0,creative: bool=false,stability: String="") -> String:
	var lines := PackedStringArray(["%s • %s • andar %d" % [BUILD.display_name(kind,level),BUILD.MATERIAL_NAMES[material],level+1],"Criativo • Sem custo" if creative else material_text(kind,state,material)])
	var support: String=stability if not stability.is_empty() else support_text(kind,level,walls,has_slab)
	if not support.is_empty(): lines.append(support)
	lines.append("Clique para construir" if error.is_empty() else "Não pode construir: "+error)
	lines.append("Direito • Roda    Q • Girar    R • Encaixar    Esc • Sair")
	return "\n".join(lines)

static func rectangle(rect: Rect2,y: float) -> PackedVector3Array:
	var corners: Array[Vector3]=[Vector3(rect.position.x,y,rect.position.y),Vector3(rect.end.x,y,rect.position.y),Vector3(rect.end.x,y,rect.end.y),Vector3(rect.position.x,y,rect.end.y)]
	var lines := PackedVector3Array()
	for i in range(4):
		lines.append(corners[i])
		lines.append(corners[(i+1)%4])
	return lines

# Guide includes a cell outline and the exact footprint. No collision geometry.
static func guide_lines(cell: Vector2i,kind: int,turn: int,level: int) -> PackedVector3Array:
	var center: Vector3=BUILD.center(cell)
	var y: float=float(slab_height(kind,level))*BUILD.HEIGHT+0.22
	var cell_rect := Rect2(Vector2(center.x,center.z)-Vector2.ONE*BUILD.CELL*0.5,Vector2.ONE*BUILD.CELL)
	var result: PackedVector3Array=rectangle(cell_rect,y)
	if kind in [BUILD.TRIANGLE,BUILD.DIAGONAL]:
		var points:=BUILD.triangle_vertices()
		for i in 3: points[i]=center+Vector3.UP*y+points[i].rotated(Vector3.UP,turn*PI/2)
		if kind==BUILD.DIAGONAL: return PackedVector3Array([points[1],points[2],points[2],points[2]+Vector3.UP*2.55,points[1],points[1]+Vector3.UP*2.55,points[1]+Vector3.UP*2.55,points[2]+Vector3.UP*2.55])
		return PackedVector3Array([points[0],points[1],points[1],points[2],points[2],points[0],points[0].lerp(points[1],0.18),points[0].lerp(points[2],0.18)])
	if kind in [BUILD.POST,BUILD.BEAM,BUILD.HALF_WALL]:
		var area:=BUILD.footprint(cell,kind,turn).grow(0.035)
		var top:=level*BUILD.HEIGHT+(BUILD.HEIGHT*0.5 if kind==BUILD.HALF_WALL else BUILD.HEIGHT)
		var bottom:=top-BUILD.BEAM_HEIGHT if kind==BUILD.BEAM else y
		var lower:=rectangle(area,bottom)
		var upper:=rectangle(area,top)
		result.append_array(lower)
		result.append_array(upper)
		for i in range(0,8,2):
			result.append(lower[i])
			result.append(upper[i])
		return result
	if is_edge(kind):
		result.append_array(rectangle(BUILD.footprint(cell,kind,turn).grow(0.05),y+0.015))
		if BUILD.is_door(kind):
			var hinge:=Transform3D(Basis(Vector3.UP,turn*PI/2.0),BUILD.location(cell,kind,turn,level))
			var previous:=Vector3.ZERO
			for i in 13:
				var door:=BUILD.door_transform(i*PI/24.0)
				var end:=hinge*(door*Vector3(BUILD.DOOR_SIZE.x*0.5,0,0))
				end.y=y+0.065
				if i>0: result.append_array(PackedVector3Array([previous,end]))
				previous=end
	else:
		var at: Vector3=BUILD.location(cell,kind,turn,level)
		var direction: Vector3=Vector3.FORWARD.rotated(Vector3.UP,float(turn)*PI/2.0)
		if kind in [4,BUILD.STAIRS]:
			# The arrow sits above the last step and points into the next cell.
			var start:=at+Vector3.UP*(BUILD.HEIGHT+0.32)+direction*1.45
			var end:=start+direction*1.8
			var wing:=direction.cross(Vector3.UP)*0.48
			result.append_array(PackedVector3Array([start,end,end,end-direction*0.55+wing,end,end-direction*0.55-wing]))
			return result
		var tip: Vector3=Vector3(at.x,y+0.015,at.z)+direction*1.45
		var tail: Vector3=Vector3(at.x,y+0.015,at.z)-direction*0.55
		var side: Vector3=direction.cross(Vector3.UP)*0.35
		result.append_array(PackedVector3Array([tail,tip,tip,tip-direction*0.45+side,tip,tip-direction*0.45-side]))
	return result

# Aim at a wall top to choose the supported room on either side.
# Prefer a room with enough supports and an empty ceiling slot.
static func roof_candidates(source_cell: Vector2i,source_turn: int) -> Array[Vector2i]:
	return [source_cell,BUILD.edge(source_cell,source_turn)-source_cell]

static func roof_snap_score(point: Vector3,cell: Vector2i,wall_count: int,occupied: bool) -> float:
	var center: Vector3=BUILD.center(cell)
	var distance: float=Vector2(point.x-center.x,point.z-center.z).length()
	return float(wall_count)*10.0-distance-(100.0 if occupied else 0.0)

# Near a corner both sides are in reach. Do not jump across a room when
# the only available edge is behind the builder.
static func free_edge(world,point: Vector3,cell: Vector2i,level: int,turn: int) -> int:
	var nearest:=BUILD.nearest_edge_turn(point,cell,turn)
	if not is_instance_valid(world.piece_at(BUILD.key(cell,0,nearest,level))): return nearest
	var offset:=point-BUILD.center(cell)
	var next:=1 if offset.x<0 else 3
	var along:=absf(offset.x)
	if nearest%2==1:
		next=0 if offset.z<0 else 2
		along=absf(offset.z)
	if along>BUILD.CELL*0.5-EDGE_ZONE and not is_instance_valid(world.piece_at(BUILD.key(cell,0,next,level))):
		return next
	return nearest

# At a wall end turn the corner on the facing slab first. If there is a
# foundation ahead but no free corner, continue along the same wall.
static func join_wall(world,wall,point: Vector3,origin: Vector3) -> Dictionary:
	var tangent: Vector3=wall.global_transform.basis.x
	var along:=tangent.dot(point-wall.global_position)
	if absf(along)<BUILD.CELL*0.5-EDGE_ZONE: return {}
	var direction:=tangent*signf(along)
	var turn:=BUILD.nearest_edge_turn(direction*BUILD.CELL,Vector2i.ZERO,0)
	var cells:=roof_candidates(wall.cell,wall.turn)
	if origin.distance_squared_to(BUILD.center(cells[1]))<origin.distance_squared_to(BUILD.center(cells[0])):
		cells.reverse()
	for cell in cells:
		if not world.has_owned_slab(cell,"local",wall.level): continue
		if not is_instance_valid(world.piece_at(BUILD.key(cell,0,turn,wall.level))):
			return {"cell":cell,"turn":turn}
	var ahead: Vector2i=wall.cell+BUILD.edge(Vector2i.ZERO,turn)
	if world.has_owned_slab(ahead,"local",wall.level) and not is_instance_valid(world.piece_at(BUILD.key(ahead,0,wall.turn,wall.level))):
		return {"cell":ahead,"turn":wall.turn}
	return {}
