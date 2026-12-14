extends RefCounted
## Bounded shared mesh catalogue. Visual variation never changes resource placement.
const VARIANTS := 3
const SHRUB_VARIANTS := 4
var meshes: Dictionary = {}
var shared_material: StandardMaterial3D
var shared_wind_material: ShaderMaterial

func wind_material() -> ShaderMaterial:
	if shared_wind_material==null:
		shared_wind_material=ShaderMaterial.new()
		shared_wind_material.shader=preload("res://game/tree_wind.gdshader")
	return shared_wind_material

func material() -> StandardMaterial3D:
	if shared_material==null:
		shared_material=StandardMaterial3D.new()
		shared_material.vertex_color_use_as_albedo=true
		shared_material.roughness=0.94
	return shared_material

func face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	# Godot uses clockwise front faces.
	var normal: Vector3=(c-a).cross(b-a)
	if normal.length_squared()<0.00000001: return
	normal=normal.normalized()
	for p in [a,b,c]:
		st.set_normal(normal)
		st.set_color(tint)
		st.add_vertex(p)

func form(st: SurfaceTool,base: Vector3,tip: Vector3,levels: Array,radii: Array,sides: int,seed_value: int,tint: Color,jitter: float=0.15,aspect: float=1.0) -> void:
	var axis: Vector3=(tip-base).normalized()
	var reference: Vector3=Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD))<0.9 else Vector3.RIGHT
	var right: Vector3=axis.cross(reference).normalized()
	var forward: Vector3=right.cross(axis).normalized()
	var rings: Array[PackedVector3Array]=[]
	for j in range(levels.size()):
		var ring:=PackedVector3Array()
		var center: Vector3=base.lerp(tip,float(levels[j]))
		for i in range(sides):
			var angle: float=TAU*float(i)/float(sides)+float(seed_value%13)*0.19+float(j%2)*0.12
			var uneven: float=1.0+jitter*sin(float(i*11+j*7+seed_value)*1.7)
			var radius: float=float(radii[j])*uneven
			ring.append(center+(right*cos(angle)+forward*sin(angle)*aspect)*radius)
		rings.append(ring)
	for j in range(rings.size()-1):
		for i in range(sides):
			var next: int=(i+1)%sides
			var color: Color=tint.lightened(0.06*float(posmod(i+j+seed_value,4)))
			if j==0: color=color.darkened(0.12)
			face(st,rings[j][i],rings[j][next],rings[j+1][i],color)
			face(st,rings[j+1][i],rings[j][next],rings[j+1][next],color)
	for i in range(sides):
		var next: int=(i+1)%sides
		face(st,base,rings[0][next],rings[0][i],tint.darkened(0.18))
		face(st,tip,rings.back()[i],rings.back()[next],tint.lightened(0.06))

func limb(st: SurfaceTool,a: Vector3,b: Vector3,radius: float,seed_value: int,bark: Color) -> void:
	form(st,a,b,[0.0,0.55,1.0],[radius,radius*0.68,radius*0.25],6,seed_value,bark,0.07)

func leaf_mass(st: SurfaceTool,center: Vector3,radius: float,height: float,seed_value: int,tint: Color,aspect: float=1.0) -> void:
	form(st,center-Vector3.UP*height*0.5,center+Vector3.UP*height*0.5,
		[0.0,0.25,0.55,0.82,1.0],[radius*0.22,radius*0.86,radius,radius*0.63,radius*0.06],7,seed_value,tint,0.19,aspect)

