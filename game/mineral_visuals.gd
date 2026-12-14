extends RefCounted
## Faceted low-poly rocks with mineral seams embedded in the surface.
## A bounded catalogue, independent from the world layout RNG and collision.
const ART = preload("res://game/vegetation_visuals.gd")
const KINDS := ["stone","ore","coal","copper"]
const VARIANTS := 4
const WEAR_STAGES := 3
const SIDES := 8
const MATRIX := {
	"stone": [Color("7b8278"),Color("939084"),Color("636e65"),Color("858b82")],
	"ore": [Color("545957"),Color("66594d"),Color("646461"),Color("5e5652")],
	"coal": [Color("45423e"),Color("504b43"),Color("383c3d"),Color("484746")],
	"copper": [Color("625b4d"),Color("6b655a"),Color("555f56"),Color("665b50")]
}
const SEAMS := {
	"stone": [Color("a6a59a"),Color("5a6950"),Color("8f9881")],
	"ore": [Color("a5aeb0"),Color("9b6849"),Color("c2c5bf")],
	"coal": [Color("191d20"),Color("292c30"),Color("35393d")],
	"copper": [Color("b8794c"),Color("4e9b83"),Color("ba946a")]
}
var art := ART.new()
var meshes: Dictionary={}
var shared_material: StandardMaterial3D

func material() -> StandardMaterial3D:
	if shared_material==null:
		shared_material=StandardMaterial3D.new()
		shared_material.vertex_color_use_as_albedo=true
		shared_material.roughness=0.91
	return shared_material

func outward(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color,center: Vector3) -> void:
	var normal: Vector3=(c-a).cross(b-a)
	if normal.dot((a+b+c)/3.0-center)<0.0: art.face(st,a,c,b,tint)
	else: art.face(st,a,b,c,tint)

func patch(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,kind: String,variant: int,face_index: int,center: Vector3) -> void:
	var normal: Vector3=(c-a).cross(b-a).normalized()
	if normal.dot((a+b+c)/3.0-center)<0.0: normal=-normal
	# The seam lies on the actual triangular rock face, slightly raised to
	# avoid z-fighting. Every point stays inside the face's convex hull.
	var lift: Vector3=normal*0.0025
	var palette: Array=SEAMS[kind]
	var tint: Color=palette[posmod(face_index+variant,palette.size())]
	var p0: Vector3=a.lerp(b,0.12)+lift
	var p1: Vector3=a.lerp(b,0.53)+lift
	var p2: Vector3=b.lerp(c,0.76)+lift
	var p3: Vector3=c.lerp(a,0.20)+lift
	var middle: Vector3=(p0+p1+p2+p3)*0.25
	outward(st,p0,p1,middle,tint,center)
	outward(st,p1,p2,middle,tint.lightened(0.12),center)
	outward(st,p2,p3,middle,tint.darkened(0.14),center)
	outward(st,p3,p0,middle,tint,center)

static func wear_stage(left: int,capacity: int) -> int:
	if capacity<=0: return WEAR_STAGES-1
	var remaining: int=clampi(left,0,capacity)
	if remaining*3>capacity*2: return 0
	if remaining*3>capacity: return 1
	return 2

func rock(kind: String,variant: int,wear: int=0) -> ArrayMesh:
	if kind not in KINDS: kind="stone"
	variant=posmod(variant,VARIANTS)
	wear=clampi(wear,0,WEAR_STAGES-1)
	var key: String=kind+":"+str(variant)+":"+str(wear)
	if meshes.has(key): return meshes[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette: Array=MATRIX[kind]
	var tint: Color=palette[variant]
	var rng:=RandomNumberGenerator.new()
	rng.seed=81339+variant*7919
	var rings: Array[PackedVector3Array]=[]
	var heights: Array=[-0.035,0.11,0.42,0.65]
	var radii: Array=[0.40,0.60,0.52,0.25]
	var aspect: float=[0.94,0.82,1.0,0.88][variant]
	var lean: Vector2=[Vector2(-0.07,0.04),Vector2(0.08,-0.06),Vector2(0.02,0.08),Vector2(-0.09,-0.04)][variant]
	for j in range(heights.size()):
		var ring:=PackedVector3Array()
		for i in range(SIDES):
			var angle: float=TAU*float(i)/SIDES+float(variant)*0.24+float(j%2)*0.13
			var radius: float=float(radii[j])*rng.randf_range(0.85,1.09)
			var offset: Vector2=lean*(float(j)/3.0)
			var y: float=float(heights[j])
			if j>0: y+=rng.randf_range(-0.055,0.055)
			# Cut irregular chips from the upper rock, leaving its base and
			# principal footprint intact. The same variant remains recognizable.
			if wear>0 and j>=2:
				var chipped: bool=posmod(i+variant+j,3)<wear
				y-=float(wear)*0.035+(float(wear)*0.045 if chipped else 0.0)
				if chipped: radius*=1.0-float(wear)*0.085
			ring.append(Vector3(cos(angle)*radius+offset.x,y,sin(angle)*radius*aspect+offset.y))
		rings.append(ring)
	var center:=Vector3(0.0,0.26,0.0)
	var face_index: int=0
	for j in range(rings.size()-1):
		for i in range(SIDES):
			var n: int=(i+1)%SIDES
			var a: Vector3=rings[j][i]
			var b: Vector3=rings[j][n]
			var c: Vector3=rings[j+1][i]
			var d: Vector3=rings[j+1][n]
			var col: Color=tint.lightened(rng.randf_range(0.0,0.14)).darkened(0.12 if j==0 else 0.0)
			var fracture: bool=wear>0 and j>=1 and posmod(i+variant+j,3)<wear
			if fracture: col=col.lerp(Color("aaa296"),0.25+float(wear)*0.12)
			outward(st,a,b,c,col,center)
			outward(st,c,b,d,col.darkened(0.055),center)
			# Mining reveals lighter fresh faces and removes some exposed veins.
			if j>0 and not fracture and posmod(i+variant+j*2,4)<(1 if kind=="stone" else 3):
				patch(st,a,b,c,kind,variant,face_index,center)
				if kind!="stone" and posmod(i+variant,3)!=0: patch(st,c,b,d,kind,variant,face_index+1,center)
			face_index+=2
	var top:=Vector3(lean.x,0.70-float(wear)*0.065,lean.y)
	var bottom:=Vector3(0,-0.04,0)
	for i in range(SIDES):
		var n: int=(i+1)%SIDES
		var a: Vector3=rings.back()[i]
		var b: Vector3=rings.back()[n]
		var cap: Color=tint.lightened(0.12+0.02*float(i%3))
		if wear>0 and posmod(i+variant,3)<wear: cap=cap.lerp(Color("aaa296"),0.25+float(wear)*0.12)
		outward(st,a,b,top,cap,center)
		if kind!="stone" and i%2==0 and (wear==0 or posmod(i+variant,3)>=wear): patch(st,a,b,top,kind,variant,face_index+i,center)
		outward(st,rings[0][i],rings[0][n],bottom,tint.darkened(0.20),center)
	var mesh: ArrayMesh=st.commit()
	mesh.surface_set_material(0,material())
	meshes[key]=mesh
	return mesh
