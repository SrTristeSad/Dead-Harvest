extends RefCounted
## Cosmetic damage overlays. No collision, navigation, health or save state.
## All marks stay on the actual render boards/blocks, not across openings.
const VISUAL=preload("res://game/build_visual.gd")
const CACHE_LIMIT: int=192
static var mesh_cache: Dictionary={}
static var materials: Dictionary={}

static func stage(hp: int,maximum: int) -> int:
	if maximum<=0: return 0
	if hp*3<=maximum: return 2
	if hp*3<=maximum*2: return 1
	return 0

static func supports(kind: int) -> bool:
	return VISUAL.BUILD.is_wall(kind) or kind in [5,6,7,8]

static func surface_material(material: int,tier: int) -> StandardMaterial3D:
	var key: String="%d:%d" % [material,tier]
	if materials.has(key): return materials[key]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=[Color("483020"),Color("44433e"),Color("b5bfc2")][material] if tier==1 else [Color("30231c"),Color("302e2a"),Color("684c39")][material]
	mat.roughness=0.94
	mat.metallic=0.35 if material==2 and tier==1 else 0.0
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials[key]=mat
	return mat

# Add a narrow strip directly over a face of one descriptor box.
static func strip(surface: SurfaceTool,center: Vector3,size: Vector3,a: Vector2,b: Vector2,face: float,width: float) -> void:
	var delta: Vector2=b-a
	if delta.length_squared()<0.000001: return
	var perpendicular:=Vector2(-delta.y,delta.x).normalized()*width*0.5
	var vertices: Array[Vector2]=[a-perpendicular,a+perpendicular,b+perpendicular,a-perpendicular,b+perpendicular,b-perpendicular]
	for vertex in vertices:
		surface.set_normal(Vector3(0,0,face))
		surface.add_vertex(center+Vector3(vertex.x,vertex.y,face*(size.z*0.5+0.003)))

static func mark(surface: SurfaceTool,descriptor: Array,material: int,tier: int,index: int) -> void:
	var center: Vector3=descriptor[0]
	var size: Vector3=descriptor[1]
	var sx: float=minf(size.x*0.32,0.36)
	var sy: float=minf(size.y*0.34,0.32)
	var sign_x: float=-1.0 if index%2==0 else 1.0
	var points: Array[Vector2]=[]
	match material:
		0: # Splintered grain: follow the longest visible plank axis.
			if size.x>=size.y:
				points=[Vector2(-sx,-sy*0.20),Vector2(-sx*0.32,sy*0.18),Vector2(sx*0.20,-sy*0.10),Vector2(sx,sy*0.16)]
			else:
				points=[Vector2(-sx*0.15,sy),Vector2(sx*0.22,sy*0.25),Vector2(-sx*0.18,-sy*0.24),Vector2(sx*0.08,-sy)]
		1: # Angular masonry fractures across the individual block.
			points=[Vector2(-sx,sy),Vector2(-sx*0.12,sy*0.25),Vector2(-sx*0.42,-sy*0.18),Vector2(sx,-sy)]
		_: # Scored paint, then exposed rusty scratches.
			points=[Vector2(-sx,sy*0.80),Vector2(-sx*0.10,sy*0.05),Vector2(sx,-sy*0.80)]
	var width: float=minf(0.018 if tier==1 else 0.026,minf(size.x,size.y)*0.08)
	for face in [-1.0,1.0]:
		for i in range(points.size()-1):
			strip(surface,center,size,points[i]*Vector2(sign_x,1),points[i+1]*Vector2(sign_x,1),face,width)
		if tier==2:
			strip(surface,center,size,Vector2(-sx*0.55,-sy*0.38),Vector2(sx*0.50,sy*0.34),face,width*0.75)

# Only selected descriptors receive marks; combine the two faces into one
# immutable mesh per tier and geometry. Cache size is bounded.
static func mesh_for(key: String,entries: Array,material: int,tier: int) -> ArrayMesh:
	var cache_key: String="%s:%d:%d" % [key,material,tier]
	if mesh_cache.has(cache_key): return mesh_cache[cache_key]
	var eligible: Array=[]
	for entry in entries:
		var size: Vector3=entry[1]
		if size.x>=0.12 and size.y>=0.14 and size.z>0.0 and int(entry[2])!=VISUAL.TRIM: eligible.append(entry)
	if eligible.is_empty():
		for entry in entries:
			var size: Vector3=entry[1]
			if size.x>=0.12 and size.y>=0.14 and size.z>0.0: eligible.append(entry)
	if eligible.is_empty(): return null
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int=mini(eligible.size(),3 if tier==1 else 5)
	for i in range(count):
		var index: int=clampi(floori((float(i)+0.35+0.15*float(tier))*eligible.size()/float(count)),0,eligible.size()-1)
		mark(surface,eligible[index],material,tier,i+tier)
	var mesh: ArrayMesh=surface.commit()
	if mesh_cache.size()>=CACHE_LIMIT: mesh_cache.clear()
	mesh_cache[cache_key]=mesh
	return mesh

static func door_entries(reinforced: bool) -> Array:
	var size: Vector3=VISUAL.BUILD.DOOR_SIZE
	var result: Array=[]
	if reinforced:
		for z in [-0.095,0.095]:
			for y in [-0.49,0.49]:
				result.append([Vector3(0,y,z),Vector3(size.x-0.05,0.94,0.025),VISUAL.WOOD])
	else:
		for i in range(6):
			result.append([Vector3(-size.x*0.5+(float(i)+0.5)*size.x/6.0,0,0),Vector3(size.x/6.0-0.008,size.y,size.z),VISUAL.WOOD])
	return result
