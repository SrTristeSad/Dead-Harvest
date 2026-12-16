extends RefCounted
## Multi-storey modular construction. A cell is 4 m wide, with four shared edges.
const CELL := 4.0
const HEIGHT := 2.8
const LIMIT := 29
const MAX_LEVEL := 5
const LEVEL_STRIDE := 76
const POST := 16
const BEAM := 17
const HALF_WALL := 18
const POST_WIDTH := 0.28
const BEAM_HEIGHT := 0.26
const TRIANGLE := 14
const DIAGONAL := 15
const STAIRS := 13
const WINDOW := 11
const PITCHED_ROOF := 12
const ROOF_RISE: float=1.15
const ROOF_RUN: float=CELL/2.0
const ROOF_THICKNESS: float=0.18
const MATERIAL_NAMES := ["Madeira","Pedra","Metal"]
const MATERIAL_KEYS := ["wood","stone","iron"]
const DOOR := 9
const REINFORCED_DOOR := 10
const WALL_FORMS:=[0,1,DOOR,WINDOW]
const FORM_NAMES:=["Parede","Vão livre","Porta","Janela"]
const DOOR_HINGE := Vector3(-0.83,1.25,0)
const DOOR_SIZE := Vector3(1.64,2.10,0.16)
const MAX_PIECES := 160
const REACH := 9.0
const MAINTENANCE_REACH := 4.5
const EDIT_COST := 2
const HP_PER_WOOD := 25

const NAMES := ["Parede", "Entrada", "Piso", "Teto", "Rampa", "Cerca", "Portão", "Cerca reforçada", "Cerca elétrica", "Parede com porta", "Porta reforçada", "Parede com janela", "Telhado duas águas","Escada","Base triangular","Parede diagonal","Pilar","Viga","Meia parede"]
const COSTS := [8, 10, 6, 8, 10, 4, 12, 10, 10, 14, 18, 10, 12, 10, 4, 12, 4, 4, 4]
const HEALTH := [150, 120, 100, 120, 120, 85, 180, 240, 200, 150, 340, 140, 160, 140, 75, 180, 160, 140, 90]

static func is_door(kind: int) -> bool:
	return kind in [DOOR, REINFORCED_DOOR]

static func iron_cost(kind: int) -> int:
	return 10 if kind==REINFORCED_DOOR else (6 if kind in [7,8] else 0)

static func cost_text(kind: int, material: int=0) -> String:
	var labels := {"wood":"madeira","stone":"pedra","iron":"ferro","copper":"cobre"}
	var parts := PackedStringArray()
	var cost: Dictionary=material_costs(kind,material)
	for key in cost: parts.append("%d %s" % [cost[key],labels[key]])
	return " + ".join(parts)

static func repair_material(kind: int,material: int=0) -> String:
	return "iron" if kind==REINFORCED_DOOR else MATERIAL_KEYS[normalize_material(kind,material)]

static func repair_label(kind: int,material: int=0) -> String:
	return {"wood":"madeira","stone":"pedra","iron":"ferro"}[repair_material(kind,material)]

static func repair_cost(kind: int, hp: int, material: int=0) -> int:
	var hp_per_unit: int=[HP_PER_WOOD,35,50][normalize_material(kind,material)] if kind!=REINFORCED_DOOR else 40
	return ceili(float(maxi(0,max_health(kind,material)-hp))/hp_per_unit)

static func edited_health(old_kind: int, new_kind: int, hp: int, material: int=0) -> int:
	return clampi(floori(float(hp)*max_health(new_kind,material)/max_health(old_kind,material)),1,max_health(new_kind,material))

static func valid(cell: Vector2i, kind: int, turn: int, level: int=0) -> bool:
	return level>=0 and level<=MAX_LEVEL and (kind<5 or kind in [STAIRS,TRIANGLE,DIAGONAL,POST,BEAM,HALF_WALL] or is_wall(kind) or is_roof(kind) or level==0) and absi(cell.x)<=LIMIT and absi(cell.y)<=LIMIT and kind>=0 and kind<NAMES.size() and turn>=0 and turn<4

static func encode(cell: Vector2i) -> int:
	return (cell.x+LIMIT)*(LIMIT*2+1)+cell.y+LIMIT

static func decode(code: int) -> Vector2i:
	var width := LIMIT*2+1
	if code<0 or code>=width*width: return Vector2i(999,999)
	return Vector2i(floori(float(code)/width)-LIMIT,code%width-LIMIT)

static func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x*CELL,0,cell.y*CELL)

static func edge(cell: Vector2i, turn: int) -> Vector2i:
	var directions := [Vector2i(0,-1),Vector2i(-1,0),Vector2i(0,1),Vector2i(1,0)]
	return cell*2+directions[turn]

