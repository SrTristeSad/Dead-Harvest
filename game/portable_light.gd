extends RefCounted
## Physical handheld flashlight, separate from the legacy emergency light.
## Recipes use the same transactional inventory/drop rules as other items.
const CARRY = preload("res://game/carry_slots.gd")
const ART = preload("res://game/furniture_art.gd")
const ID := "hand_lantern"
const COST := {"iron":4,"copper":2,"hide":1}
const REACH := 36.0
const ANGLE := 20.0
const ENERGY := 2.8

static func ready(pack: Dictionary,held: String,blocked: bool=false) -> bool:
	return not blocked and pack.get("alive",false) and held==ID and CARRY.selected_stack_kind(pack)==ID

static func craft(pack: Dictionary,bench: bool,drop: Callable=Callable()) -> String:
	if not pack.get("alive",false): return "Jogador indisponível"
	if not bench: return "Requer bancada de trabalho"
	var changes: Dictionary={}
	for key in COST: changes[key]=-int(COST[key])
	var trial: Dictionary=pack.duplicate(true)
	if not CARRY.try_change(trial,changes): return "Materiais insuficientes"
	if CARRY.space_for(trial,ID)>0:
		changes[ID]=1
		if not CARRY.try_change(pack,changes): return "Fabricação indisponível"
		return "Lanterna fabricada | inventário"
	if not drop.is_valid() or not bool(drop.call({ID:1})): return "Sem espaço no inventário ou no chão"
	CARRY.try_change(pack,changes)
	return "Lanterna fabricada | no chão"

# Find the wide end of the original prop. This permits consistent orientation
# independent of whether the FBX was authored along X, Y or Z.
static func facing(record: Dictionary) -> Basis:
	var size: Vector3=record.size
	var raw: Vector3=size/float(record.fit)
	var center: Vector3=Vector3(record.origin)+Vector3.UP*raw.y*0.5
	var axis: int=size.max_axis_index()
	var positive: float=0.0
	var negative: float=0.0
	for entry in record.meshes:
		var mesh: Mesh=entry.mesh
		var pose: Transform3D=entry.pose
		for i in range(mesh.get_surface_count()):
			var arrays: Array=mesh.surface_get_arrays(i)
			if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array: continue
			for vertex in arrays[Mesh.ARRAY_VERTEX]:
				var p: Vector3=pose*Vector3(vertex)-center
				var radius: float=sqrt(maxf(0.0,p.length_squared()-p[axis]*p[axis]))
				if p[axis]>raw[axis]*0.30: positive=maxf(positive,radius)
				elif p[axis]<-raw[axis]*0.30: negative=maxf(negative,radius)
	var forward:=Vector3.ZERO
	forward[axis]=1.0 if positive>=negative else -1.0
	var up: Vector3=Vector3.FORWARD if axis==1 else Vector3.UP
	var right: Vector3=forward.cross(up).normalized()
	up=right.cross(forward).normalized()
	return Basis(right,up,-forward).transposed()

static func attach(parent: Node3D,center: Vector3=Vector3(0,-0.055,-0.045)) -> bool:
	var record: Dictionary=ART.original_record(ID)
	if record.is_empty(): return false
	var fit: float=float(record.fit)
	var size: Vector3=record.size
	var raw_center: Vector3=Vector3(record.origin)+Vector3.UP*size.y/(2.0*fit)
	var align: Basis=facing(record)
	var frame:=Transform3D(align.scaled(Vector3.ONE*fit),center-align*(raw_center*fit))
	for entry in record.meshes:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=entry.mesh
		parent.add_child(mesh)
		mesh.transform=frame*entry.pose
		for i in range(entry.materials.size()):
			if entry.materials[i]!=null: mesh.set_surface_override_material(i,entry.materials[i])
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.set_meta("source_model",ART.ORIGINALS[ID])
	return true
