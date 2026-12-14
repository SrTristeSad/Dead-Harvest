extends RefCounted
## Deterministic, non-solid freshwater bed decoration. Independent from
## gameplay RNG, fishing, resource distribution and the persistent world.
const TERRAIN = preload("res://game/terrain.gd")
const ART = preload("res://game/vegetation_visuals.gd")
const SHADER = preload("res://game/aquatic_cover.gdshader")
const KINDS := ["ribbon","pondweed","pebbles"]
const CHUNK := 24.0
const SPACING := 2.0
const LIMIT := 36
const RANGE := [18.0,32.0,48.0]
const DENSITY := [0.30,0.70,1.0]
const MAX_HEIGHT := {"ribbon":0.85,"pondweed":0.78,"pebbles":0.26}
const RADIUS := {"ribbon":0.52,"pondweed":0.48,"pebbles":0.53}

static func footprint_depth(terrain,point: Vector2,radius: float) -> Vector2:
	var depth: float=terrain.water_depth(point.x,point.y)
	var lowest: float=depth
	var highest: float=depth
	for i in range(8):
		var p: Vector2=point+Vector2.from_angle(TAU*float(i)/8.0)*radius
		var sample: float=terrain.water_depth(p.x,p.y)
		lowest=minf(lowest,sample)
		highest=maxf(highest,sample)
	return Vector2(lowest,highest)

static func samples(terrain,seed_value: int,rect: Rect2) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value ^ (roundi(rect.position.x)*73856093) ^ (roundi(rect.position.y)*19349663) ^ 371527
	var out: Dictionary={"ribbon":[],"pondweed":[],"pebbles":[]}
	for z in range(floori(rect.size.y/SPACING)):
		for x in range(floori(rect.size.x/SPACING)):
			var point: Vector2=rect.position+Vector2(float(x)*SPACING+1.0,float(z)*SPACING+1.0)
			point+=Vector2(rng.randf_range(-0.35,0.35),rng.randf_range(-0.35,0.35))
			var depth: float=terrain.water_depth(point.x,point.y)
			if depth<0.30: continue
			var river: bool=terrain.river_influence(point)>0.5
			var patch: float=0.5+0.5*sin(point.x*0.53+sin(point.y*0.27)*2.0)
			var plant_chance: float=lerpf(0.30,0.75,patch)*(0.65 if river else 1.0)
			var kind: String="pebbles"
			if depth>0.58 and depth<3.6 and rng.randf()<plant_chance:
				kind="ribbon" if river or rng.randf()<0.42 else "pondweed"
			elif rng.randf()>0.62: continue
			var size: float=rng.randf_range(0.65,1.22)
			# Keep leaves and animated tips below the surface. Small scale
			# variation also permits plants in shallower protected pockets.
			size=minf(size,(depth-0.12)/float(MAX_HEIGHT[kind]))
			if size<0.48: continue
			var extent: float=float(RADIUS[kind])*size+(0.13 if kind!="pebbles" else 0.0)
			var envelope: Vector2=footprint_depth(terrain,point,extent)
			if envelope.x<0.07 or envelope.y-envelope.x>(0.24 if kind=="pebbles" else 0.65): continue
			var y: float=terrain.height_at(point.x,point.y)-0.025
			if kind=="pebbles": y=TERRAIN.WATER_Y-envelope.y-0.015
			if y+float(MAX_HEIGHT[kind])*size>TERRAIN.WATER_Y-0.09: continue
			var tint: Color=Color(0.78,0.90,0.76).lerp(Color(1.0,0.96,0.83),rng.randf()) if kind!="pebbles" else Color(0.74,0.80,0.79).lerp(Color.WHITE,rng.randf())
			out[kind].append({"position":Vector3(point.x,y,point.y),"scale":size,"yaw":rng.randf_range(0.0,TAU),"tint":tint})
	# Shuffle each bounded batch so low quality keeps decoration distributed.
	for kind in KINDS:
		var entries: Array=out[kind]
		for i in range(entries.size()-1,0,-1):
			var j: int=rng.randi_range(0,i)
			var item: Dictionary=entries[i]
			entries[i]=entries[j]
			entries[j]=item
		if entries.size()>LIMIT: entries.resize(LIMIT)
	return out

static func plan(terrain,seed_value: int) -> Array:
	var result: Array=[]
	# The natural height grid extends to +/-122; keep a small boundary margin.
	for z in range(-120,120,int(CHUNK)):
		for x in range(-120,120,int(CHUNK)):
			var rect:=Rect2(float(x),float(z),CHUNK,CHUNK)
			var groups: Dictionary=samples(terrain,seed_value,rect)
			if groups.ribbon.is_empty() and groups.pondweed.is_empty() and groups.pebbles.is_empty(): continue
			result.append({"rect":rect,"groups":groups})
	return result

static func ribbon(st: SurfaceTool,art,angle: float,height: float,reach: float,width: float,tint: Color) -> void:
	var forward:=Vector3(cos(angle),0,sin(angle))
	var side:=Vector3(-forward.z,0,forward.x)
	for i in range(5):
		var t0: float=float(i)/5.0
		var t1: float=float(i+1)/5.0
		var a: Vector3=forward*(0.025+reach*t0*t0)+Vector3.UP*height*t0
		var b: Vector3=forward*(0.025+reach*t1*t1)+Vector3.UP*height*t1
		var w0: float=width*lerpf(0.42,1.0,sin(t0*PI))*(1.0-t0*0.70)
		var w1: float=width*lerpf(0.42,1.0,sin(t1*PI))*(1.0-t1*0.96)
		art.face(st,a-side*w0,a+side*w0,b-side*w1,tint.lightened(t0*0.13))
		art.face(st,a+side*w0,b+side*w1,b-side*w1,tint.lightened(t0*0.17))