# Corners share coordinates across all four adjoining cells. Corner 0
# is north-west; the north beam runs between corners 0 and 3.
static func corner(cell: Vector2i,turn: int) -> Vector2i:
	return edge(cell,turn)+edge(Vector2i.ZERO,(turn+1)%4)

static func location(cell: Vector2i, kind: int, turn: int, level: int=0) -> Vector3:
	if kind==POST:
		var vertex:=corner(cell,turn)
		return Vector3(vertex.x*CELL*0.5,level*HEIGHT,vertex.y*CELL*0.5)
	if is_edge(kind):
		var e := edge(cell,turn)
		return Vector3(e.x*CELL/2.0,level*HEIGHT,e.y*CELL/2.0)
	return center(cell)+Vector3.UP*level*HEIGHT

static func key(cell: Vector2i, kind: int, turn: int, level: int=0) -> String:
	if kind==POST:
		var vertex:=corner(cell,turn)
		return "post:%d:%d:%d" % [vertex.x,vertex.y,level]
	if is_edge(kind):
		var e := edge(cell,turn)
		if kind==BEAM: return "beam:%d:%d:%d" % [e.x,e.y,level]
		return "edge:%d:%d:%d" % [e.x,e.y,level]
	if kind==DIAGONAL: return "diagonal:%d:%d:%d" % [cell.x,cell.y,level]
	if is_floor(kind) or is_roof(kind): return "slab:%d:%d:%d" % [cell.x,cell.y,level+(1 if is_roof(kind) else 0)]
	return "ramp:%d:%d:%d" % [cell.x,cell.y,level]

static func is_floor(kind: int) -> bool:
	return kind in [2,TRIANGLE]

# The right angle is in the north-west corner at turn zero. The two
# full-length edges connect to ordinary four-metre walls.
static func solid_edge(turn: int,side: int) -> bool:
	return posmod(side-turn,4)<2

static func triangle_distance(offset: Vector3,turn: int) -> float:
	var local:=offset.rotated(Vector3.UP,-turn*PI/2)
	return (local.x+local.z)/sqrt(2.0)

static func triangle_vertices() -> PackedVector3Array:
	var h:=CELL*0.5-0.01
	return PackedVector3Array([Vector3(-h,0,-h),Vector3(h,0,-h),Vector3(-h,0,h)])

static func is_wall(kind: int) -> bool:
	return kind in [0,1,WINDOW] or is_door(kind)

static func door_transform(angle: float) -> Transform3D:
	var basis := Basis(Vector3.UP,-angle)
	return Transform3D(basis,DOOR_HINGE+basis*Vector3(DOOR_SIZE.x/2.0,0,0))

static func parts(kind: int) -> Array:
	# [local center, box dimensions, slope angle]. One solid box per structural part.
	match kind:
		POST: return [[Vector3.UP*HEIGHT*0.5,Vector3(POST_WIDTH,HEIGHT,POST_WIDTH),0.0]]
		BEAM: return [[Vector3.UP*(HEIGHT-BEAM_HEIGHT*0.5),Vector3(CELL-POST_WIDTH,BEAM_HEIGHT,0.24),0.0]]
		HALF_WALL: return [[Vector3.UP*HEIGHT*0.25,Vector3(3.78,HEIGHT*0.5,0.20),0.0]]
		DIAGONAL: return [[Vector3(0,1.4,0),Vector3(CELL*sqrt(2.0)-0.28,2.8,0.22),0.0]]
		0: return [[Vector3(0,1.4,0),Vector3(3.78,2.8,0.22),0.0]]
		1, DOOR, REINFORCED_DOOR: return [[Vector3(-1.37,1.4,0),Vector3(1.04,2.8,0.22),0.0],[Vector3(1.37,1.4,0),Vector3(1.04,2.8,0.22),0.0],[Vector3(0,2.56,0),Vector3(1.70,0.48,0.22),0.0]]
		WINDOW: return [[Vector3(0,0.48,0),Vector3(3.78,0.96,0.22),0.0],[Vector3(0,2.53,0),Vector3(3.78,0.54,0.22),0.0],[Vector3(-1.36,1.61,0),Vector3(1.06,1.30,0.22),0.0],[Vector3(1.36,1.61,0),Vector3(1.06,1.30,0.22),0.0]]
		2: return [[Vector3(0,0.09,0),Vector3(3.98,0.18,3.98),0.0]]
		3: return [[Vector3(0,2.89,0),Vector3(3.98,0.18,3.98),0.0]]
		PITCHED_ROOF: return pitched_parts()
		STAIRS: return [[Vector3(0,1.47,0),Vector3(2.1,0.18,sqrt(CELL*CELL+HEIGHT*HEIGHT)),atan2(HEIGHT,CELL)]]
		4: return [[Vector3(0,1.506,0),Vector3(3.65,0.18,sqrt(CELL*CELL+HEIGHT*HEIGHT)),atan2(HEIGHT,CELL)]]
		5: return [[Vector3(0,0.85,0),Vector3(3.78,1.7,0.16),0.0]]
		6: return [[Vector3(-1.78,2.25,0),Vector3(0.24,4.5,0.3),0.0],[Vector3(1.78,2.25,0),Vector3(0.24,4.5,0.3),0.0],[Vector3(0,1.05,0),Vector3(3.3,2.1,0.24),0.0]]
		7, 8: return [[Vector3(0,1.1,0),Vector3(3.78,2.2,0.35),0.0]]
	return []

