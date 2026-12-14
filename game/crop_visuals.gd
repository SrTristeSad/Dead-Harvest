extends RefCounted
## One shared mesh per species and growth stage, including the cultivated soil.
## Purely cosmetic: no randomness, collision, inventory or timing changes.
const ART = preload("res://game/vegetation_visuals.gd")
const KINDS := ["greens","carrot","tomato"]
const STAGES := 4
const GROUND_Y := 0.085
var art := ART.new()
var meshes: Dictionary = {}
var shared_material: StandardMaterial3D

static func stage_for(progress: float) -> int:
	if progress>=1.0: return 3
	if progress>=0.55: return 2
	if progress>=0.20: return 1
	return 0

func material() -> StandardMaterial3D:
	if shared_material==null:
		shared_material=StandardMaterial3D.new()
		shared_material.vertex_color_use_as_albedo=true
		shared_material.roughness=0.95
		shared_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	return shared_material

func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	art.face(st,a,b,c,tint)
	art.face(st,a,c,d,tint)

func soil(st: SurfaceTool) -> void:
	# Raised, bevelled edge and alternating dark furrows.
	var outer: float=0.675
	var inner: float=0.60
	var bottom: Array[Vector3]=[Vector3(-outer,0.005,-outer),Vector3(outer,0.005,-outer),Vector3(outer,0.005,outer),Vector3(-outer,0.005,outer)]
	var top: Array[Vector3]=[Vector3(-inner,GROUND_Y,-inner),Vector3(inner,GROUND_Y,-inner),Vector3(inner,GROUND_Y,inner),Vector3(-inner,GROUND_Y,inner)]
	for i in range(4):
		var j: int=(i+1)%4
		quad(st,bottom[i],bottom[j],top[j],top[i],Color("65442e").lightened(0.035*float(i)))
	quad(st,top[0],top[1],top[2],top[3],Color("59402d"))
	for i in range(5):
		var x: float=-0.48+float(i)*0.24
		var y: float=GROUND_Y+0.004
		quad(st,Vector3(x-0.035,y,-0.57),Vector3(x+0.035,y,-0.57),Vector3(x+0.035,y,0.57),Vector3(x-0.035,y,0.57),Color("483324"))
	for i in range(8):
		var x: float=-0.53+0.15*float(i)
		var z: float=-0.48+0.13*float(posmod(i*5,8))
		art.face(st,Vector3(x,GROUND_Y+0.007,z),Vector3(x+0.043,GROUND_Y+0.012,z+0.015),Vector3(x+0.018,GROUND_Y+0.008,z+0.038),Color("816147"))

func leaf(st: SurfaceTool,base: Vector3,angle: float,reach: float,rise: float,width: float,tint: Color) -> void:
	var forward:=Vector3(cos(angle),0.0,sin(angle))
	var side:=Vector3(-forward.z,0.0,forward.x)
	var middle: Vector3=base+forward*reach*0.48+Vector3.UP*rise*0.72
	var tip: Vector3=base+forward*reach+Vector3.UP*rise
	var ridge: Vector3=middle+Vector3.UP*width*0.20
	var left: Vector3=middle-side*width
	var right: Vector3=middle+side*width
	art.face(st,base,left,ridge,tint.darkened(0.14))
	art.face(st,base,ridge,right,tint)
	art.face(st,left,tip,ridge,tint.darkened(0.08))
	art.face(st,ridge,tip,right,tint.lightened(0.12))

func greens(st: SurfaceTool,at: Vector3,stage: int,index: int) -> void:
	var reach: float=[0.07,0.14,0.21,0.25][stage]
	var rise: float=[0.08,0.14,0.19,0.23][stage]
	var count: int=[3,5,7,9][stage]
	for i in range(count):
		var angle: float=TAU*float(i)/float(count)+float(index)*0.77
		var color: Color=Color("487c38").lerp(Color("91ae49"),float(i%3)*0.24+float(stage)*0.04)
		leaf(st,at,angle,reach*(0.85+float(i%3)*0.08),rise*(0.78+float(i%3)*0.14),reach*0.42,color)
	if stage>=2:
		for i in range(5):
			leaf(st,at+Vector3.UP*0.015,float(i)*TAU/5.0+0.4,reach*0.48,rise*1.40,reach*0.28,Color("a3b958"))

