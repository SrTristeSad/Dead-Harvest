extends RefCounted
## Preview-only snapping and presentation. World.build_error remains authoritative.
const BUILD = preload("res://game/build_layout.gd")
const EDGE_ZONE: float=0.70
const NAMES := ["madeira","ferro","cobre"]
const VALID_COLOR := Color(0.18,0.95,0.70,0.96)
const INVALID_COLOR := Color(1.0,0.28,0.20,0.96)

static func is_edge(kind: int) -> bool:
	return kind in [0,1] or kind>=5

static func slab_height(kind: int,level: int) -> int:
	return level+(1 if kind==3 else 0)

# When aiming at a slab at the selected level, honor its explicit cell.
# The chosen Q rotation is preserved, including the hinge direction.
# Aiming near the opposite parallel edge chooses its equivalent adjacent cell.
static func snap_on_slab(point: Vector3,kind: int,turn: int,level: int,slab_cell: Vector2i,source_kind: int,source_level: int) -> Vector2i:
	var surface: int=slab_height(source_kind,source_level)
	if kind in [2,3] and slab_height(kind,level)==surface:
		return BUILD.slab_extension(point,slab_cell)
	if is_edge(kind) and level==surface:
		var normal: Vector2i=BUILD.edge(Vector2i.ZERO,turn)
		var offset: Vector3=point-BUILD.center(slab_cell)
		var along: float=Vector2(offset.x,offset.z).dot(Vector2(normal))
		if along<=-BUILD.CELL*0.5+EDGE_ZONE: return slab_cell-normal
		return slab_cell
	if kind==4 and level==surface: return slab_cell
	return BUILD.snap_cell(point,kind,turn)

static func costs(kind: int) -> Dictionary:
	var result: Dictionary={"wood":BUILD.COSTS[kind]}
	var iron: int=BUILD.iron_cost(kind)
	if iron>0: result.iron=iron
	if kind==8: result.copper=4
	return result

static func material_text(kind: int,state: Dictionary) -> String:
	var parts := PackedStringArray()
	var required: Dictionary=costs(kind)
	for i in range(3):
		var key: String=["wood","iron","copper"][i]
		if not required.has(key): continue
		parts.append("%s %d/%d" % [NAMES[i],maxi(0,int(state.get(key,0))),int(required[key])])
	return " | ".join(parts)

static func support_text(kind: int,level: int,walls: int,has_slab: bool) -> String:
	if kind==3 or (kind==2 and level>0):
		return "Apoio: %d/2 paredes próprias" % mini(walls,2)
	if level>0: return "Apoio: piso presente" if has_slab else "Apoio: precisa de piso neste andar"
	return ""

static func preview_text(kind: int,level: int,state: Dictionary,walls: int,has_slab: bool,error: String) -> String:
	var lines := PackedStringArray(["%s • andar %d" % [BUILD.NAMES[kind],level+1],material_text(kind,state)])
	var support: String=support_text(kind,level,walls,has_slab)
	if not support.is_empty(): lines.append(support)
	lines.append("Clique para construir" if error.is_empty() else "Não pode construir: "+error)
	lines.append("V/Shift+V peça • Q girar • Z/X andar • B sair")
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
	if is_edge(kind):
		result.append_array(rectangle(BUILD.footprint(cell,kind,turn).grow(0.05),y+0.015))
	else:
		var at: Vector3=BUILD.location(cell,kind,turn,level)
		var direction: Vector3=Vector3.FORWARD.rotated(Vector3.UP,float(turn)*PI/2.0)
		var tip: Vector3=Vector3(at.x,y+0.015,at.z)+direction*1.45
		var tail: Vector3=Vector3(at.x,y+0.015,at.z)-direction*0.55
		var side: Vector3=direction.cross(Vector3.UP)*0.35
		result.append_array(PackedVector3Array([tail,tip,tip,tip-direction*0.45+side,tip,tip-direction*0.45-side]))
	return result
