extends RefCounted
## Cosmetic only: independent RNG, no colliders, no gameplay state.
const WIND_SHADER = preload("res://game/ground_cover.gdshader")
const HABITAT = preload("res://game/landscape_habitat.gd")
const REED_LIMIT := 48
const KINDS := ["grass", "flower", "fern"]
const BUDGET := {"forest":Vector3i(490,10,95),"grove":Vector3i(550,20,74),"meadow":Vector3i(650,30,38)}
const RANGE := 60.0
const OLD_BUDGET := {"forest":Vector3i(120,8,24),"grove":Vector3i(150,14,14),"meadow":Vector3i(190,24,6)}

static func samples(seed_value: int, lot: Dictionary, terrain, clear: Callable, habitat: Image=null) -> Dictionary:
	var rect: Rect2=lot.rect
	var rng := RandomNumberGenerator.new()
	# Separate stream so decoration cannot change layout.rng or gameplay RNG.
	rng.seed=seed_value ^ (int(rect.position.x+120)*73856093) ^ (int(rect.position.y+120)*19349663) ^ 280071
	var budget: Vector3i=BUDGET.get(lot.kind, BUDGET.meadow)
	var out: Dictionary={"grass":[],"flower":[],"fern":[]}
	for k in range(KINDS.size()):
		var kind: String=KINDS[k]
		var accepted: Array=out[kind]
		var center := rect.get_center()
		for attempt in range(budget[k]*3):
			if accepted.size()>=budget[k]: break
			# A new patch centre every five candidates gives natural clusters.
			if attempt%5==0:
				center=Vector2(rng.randf_range(rect.position.x+2,rect.end.x-2),rng.randf_range(rect.position.y+2,rect.end.y-2))
			var point := center+Vector2(rng.randf_range(-3.1,3.1),rng.randf_range(-3.1,3.1))
			if not rect.grow(-0.5).has_point(point): continue
			if point.length()<7.0: continue
			if not terrain.dry_area(point,0.35): continue
			var p: Vector3=terrain.grounded(Vector3(point.x,0.0,point.y))
			if not clear.call(p,0.45): continue
			var size := rng.randf_range(0.75,1.75) if kind=="grass" else rng.randf_range(0.65,1.55)
			if kind!="flower" and near_shore(point,terrain): size*=1.32
			var angle := rng.randf_range(0.0,TAU)
			var tint := Color.WHITE
			if kind=="flower": tint=Color(1.0,rng.randf_range(0.78,1.0),rng.randf_range(0.78,1.0))
			else:
				var dryness: float=rng.randf()
				tint=Color(0.68,0.91,0.65).lerp(Color(1.0,0.84,0.57),smoothstep(0.58,1.0,dryness))
				# Keep the cosmetic sampling stream aligned with earlier versions.
				rng.randf()
				rng.randf()
			if habitat!=null:
				var influence: Color=HABITAT.sample(habitat,point)
				if kind=="grass":
					size*=lerpf(1.0,0.68,influence.r)*lerpf(1.0,1.12,influence.g)
					tint=tint.lerp(Color(0.54,0.79,0.48),influence.r*0.65)
				elif kind=="fern":
					size*=lerpf(0.85,1.30,influence.r)
					tint=tint.lerp(Color(0.60,0.91,0.68),influence.g*0.65)
				else:
					size*=lerpf(1.0,0.72,influence.r)
			accepted.append({"position":p,"scale":size,"yaw":angle,"tint":tint})
	if habitat!=null: out["reed"]=shore_samples(seed_value,lot,terrain,clear,habitat)
	return out

static func shore_samples(seed_value: int,lot: Dictionary,terrain,clear: Callable,habitat: Image) -> Array:
	var rect: Rect2=lot.rect
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value ^ (int(rect.position.x+120)*83492791) ^ (int(rect.position.y+120)*297121507) ^ 801167
	var candidates: Array=[]
	# Jittered two-meter lattice prevents clumps of overlapping reed tufts.
	for z in range(ceili(rect.size.y/2.0)):
		for x in range(ceili(rect.size.x/2.0)):
			var point: Vector2=rect.position+Vector2(float(x)*2.0+1.0,float(z)*2.0+1.0)+Vector2(rng.randf_range(-0.6,0.6),rng.randf_range(-0.6,0.6))
			if not rect.grow(-0.4).has_point(point) or point.length()<7.0: continue
			if HABITAT.sample(habitat,point).g<0.13: continue
			if not terrain.dry_area(point,0.35) or not near_shore(point,terrain): continue
			var at: Vector3=terrain.grounded(Vector3(point.x,0.0,point.y))
			if not clear.call(at,0.5): continue
			candidates.append({"position":at,"scale":rng.randf_range(0.75,1.25),"yaw":rng.randf_range(0.0,TAU),"tint":Color(0.72,0.91,0.65).lerp(Color(0.95,0.90,0.69),rng.randf()*0.65)})
	# Independent RNG shuffle distributes the budget along the entire shoreline.
	for i in range(candidates.size()-1,0,-1):
		var j: int=rng.randi_range(0,i)
		var item: Dictionary=candidates[i]
		candidates[i]=candidates[j]
		candidates[j]=item
	if candidates.size()>REED_LIMIT: candidates.resize(REED_LIMIT)
	return candidates

static func near_shore(point: Vector2,terrain) -> bool:
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var sample: Vector2=point+direction*2.8
		if terrain.water_depth(sample.x,sample.y)>0.02: return true
	return false

static func triangle(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3, tint: Color) -> void:
	# Both faces are drawn; upward normals blend with the natural ground lighting.
	for p in [a,b,c]:
		st.set_normal(Vector3.UP)
		st.set_color(tint)
		st.add_vertex(p)