static func make_mesh(kind: String) -> ArrayMesh:
	var art=ART.new()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind=="ribbon":
		for i in range(8):
			ribbon(st,art,TAU*float(i)/8.0,0.51+0.095*float(i%4),0.19+0.05*float(i%3),0.035+0.008*float(i%2),Color("316746").lerp(Color("688f4c"),float(i%4)/4.0))
	elif kind=="pondweed":
		for i in range(4):
			var angle: float=TAU*float(i)/4.0
			var dir:=Vector3(cos(angle),0,sin(angle))
			var height: float=0.53+float(i%3)*0.075
			var end: Vector3=dir*0.13+Vector3.UP*height
			art.limb(st,Vector3.ZERO,end,0.013,i,Color("416c45"))
			for j in range(1,5):
				var t: float=float(j)/5.0
				var base: Vector3=end*t
				var theta: float=angle+float(j)*2.36
				var d:=Vector3(cos(theta),0,sin(theta))
				var right:=Vector3(-d.z,0,d.x)
				var reach: float=0.12+0.035*sin(t*PI)
				var mid: Vector3=base+d*reach*0.55+Vector3.UP*0.025
				var tip: Vector3=base+d*reach+Vector3.UP*0.055
				var vein: Vector3=mid+Vector3.UP*0.012
				var tint: Color=Color("3e7950").lerp(Color("7e9c58"),t*0.7)
				art.face(st,base,mid-right*0.047,vein,tint.darkened(0.1))
				art.face(st,base,vein,mid+right*0.047,tint)
				art.face(st,mid-right*0.047,tip,vein,tint)
				art.face(st,vein,tip,mid+right*0.047,tint.lightened(0.08))
	else:
		# A single mesh contains four distinct small rounded/faceted stones.
		for i in range(4):
			var angle: float=TAU*float(i)/4.0+0.32
			var center:=Vector3(cos(angle)*0.23,-0.015,sin(angle)*0.23)
			var radius: float=0.14+0.021*float(i%3)
			var tint: Color=[Color("777b71"),Color("9a9180"),Color("616d69"),Color("7e8275")][i]
			art.form(st,center,center+Vector3.UP*(0.14+0.035*float(i%3)),[0.0,0.35,0.76,1.0],[radius*0.62,radius,radius*0.85,radius*0.36],7,i+37,tint,0.12,0.84)
	return st.commit()

static func populate(parent: Node3D,terrain,seed_value: int) -> int:
	var plant:=ShaderMaterial.new()
	plant.shader=SHADER
	plant.set_shader_parameter("river_side",float(terrain.river_side))
	plant.set_shader_parameter("river_phase",float(terrain.river_phase))
	parent.set_meta("plant_material",plant)
	var stone:=ShaderMaterial.new()
	stone.shader=SHADER
	stone.set_shader_parameter("motion_enabled",false)
	stone.set_shader_parameter("bed_roughness",0.86)
	parent.set_meta("stone_material",stone)
	var meshes: Dictionary={}
	for kind in KINDS: meshes[kind]=make_mesh(kind)
	var total: int=0
	for region in plan(terrain,seed_value):
		var rect: Rect2=region.rect
		var center: Vector2=rect.get_center()
		var origin:=Vector3(center.x,0,center.y)
		for kind in KINDS:
			var items: Array=region.groups[kind]
			if items.is_empty(): continue
			var multi:=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.use_colors=true
			multi.mesh=meshes[kind]
			multi.instance_count=items.size()
			for i in range(items.size()):
				var item: Dictionary=items[i]
				var basis:=Basis(Vector3.UP,float(item.yaw)).scaled(Vector3.ONE*float(item.scale))
				multi.set_instance_transform(i,Transform3D(basis,item.position-origin))
				multi.set_instance_color(i,item.tint)
			multi.custom_aabb=AABB(Vector3(-14,-7,-14),Vector3(28,8,28))
			var batch:=MultiMeshInstance3D.new()
			batch.name="Bed_%s_%d" % [kind,total]
			batch.multimesh=multi
			batch.material_override=stone if kind=="pebbles" else plant
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.visibility_range_end=RANGE[2]
			batch.visibility_range_end_margin=4.0
			parent.add_child(batch)
			batch.position=origin
			total+=items.size()
	return total

static func apply_quality(parent: Node3D,quality: int) -> void:
	if not is_instance_valid(parent): return
	var q: int=clampi(quality,0,2)
	for child in parent.get_children():
		if child is MultiMeshInstance3D and child.multimesh!=null:
			child.visibility_range_end=RANGE[q]
			child.multimesh.visible_instance_count=ceili(child.multimesh.instance_count*float(DENSITY[q]))
	var plant: ShaderMaterial=parent.get_meta("plant_material",null)
	if is_instance_valid(plant): plant.set_shader_parameter("motion_enabled",q>0)

static func apply_weather(parent: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(parent): return
	var plant: ShaderMaterial=parent.get_meta("plant_material",null)
	if not is_instance_valid(plant): return
	plant.set_shader_parameter("wind_direction",state.wind_direction)
	plant.set_shader_parameter("wind_strength",state.wind_strength)
