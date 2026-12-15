extends RefCounted
## Deterministic abandoned-room dressing. Marks sit above the existing floor.
## One combined render mesh per interior; no collision, loot or new save data.
const LIMIT: int=7
const FLOOR_Y: float=0.087
const PROFILES: Dictionary={
	0:["oil","scuff","oil","paper","scuff","dust","paper"],
	1:["paper","dust","scuff","paper","dust","scuff","paper"],
	2:["paper","dust","paper","scuff","dust","paper","scuff"],
	3:["paper","paper","dust","scuff","paper","dust","scuff"],
	8:["paper","scuff","dust","paper","scuff","paper","dust"],
	9:["dust","paper","scuff","paper","dust","scuff","paper"],
	10:["paper","dust","scuff","dust","paper","scuff","paper"],
	11:["oil","oil","scuff","paper","oil","dust","scuff"],
	12:["paper","paper","scuff","paper","dust","paper","scuff"]
}
const MATERIALS: Dictionary={
	"oil":Color("494943"),
	"scuff":Color("756b5b"),
	"dust":Color("989080"),
	"paper":Color("bdb395")
}

static func room(site_id: int) -> Rect2:
	if site_id in [9,10]: return Rect2(-3.85,-3.55,7.7,7.1)
	if site_id in [11,12]: return Rect2(-4.0,-3.70,8.0,7.4)
	return Rect2(-2.75,-2.35,5.5,4.7)

static func reserved(site_id: int,items: Array[Dictionary],caches: Array[Dictionary]) -> Array[Rect2]:
	var blocked: Array[Rect2]=[]
	for item in items:
		var at: Vector3=item.at
		var size: Vector3=item.size
		blocked.append(Rect2(Vector2(at.x-size.x*0.5,at.z-size.z*0.5),Vector2(size.x,size.z)).grow(0.12))
	for cache in caches:
		var at: Vector3=cache.at
		blocked.append(Rect2(at.x-0.45,at.z-0.45,0.90,0.90))
	# Entrance and door sweep, including the open pump aisle.
	var bounds: Rect2=room(site_id)
	blocked.append(Rect2(-1.45,bounds.end.y-1.25,2.9,1.25))
	if site_id in [9,10]:
		# Interior wall, wardrobe shell and its swing.
		blocked.append(Rect2(-3.85,-0.17,2.85,0.34))
		blocked.append(Rect2(1.0,-0.17,2.85,0.34))
		blocked.append(Rect2(-0.10,-3.70,1.90,2.0))
	if site_id==11:
		for side in [-1.0,1.0]: blocked.append(Rect2(side*2.45-0.67,0.23,1.34,2.04))
	return blocked

static func plan(site_id: int,layout: int,seed_value: int,items: Array[Dictionary],caches: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if not PROFILES.has(site_id) or items.is_empty(): return result
	if layout<6 or (site_id in [9,10] and layout<7) or (site_id in [11,12] and layout<8): return result
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value ^ (site_id*15731+48271)
	var bounds: Rect2=room(site_id)
	var blocked: Array[Rect2]=reserved(site_id,items,caches)
	for kind in PROFILES[site_id]:
		var radius: float=rng.randf_range(0.22,0.36) if kind!="oil" else rng.randf_range(0.30,0.44)
		for attempt in range(96):
			var at:=Vector2(rng.randf_range(bounds.position.x,bounds.end.x),rng.randf_range(bounds.position.y,bounds.end.y))
			var rect:=Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.0)
			if not bounds.encloses(rect): continue
			var clear: bool=true
			for other in blocked:
				if other.intersects(rect):
					clear=false
					break
			if not clear: continue
			result.append({"kind":kind,"at":at,"radius":radius,"angle":rng.randf_range(0.0,TAU),"variation":rng.randf_range(0.0,1.0)})
			blocked.append(rect.grow(0.04))
			break
	return result

static func point(surface: SurfaceTool,p: Vector2,height: float,tint: Color) -> void:
	surface.set_color(tint)
	surface.set_normal(Vector3.UP)
	surface.add_vertex(Vector3(p.x,height,p.y))

static func triangle(surface: SurfaceTool,a: Vector2,b: Vector2,c: Vector2,height: float,tint: Color) -> void:
	point(surface,a,height,tint)
	point(surface,b,height,tint)
	point(surface,c,height,tint)

static func quad(surface: SurfaceTool,center: Vector2,size: Vector2,angle: float,height: float,tint: Color) -> void:
	var corners: Array[Vector2]=[]
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		corners.append(center+(corner*size*0.5).rotated(angle))
	triangle(surface,corners[0],corners[1],corners[2],height,tint)
	triangle(surface,corners[0],corners[2],corners[3],height,tint)

static func stamp(surface: SurfaceTool,mark: Dictionary) -> void:
	var at: Vector2=mark.at
	var radius: float=mark.radius
	var angle: float=mark.angle
	var variation: float=mark.variation
	var tint: Color=MATERIALS[mark.kind].lerp(Color("6b6458"),variation*0.16)
	match mark.kind:
		"paper":
			quad(surface,at,Vector2(radius*1.15,radius*0.85),angle,FLOOR_Y,tint)
			for i in range(3):
				var offset:=Vector2(0,(-0.22+float(i)*0.19)*radius).rotated(angle)
				quad(surface,at+offset,Vector2(radius*(0.66-0.10*float(i)),0.012),angle,FLOOR_Y+0.002,Color("776e58"))
		"scuff":
			for i in range(3):
				var offset:=Vector2(0,(-0.32+float(i)*0.32)*radius).rotated(angle)
				quad(surface,at+offset,Vector2(radius*(1.55-float(i)*0.24),radius*0.10),angle+float(i)*0.08,FLOOR_Y,tint)
		_:
			# Irregular flattened stains and dusty worn areas.
			var edges: Array[Vector2]=[]
			for i in range(10):
				var theta: float=angle+TAU*float(i)/10.0
				var scale: float=radius*(0.72+0.20*sin(float(i)*2.3+variation*TAU))
				edges.append(at+Vector2(cos(theta),sin(theta))*scale)
			for i in range(edges.size()):
				triangle(surface,at,edges[i],edges[(i+1)%edges.size()],FLOOR_Y,tint)

static func mesh_for(marks: Array[Dictionary]) -> ArrayMesh:
	if marks.is_empty(): return null
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mark in marks: stamp(surface,mark)
	return surface.commit()

static func attach(parent: Node3D,marks: Array[Dictionary]) -> MeshInstance3D:
	var mesh: ArrayMesh=mesh_for(marks)
	if mesh==null: return null
	var art:=MeshInstance3D.new()
	art.name="AbandonmentTraces"
	art.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=0.96
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	art.material_override=material
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.set_meta("trace_count",marks.size())
	parent.add_child(art)
	return art