static func leaf(st: SurfaceTool, angle: float, height: float, width: float, reach: float, tint: Color) -> void:
	var forward := Vector3(sin(angle),0,cos(angle))
	var right := Vector3(cos(angle),0,-sin(angle))
	var root := forward*0.025
	var mid := forward*reach*0.38+Vector3.UP*height*0.58
	var tip := forward*reach+Vector3.UP*height
	var a := root-right*width*0.22
	var b := root+right*width*0.22
	var c := mid-right*width
	var d := mid+right*width
	triangle(st,a,b,c,tint.darkened(0.18))
	triangle(st,b,d,c,tint)
	triangle(st,c,d,tip,tint.lightened(0.12))

static func fern_frond(st: SurfaceTool,angle: float,height: float,reach: float,tint: Color) -> void:
	var forward:=Vector3(sin(angle),0,cos(angle))
	var right:=Vector3(cos(angle),0,-sin(angle))
	# Central rib and paired leaflets produce a recognizable fern silhouette.
	leaf(st,angle,height,0.022,reach,tint.darkened(0.1))
	for i in range(1,4):
		var t: float=float(i)/4.0
		var root: Vector3=forward*reach*t+Vector3.UP*height*sin(t*PI*0.5)
		var width: float=0.16*sin(t*PI)
		for side in [-1.0,1.0]:
			var tip: Vector3=root+right*width*float(side)+forward*0.09+Vector3.UP*0.025
			triangle(st,root-forward*0.06,root+forward*0.055,tip,tint.lightened(0.04*float(i)))

static func make_mesh(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind=="grass":
		for i in range(8):
			leaf(st,TAU*i/8.0,0.32+0.12*(i%3),0.032+0.009*(i%2),0.20+0.055*(i%3),Color("63883f").lerp(Color("95a653"),float(i%3)/4.0))
	elif kind=="reed":
		for i in range(9):
			leaf(st,TAU*i/9.0,0.55+0.11*float(i%3),0.028,0.20+0.04*float(i%2),Color("567e3c"))
		# Tall seed heads amongst narrow leaves, visible from both sides.
		for i in range(4):
			var angle: float=TAU*float(i)/4.0
			var direction:=Vector3(cos(angle),0.0,sin(angle))
			var side:=Vector3(-direction.z,0.0,direction.x)*0.035
			var base: Vector3=direction*0.12
			var top: Vector3=base+Vector3.UP*(0.92+0.08*float(i%2))
			triangle(st,base-side*0.18,base+side*0.18,top,Color("788f47"))
			var low: Vector3=top-Vector3.UP*0.19
			triangle(st,low-side,low+side,top-side*0.65,Color("85623b"))
			triangle(st,low+side,top+side*0.65,top-side*0.65,Color("9c7546"))
	elif kind=="fern":
		for i in range(7):
			fern_frond(st,TAU*i/7.0,0.38+0.10*(i%3),0.48+0.065*(i%3),Color("3f8045").lerp(Color("71934a"),float(i%3)/4.0))
	else:
		leaf(st,0.0,0.24,0.025,0.11,Color("659447"))
		leaf(st,PI,0.23,0.025,0.12,Color("659447"))
		for angle in [0.0,PI/2.0]:
			leaf(st,angle,0.41,0.012,0.012,Color("698b46"))
		var center := Vector3(0,0.43,0)
		for i in range(5):
			var direction := Vector3(sin(TAU*i/5.0),0,cos(TAU*i/5.0))
			var side := Vector3(direction.z,0,-direction.x)
			triangle(st,center,center+direction*0.095+side*0.04,center+direction*0.095-side*0.04,Color("f4dc8b"))
	return st.commit()

static func populate(parent: Node3D, lots: Array, seed_value: int, terrain, clear: Callable, habitat: Image=null) -> int:
	var material := ShaderMaterial.new()
	material.shader=WIND_SHADER
	parent.set_meta("wind_material",material)
	var kinds: Array=KINDS.duplicate()
	if habitat!=null: kinds.append("reed")
	var meshes: Dictionary={}
	for kind in kinds: meshes[kind]=make_mesh(kind)
	var total := 0
	for lot in lots:
		var rect: Rect2=lot.rect
		var origin := Vector3(rect.get_center().x,0,rect.get_center().y)
		var groups := samples(seed_value,lot,terrain,clear,habitat)
		for kind in kinds:
			var items: Array=groups[kind]
			if items.is_empty(): continue
			var multi := MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.use_colors=true
			multi.mesh=meshes[kind]
			multi.instance_count=items.size()
			for i in range(items.size()):
				var item: Dictionary=items[i]
				var basis := Basis(Vector3.UP,item.yaw).scaled(Vector3.ONE*float(item.scale))
				multi.set_instance_transform(i,Transform3D(basis,item.position-origin))
				multi.set_instance_color(i,item.tint)
			var half := rect.size*0.5
			multi.custom_aabb=AABB(Vector3(-half.x-2,-2,-half.y-2),Vector3(rect.size.x+4,20,rect.size.y+4))
			var batch := MultiMeshInstance3D.new()
			batch.name="Cover_%s_%d" % [kind,total]
			batch.multimesh=multi
			batch.material_override=material
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.visibility_range_end=RANGE
			batch.visibility_range_end_margin=8.0
			batch.extra_cull_margin=0.3
			parent.add_child(batch)
			batch.position=origin
			# Retain immutable source samples for local construction clearing.
			batch.set_meta("cover_source",items)
			batch.set_meta("cover_available",items.size())
			batch.set_meta("cover_area",rect.grow(3.0))
			total+=items.size()
	return total