static func footprint(cell: Vector2i, kind: int, turn: int) -> Rect2:
	var p := location(cell,kind,turn)
	var size := Vector2(3.98,3.98)
	if kind==POST: size=Vector2.ONE*POST_WIDTH
	elif kind==BEAM: size=Vector2(CELL-POST_WIDTH,0.24) if turn%2==0 else Vector2(0.24,CELL-POST_WIDTH)
	elif is_wall(kind) or kind in [5,HALF_WALL]: size=Vector2(3.78,0.22) if turn%2==0 else Vector2(0.22,3.78)
	elif is_edge(kind) and kind>=6: size=Vector2(3.8,0.35) if turn%2==0 else Vector2(0.35,3.8)
	elif kind==STAIRS: size=Vector2(2.1,4.0) if turn%2==0 else Vector2(4.0,2.1)
	elif kind==PITCHED_ROOF: size=Vector2.ONE*4.12
	return Rect2(Vector2(p.x,p.z)-size/2.0,size)

# Project onto the selected construction surface, including the roof's upper slab.
static func aim_point(origin: Vector3, forward: Vector3, kind: int, level: int=0) -> Vector3:
	var flat := Vector3(forward.x,0,forward.z).normalized()
	if flat.length_squared()<0.01:
		return origin
	var distance := 5.5
	var surface_y := float(level+(1 if is_roof(kind) else 0))*HEIGHT
	if absf(forward.y)>0.08:
		var t := (surface_y-origin.y)/forward.y
		if t>0.0: distance=clampf(t*Vector2(forward.x,forward.z).length(),0.0,7.0)
	return origin+flat*distance

# Round relative to the selected edge, not the center of its cell. Q still
# controls orientation (including the side of the hinge and ramp direction).
static func snap_cell(point: Vector3, kind: int, turn: int) -> Vector2i:
	var offset := location(Vector2i.ZERO,kind,turn)
	return Vector2i(roundi((point.x-offset.x)/CELL),roundi((point.z-offset.z)/CELL))

# A hit close to the edge of an existing slab extends it in that direction.
# Center hits remain on the occupied cell; never skip silently to another slot.
static func slab_extension(point: Vector3, cell: Vector2i) -> Vector2i:
	var local := point-center(cell)
	if maxf(absf(local.x),absf(local.z))<CELL/2.0-0.45: return cell
	if absf(local.x)>=absf(local.z): return cell+Vector2i(1 if local.x>=0.0 else -1,0)
	return cell+Vector2i(0,1 if local.z>=0.0 else -1)

static func aim_cell(origin: Vector3, forward: Vector3, level: int=0) -> Vector2i:
	return snap_cell(aim_point(origin,forward,2,level),2,0)

# Preserve legacy piece IDs and costs. Alternative materials apply to house
# pieces only; special defensive fences and reinforced gates keep their recipes.
static func supports_material(kind: int) -> bool:
	return kind in [0,1,2,3,4,DOOR,WINDOW,PITCHED_ROOF,STAIRS,TRIANGLE,DIAGONAL,POST,BEAM,HALF_WALL]

static func normalize_material(kind: int,material: int) -> int:
	return clampi(material,0,2) if supports_material(kind) else 0

static func material_costs(kind: int,material: int=0) -> Dictionary:
	if kind<0 or kind>=COSTS.size(): return {}
	material=normalize_material(kind,material)
	var base: int=COSTS[kind]
	if material==1: return {"stone":ceili(base*1.5),"wood":4 if kind==DOOR else 2}
	if material==2: return {"iron":base,"wood":2}
	var result: Dictionary={"wood":base}
	if iron_cost(kind)>0: result.iron=iron_cost(kind)
	if kind==8: result.copper=4
	return result

static func max_health(kind: int,material: int=0) -> int:
	return roundi(float(HEALTH[kind])*[1.0,1.6,2.0][normalize_material(kind,material)])