func tree(pine: bool,variant: int) -> ArrayMesh:
	variant=posmod(variant,VARIANTS)
	var key: String=("pine_" if pine else "broadleaf_")+str(variant)
	if meshes.has(key): return meshes[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark: Color=[Color("79563b"),Color("6c5745"),Color("8b6748")][variant]
	var tint: Color=[Color("426f47"),Color("5a8042"),Color("3f775c")][variant]
	var lean: Vector3=[Vector3(0.02,0,0.02),Vector3(-0.055,0,0.025),Vector3(0.045,0,-0.055)][variant]
	var fork: Vector3=Vector3.UP*0.56+lean*0.45
	# Tapered main trunk and exposed buttress roots.
	form(st,Vector3.ZERO,fork,[0.0,0.14,0.55,1.0],[0.064,0.050,0.036,0.025],7,variant,bark,0.08)
	limb(st,fork,Vector3.UP*(0.96 if pine else 0.83)+lean,0.028,variant+9,bark)
	for i in range(4):
		var angle: float=TAU*float(i)/4.0+float(variant)*0.42
		var direction:=Vector3(cos(angle),0,sin(angle))
		limb(st,direction*0.15+Vector3.UP*0.012,direction*0.025+Vector3.UP*0.14,0.020,i+variant,bark.darkened(0.08))
	if pine:
		# Staggered irregular bough skirts; not three identical perfect cones.
		var tiers: int=4 if variant!=1 else 3
		for i in range(tiers):
			var t: float=float(i)/float(tiers-1)
			var y: float=lerpf(0.33,0.75,t)
			var radius: float=lerpf(0.28,0.105,t)*(1.0+0.06*float(variant-1))
			var center: Vector3=lean*lerpf(0.35,0.9,t)+Vector3.UP*y
			form(st,center-Vector3.UP*0.08,center+Vector3.UP*0.25,
				[0.0,0.16,0.43,0.76,1.0],[radius*0.63,radius,radius*0.76,radius*0.35,0.004],8,variant*17+i*13,tint.lightened(t*0.12),0.20,0.91+0.06*float(variant))
			for b in range(3):
				var angle: float=TAU*float(b)/3.0+float(i)*0.9+float(variant)
				var direction:=Vector3(cos(angle),0,sin(angle))
				limb(st,center+Vector3.UP*0.02,center+direction*radius*0.72-Vector3.UP*0.045,0.012,variant+i+b,bark)
	else:
		# Unequal lobes on actual branches, with a distinct silhouette per variant.
		var count: int=4+variant
		for i in range(count):
			var angle: float=TAU*float(i)/float(count)+float(variant)*0.77
			var reach: float=0.17+0.045*float(posmod(i+variant,3))
			var center: Vector3=lean+Vector3(cos(angle)*reach,0.69+0.065*float(posmod(i*2+variant,3)),sin(angle)*reach)
			var radius: float=0.155+0.018*float(posmod(i+variant,3))
			limb(st,fork-Vector3.UP*0.08,center-Vector3.UP*0.05,0.022,variant*11+i,bark)
			leaf_mass(st,center,radius,0.30+0.035*float(i%2),variant*19+i*7,tint.lightened(0.06*float(i%3)),0.85+0.10*float(variant))
		leaf_mass(st,Vector3.UP*0.82+lean,0.20,0.37,variant*23+5,tint.lightened(0.07),0.9)
	var mesh: ArrayMesh=st.commit()
	mesh.surface_set_material(0,material())
	meshes[key]=mesh
	return mesh

func shrub(variant: int) -> ArrayMesh:
	variant=posmod(variant,SHRUB_VARIANTS)
	var key: String="shrub_"+str(variant)
	if meshes.has(key): return meshes[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint: Color=[Color("4f7139"),Color("5f8447"),Color("48745b"),Color("747f40")][variant]
	var count: int=4+variant%2
	for i in range(count):
		var angle: float=TAU*float(i)/float(count)+float(variant)*0.5
		var center:=Vector3(cos(angle)*0.48,0.47+0.09*float(i%2),sin(angle)*0.48)
		limb(st,Vector3.ZERO,center,0.045,variant+i,Color("735b3b"))
		leaf_mass(st,center,0.43+0.035*float(i%2),0.70,variant*11+i*5,tint.lightened(0.04*float(i%3)),0.87)
	leaf_mass(st,Vector3(0,0.76,0),0.52,0.77,variant+19,tint.lightened(0.07))
	var mesh: ArrayMesh=st.commit()
	mesh.surface_set_material(0,material())
	meshes[key]=mesh
	return mesh