func carrot(st: SurfaceTool,at: Vector3,stage: int,index: int) -> void:
	var height: float=[0.11,0.20,0.31,0.39][stage]
	var count: int=[2,4,6,7][stage]
	# Only the shoulder is exposed once the root reaches harvest maturity.
	if stage==3:
		art.form(st,at-Vector3.UP*0.025,at+Vector3.UP*0.052,[0.0,0.45,0.80,1.0],[0.043,0.065,0.053,0.025],7,index,Color("d9782b"),0.08)
	for i in range(count):
		var angle: float=TAU*float(i)/float(count)+float(index)*0.68
		var reach: float=height*(0.40+float(i%3)*0.10)
		var rise: float=height*(0.75+float(i%3)*0.12)
		leaf(st,at+Vector3.UP*0.018,angle,reach,rise,0.013,Color("447d36"))
		var forward:=Vector3(cos(angle),0.0,sin(angle))
		for j in range(1,4):
			var t: float=float(j)/4.0
			var joint: Vector3=at+forward*reach*t+Vector3.UP*(rise*t+0.015)
			var length_at: float=height*0.25*(1.0-t*0.55)
			for side in [-1.0,1.0]:
				leaf(st,joint,angle+float(side)*1.0,length_at,length_at*0.35,length_at*0.22,Color("72a84b").darkened(t*0.13))

func tomato(st: SurfaceTool,at: Vector3,stage: int,index: int) -> void:
	var height: float=[0.12,0.33,0.58,0.78][stage]
	var stalk: Color=Color("528343")
	var angle: float=float(index)*1.7
	if stage>=1:
		art.limb(st,at+Vector3(0.055,0,0.04),at+Vector3(0.055,0.80,0.04),0.018,index,Color("8b6d47"))
	art.limb(st,at,at+Vector3.UP*height,0.014+0.003*float(stage),index,stalk)
	var branches: int=[2,3,5,6][stage]
	for i in range(branches):
		var theta: float=angle+float(i)*2.4
		var y: float=height*(0.24+0.62*float(i)/float(maxi(1,branches-1)))
		var reach: float=[0.065,0.13,0.19,0.23][stage]*(0.82+0.09*float(i%3))
		var base: Vector3=at+Vector3.UP*y
		var forward:=Vector3(cos(theta),0.0,sin(theta))
		var end: Vector3=base+forward*reach+Vector3.UP*0.04
		art.limb(st,base,end,0.009,index+i,stalk)
		for side in [-1.0,1.0]:
			leaf(st,base.lerp(end,0.45),theta+float(side)*0.95,reach*0.55,0.035,reach*0.18,Color("548b40"))
		leaf(st,end,theta,reach*0.46,0.055,reach*0.20,Color("78a84e"))
		if stage>=2 and i in [1,3,4]:
			var fruit_at: Vector3=end-Vector3.UP*(0.058 if stage==2 else 0.085)
			var radius: float=0.046 if stage==2 else 0.072
			var fruit_color: Color=Color("7da54a") if stage==2 else Color("c74430")
			art.limb(st,end,fruit_at,0.008,i+index,stalk)
			art.leaf_mass(st,fruit_at,radius,radius*1.75,i+index*7,fruit_color)
			for j in range(3):
				leaf(st,fruit_at+Vector3.UP*radius*0.76,TAU*float(j)/3.0,radius*0.65,0.009,radius*0.18,stalk)

func mesh_for(kind: String,stage: int) -> ArrayMesh:
	if kind not in KINDS: kind="greens"
	stage=clampi(stage,0,STAGES-1)
	var key: String=kind+":"+str(stage)
	if meshes.has(key): return meshes[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	soil(st)
	var index: int=0
	var spacing: float=0.29 if kind=="tomato" else 0.32
	for x in [-spacing,spacing]:
		for z in [-spacing,spacing]:
			var at:=Vector3(x,GROUND_Y,z)
			match kind:
				"greens": greens(st,at,stage,index)
				"carrot": carrot(st,at,stage,index)
				"tomato": tomato(st,at,stage,index)
			index+=1
	var mesh: ArrayMesh=st.commit()
	mesh.surface_set_material(0,material())
	meshes[key]=mesh
	return mesh