static func nearest_edge_turn(point: Vector3,cell: Vector2i,fallback: int) -> int:
	var offset: Vector3=point-center(cell)
	if maxf(absf(offset.x),absf(offset.z))<CELL*0.22: return fallback
	if absf(offset.x)>absf(offset.z): return 3 if offset.x>0.0 else 1
	return 2 if offset.z>0.0 else 0

static func is_roof(kind: int) -> bool:
	return kind in [3,PITCHED_ROOF]

static func is_edge(kind: int) -> bool:
	return is_wall(kind) or kind in [5,6,7,8,BEAM,HALF_WALL]

# Two joined slopes. Their collision meets at the ridge and at the eaves.
# Exact module length prevents coplanar overlap at ridge extensions.
static func pitched_parts() -> Array:
	var angle: float=atan2(ROOF_RISE,ROOF_RUN)
	var slope: float=Vector2(ROOF_RUN,ROOF_RISE).length()
	var parts_list: Array=[]
	for side in [-1.0,1.0]:
		parts_list.append([Vector3(0,HEIGHT+ROOF_RISE*0.5,side*ROOF_RUN*0.5),Vector3(CELL,ROOF_THICKNESS,slope),side*angle])
	return parts_list

# A triangular prism at each gable end. Local positions are shared by the
# render mesh and convex collision, not oversized invisible rectangular walls.
static func gable_points(side: float) -> PackedVector3Array:
	var x: float=side*(CELL*0.5-0.11)
	var inner: float=0.095
	return PackedVector3Array([
		Vector3(x-inner,HEIGHT,-ROOF_RUN),Vector3(x-inner,HEIGHT,ROOF_RUN),Vector3(x-inner,HEIGHT+ROOF_RISE,0),
		Vector3(x+inner,HEIGHT,-ROOF_RUN),Vector3(x+inner,HEIGHT,ROOF_RUN),Vector3(x+inner,HEIGHT+ROOF_RISE,0)])

# Recover at most half the original recipe, reduced by the condition.
# A destroyed or heavily damaged piece cannot generate free materials.
static func dismantle_yield(kind: int,material: int,hp: int) -> Dictionary:
	var result: Dictionary={}
	var fraction: float=clampf(float(hp)/float(max_health(kind,material)),0.0,1.0)*0.5
	var cost: Dictionary=material_costs(kind,material)
	for key in cost:
		var amount: int=floori(float(cost[key])*fraction)
		if amount>0: result[key]=amount
	return result

static func resource_text(items: Dictionary) -> String:
	var labels: Dictionary={"gear":"engrenagem","plate":"placa","wire":"fio","wood":"madeira","stone":"pedra","iron":"ferro","copper":"cobre","cloth":"tecido","glass":"vidro","steel":"aço","hide":"couro","part_plank":"tábua" if items.get("part_plank")==1 else "tábuas"}
	var parts := PackedStringArray()
	for key in items:
		if int(items[key])>0: parts.append("%d %s" % [items[key],labels.get(key,key)])
	return " + ".join(parts) if not parts.is_empty() else "nenhum material"

static func material_health(kind: int,old_material: int,new_material: int,hp: int) -> int:
	var ratio: float=clampf(float(hp)/float(max_health(kind,old_material)),0.0,1.0)
	return clampi(floori(ratio*max_health(kind,new_material)),1,max_health(kind,new_material))

static func display_name(kind: int,level: int) -> String:
	if kind==2 and level==0: return "Fundação"
	if kind==TRIANGLE and level>0: return "Piso triangular"
	return NAMES[kind]

# Costs are still denominated in raw wood. Use already prepared boards first.
# Remaining pairs are cut on placement without an intermediate inventory slot.
static func payment(cost: Dictionary,pack: Dictionary) -> Dictionary:
	var bill:=cost.duplicate()
	var used:=mini(int(pack.get("part_plank",0)),floori(float(cost.get("wood",0))/2.0))
	if used>0:
		bill.part_plank=used
		bill.wood-=2*used
		if bill.wood==0: bill.erase("wood")
	return bill

static func affords(bill: Dictionary,pack: Dictionary) -> bool:
	for key in bill:
		if int(pack.get(key,0))<int(bill[key]): return false
	return true

# Reuse the current frame, charging only the missing resources with a
# minimum assembly cost. No refund when choosing a cheaper form.
static func reshape_cost(kind: int,target: int,material: int) -> Dictionary:
	var before:=material_costs(kind,material)
	var after:=material_costs(target,material)
	var cost: Dictionary={}
	for key in after:
		var delta:=int(after[key])-int(before.get(key,0))
		if delta>0: cost[key]=delta
	var main: String=MATERIAL_KEYS[material]
	cost[main]=maxi(EDIT_COST,int(cost.get(main,0)))
	return cost
