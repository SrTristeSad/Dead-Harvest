extends RefCounted
## Reuses the original static weapon props from the licensed character scene.
## The source geometry is already baked into an oblique grip-space frame.
## Only meshes/materials are retained; character rigs are not duplicated.
const SOURCE := "res://assets/characters/Characters_Sam.gltf"
const PROPS := {"pistol":"Pistol","rifle":"Rifle","heavy":"SMG","legendary":"Shotgun"}
const LENGTHS := {"pistol":0.42,"rifle":0.87,"heavy":0.58,"legendary":0.78}
# Shared frame measured from the original planar mesh surfaces. Source +forward
# becomes camera -Z, the narrow side becomes X, and the top becomes +Y.
const SOURCE_RIGHT := Vector3(0.03852,-0.90832,0.41650)
const SOURCE_UP := Vector3(-0.49722,0.34413,0.79646)
var cache: Dictionary={}
var inspected: bool=false

static func alignment() -> Basis:
	var right: Vector3=SOURCE_RIGHT.normalized()
	var forward: Vector3=SOURCE_UP.cross(right).normalized()
	var up: Vector3=right.cross(forward).normalized()
	return Basis(right,up,-forward).transposed()

static func aligned_bounds(mesh: Mesh) -> AABB:
	var frame: Basis=alignment()
	var result:=AABB()
	var found: bool=false
	for index in range(mesh.get_surface_count()):
		var arrays: Array=mesh.surface_get_arrays(index)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array: continue
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			var at: Vector3=frame*vertex
			if not found:
				result=AABB(at,Vector3.ZERO)
				found=true
			else: result=result.expand(at)
	return result

func inspect() -> void:
	if inspected: return
	inspected=true
	if not ResourceLoader.exists(SOURCE): return
	var scene: PackedScene=load(SOURCE) as PackedScene
	if scene==null: return
	var root: Node=scene.instantiate()
	for key in PROPS:
		var prop: Node=root.find_child(str(PROPS[key]),true,false)
		if not prop is MeshInstance3D: continue
		var source: MeshInstance3D=prop
		if source.mesh==null or source.skin!=null: continue
		var bounds: AABB=aligned_bounds(source.mesh)
		if not bounds.size.is_finite() or bounds.size.z<=bounds.size.y or bounds.size.y<=bounds.size.x or bounds.size.z<0.1: continue
		var materials: Array[Material]=[]
		for i in range(source.mesh.get_surface_count()): materials.append(source.get_active_material(i))
		cache[key]={"mesh":source.mesh,"materials":materials,"bounds":bounds}
	root.free()

func attach(parent: Node3D,key: String,at: Vector3,length: float=0.0) -> Node3D:
	inspect()
	if not cache.has(key): return null
	var record: Dictionary=cache[key]
	var bounds: AABB=record.bounds
	var factor: float=(length if length>0.0 else float(LENGTHS[key]))/bounds.size.z
	var center: Vector3=bounds.get_center()
	var offset:=Vector3(-center.x,-bounds.position.y,-center.z)*factor
	var pivot:=Node3D.new()
	pivot.name="OriginalWeaponArt"
	parent.add_child(pivot)
	pivot.position=at
	var display:=MeshInstance3D.new()
	display.mesh=record.mesh
	for i in range(record.materials.size()):
		if record.materials[i]!=null: display.set_surface_override_material(i,record.materials[i])
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(display)
	display.transform=Transform3D(alignment().scaled(Vector3.ONE*factor),offset)
	pivot.set_meta("source_prop",PROPS[key])
	pivot.set_meta("model_size",bounds.size*factor)
	pivot.set_meta("model_scale",factor)
	# Original mesh origin is the authored grip space, retained independently
	# from the centered/grounded display pivot.
	pivot.set_meta("grip_anchor",offset)
	return pivot
