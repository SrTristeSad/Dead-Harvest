extends RefCounted
## Reusable low-poly furniture geometry. Sizes are in world meters.
## No collision, gameplay, or state is owned here.
const SIZES := {
	"pump":Vector3(1.12,0.97,0.76),"shower":Vector3(1.12,2.23,1.12),
	"switch":Vector3(0.36,1.20,0.30),"floodlight":Vector3(0.78,2.10,0.58),
	"recycler":Vector3(1.25,1.25,0.9),
	"bench":Vector3(1.4,1.0,0.8),"chest":Vector3(1.1,0.65,0.8),
	"bed":Vector3(0.95,0.48,1.8),"furnace":Vector3(1.1,1.2,1.1),
	"generator":Vector3(1.2,0.9,0.85),"lamp":Vector3(0.38,2.2,0.38),
	"sprinkler":Vector3(0.48,0.85,0.48),"trough_feed":Vector3(1.65,0.65,0.85),
	"trough_water":Vector3(1.65,0.65,0.85),
	"rain_collector":Vector3(1.25,1.45,1.25),
	"water_station":Vector3(1.65,1.65,0.9),
	"water_tank":Vector3(1.65,1.95,1.65),
	"table":Vector3(1.5,0.85,0.95),
	"chair":Vector3(0.58,0.95,0.62),
	"shelf":Vector3(0.92,1.65,0.46),
	"sofa":Vector3(1.85,0.95,0.86),
	"torch":Vector3(0.44,1.35,0.44),
	"hand_lantern":Vector3(0.30,0.30,0.30),
	"bandage":Vector3(0.22,0.14,0.18),
	"medkit":Vector3(0.31,0.20,0.24)
}
# Original furniture kit already bundled in the repository.
const ORIGINALS := {
	"table":"res://assets/furniture/table.glb",
	"chair":"res://assets/furniture/chair.glb",
	"shelf":"res://assets/furniture/bookcaseOpen.glb",
	"sofa":"res://assets/furniture/loungeSofa.glb",
	"torch":"res://assets/survival/WoodenTorch.fbx",
	"hand_lantern":"res://assets/survival/Torch.fbx",
	"bandage":"res://assets/survival/Bandages.fbx",
	"medkit":"res://assets/survival/FirstAidKit_Hard.fbx"
}
static var original_cache: Dictionary={}
const WOOD := Color("8f6946")
const DARK := Color("62472f")
const EDGE := Color("b58a5c")
const METAL := Color("50595b")

static func add_part(parent: Node3D,at: Vector3,size: Vector3,tint: Color,factor: float,offset: Vector3,ghost: Material=null,round_part: bool=false) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	if round_part:
		var shape:=CylinderMesh.new()
		shape.height=size.y*factor
		shape.top_radius=size.x*factor*0.5
		shape.bottom_radius=shape.top_radius
		shape.radial_segments=10
		node.mesh=shape
	else:
		var shape:=BoxMesh.new()
		shape.size=size*factor
		node.mesh=shape
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=0.87
	node.material_override=ghost if ghost!=null else mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=offset+at*factor
	return node

static func attach(parent: Node3D,kind: String,factor: float=1.0,offset: Vector3=Vector3.ZERO,ghost: Material=null) -> void:
	if not SIZES.has(kind): return
	if kind=="torch":
		# Stone foot and the original unlit torch, shared by all presentations.
		add_part(parent,Vector3(0,0.07,0),Vector3(0.42,0.14,0.42),Color("706d65"),factor,offset,ghost,true)
		add_part(parent,Vector3(0,0.16,0),Vector3(0.18,0.10,0.18),DARK,factor,offset,ghost,true)
		attach_original(parent,kind,factor,offset+Vector3.UP*0.20*factor,ghost)
		return
	if ORIGINALS.has(kind):
		attach_original(parent,kind,factor,offset,ghost)
		return
	var parts: Array=[]
	match kind:
		"pump":
			parts.append([Vector3(0,0.08,0),Vector3(1.12,0.16,0.76),DARK])
			parts.append([Vector3(-0.21,0.42,0),Vector3(0.58,0.54,0.58),Color("397b89"),true])
			for y in [0.23,0.35,0.47,0.59]:
				parts.append([Vector3(-0.21,y,0),Vector3(0.67,0.04,0.67),METAL,true])
			parts.append([Vector3(0.30,0.43,0),Vector3(0.42,0.55,0.55),Color("bb8537")])
			parts.append([Vector3(0.30,0.78,0),Vector3(0.18,0.36,0.18),METAL,true])
			parts.append([Vector3(0.30,0.87,0.16),Vector3(0.20,0.18,0.42),METAL])
		"shower":
			parts.append([Vector3(0,0.05,0),Vector3(1.12,0.10,1.12),METAL])
			for i in 8: parts.append([Vector3(i*0.13-0.455,0.12,0),Vector3(0.119,0.045,1.04),WOOD])
			parts.append([Vector3(0,1.13,0.48),Vector3(0.09,2.13,0.09),Color("adbfc0"),true])
			parts.append([Vector3(0,2.15,0.24),Vector3(0.09,0.09,0.55),METAL])
			parts.append([Vector3(0,2.07,0),Vector3(0.37,0.11,0.37),Color("8aaeb4"),true])
			parts.append([Vector3(0,1.12,0.4),Vector3(0.38,0.10,0.12),METAL])
			for x in [-0.13,0.13]: parts.append([Vector3(x,1.13,0.32),Vector3(0.10,0.10,0.07),Color("4299dc") if x>0 else Color("c55b41")])
		"switch","floodlight":
			var bright:=kind=="floodlight"
			var h:=1.83 if bright else 1.03
			parts.append([Vector3(0,0.055,0),SIZES[kind]*Vector3(1,0,1)+Vector3.UP*0.11,DARK])
			parts.append([Vector3(0,h*0.5,0),Vector3(0.083,h,0.083),METAL,true])
			parts.append([Vector3(0,h,0),Vector3(0.76,0.48,0.38) if bright else Vector3(0.31,0.34,0.18),Color("c18c41")])
			parts.append([Vector3(0,h,-0.20 if bright else -0.11),Vector3(0.67,0.36,0.03) if bright else Vector3(0.13,0.22,0.065),Color("ddd7ae") if bright else DARK])
			for x in [-0.11,0.11]: parts.append([Vector3(x,h+0.11,0.10),Vector3.ONE*0.036,METAL])
		"recycler":
			var ochre:=Color("c1843c")
			parts.append([Vector3(0,0.12,0),Vector3(1.22,0.24,0.86),DARK])
			parts.append([Vector3(0,0.56,-0.08),Vector3(1.12,0.68,0.63),METAL])
			parts.append([Vector3(0,0.45,0.252),Vector3(0.85,0.27,0.06),DARK])
			parts.append([Vector3(0,0.31,0.32),Vector3(0.94,0.06,0.25),EDGE])
			for sign_x in [-1.0,1.0]:
				parts.append([Vector3(sign_x*0.55,0.99,0),Vector3(0.12,0.50,0.8),ochre])
				parts.append([Vector3(0,1.08,sign_x*0.36),Vector3(1.06,0.32,0.08),ochre])
				parts.append([Vector3(sign_x*0.23,1.05,0),Vector3(0.39,0.18,0.55),DARK])
			for i in range(6):
				parts.append([Vector3(-0.43+i*0.17,1.08,0.405),Vector3(0.08,0.14,0.018),DARK])
		"bench":
			for x in [-0.57,0.57]:
				for z in [-0.29,0.29]: parts.append([Vector3(x,0.44,z),Vector3(0.12,0.88,0.12),DARK])
			for i in range(5): parts.append([Vector3(0,0.93,-0.32+0.16*i),Vector3(1.4,0.14,0.155),WOOD.lightened(0.04*(i%3))])
			parts.append([Vector3(0,0.29,0),Vector3(1.18,0.09,0.60),EDGE])
			for z in [-0.29,0.29]: parts.append([Vector3(0,0.79,z),Vector3(1.25,0.16,0.10),DARK])
			parts.append([Vector3(0.53,0.86,-0.35),Vector3(0.22,0.15,0.16),METAL])
		"chest":
			parts.append([Vector3(0,0.30,0),Vector3(1.02,0.56,0.72),DARK])
			for i in range(4):
				for z in [-0.37,0.37]: parts.append([Vector3(0,0.095+0.13*i,z),Vector3(1.06,0.125,0.055),WOOD.lightened(0.04*(i%3))])
			for i in range(5): parts.append([Vector3(0,0.60,-0.30+0.15*i),Vector3(1.1,0.10,0.145),EDGE])
			for x in [-0.39,0.39]:
				parts.append([Vector3(x,0.605,0),Vector3(0.075,0.11,0.80),METAL])
				for z in [-0.40,0.40]: parts.append([Vector3(x,0.30,z),Vector3(0.075,0.53,0.025),METAL])
			parts.append([Vector3(0,0.49,-0.405),Vector3(0.15,0.13,0.04),Color("b79a61")])
		"bed":
			for x in [-0.40,0.40]:
				for z in [-0.79,0.79]: parts.append([Vector3(x,0.10,z),Vector3(0.12,0.20,0.12),DARK])
			parts.append([Vector3(0,0.20,0),Vector3(0.95,0.16,1.8),WOOD])
			parts.append([Vector3(0,0.32,0),Vector3(0.87,0.14,1.66),Color("d4c8ae")])
			parts.append([Vector3(0,0.405,0.23),Vector3(0.87,0.07,1.19),Color("64796f")])
			parts.append([Vector3(0,0.425,-0.63),Vector3(0.68,0.10,0.32),Color("e5d9c5")])
		"furnace":
			for i in range(5):
				for x in [-0.39,-0.13,0.13,0.39]:
					var tone: Color=Color("777169").lightened(0.045*((i+roundi(x*10)+10)%3))
					parts.append([Vector3(x,0.12+i*0.205,0.46),Vector3(0.25,0.195,0.17),tone])
					if i>2 or absf(x)>0.25: parts.append([Vector3(x,0.12+i*0.205,-0.46),Vector3(0.25,0.195,0.17),tone])
				for x in [-0.46,0.46]: parts.append([Vector3(x,0.12+i*0.205,0),Vector3(0.17,0.195,0.75),Color("706a62")])
			parts.append([Vector3(0,0.34,-0.37),Vector3(0.56,0.52,0.06),Color("282b2b")])
			parts.append([Vector3(0,1.09,0),Vector3(0.72,0.17,0.72),METAL,true])
		"generator":
			parts.append([Vector3(0,0.36,0),Vector3(0.92,0.52,0.64),Color("77834e")])
			parts.append([Vector3(0.34,0.36,-0.34),Vector3(0.19,0.35,0.06),METAL])
			for x in [-0.54,0.54]:
				for z in [-0.36,0.36]: parts.append([Vector3(x,0.42,z),Vector3(0.07,0.84,0.07),METAL])
			for y in [0.08,0.80]:
				for z in [-0.36,0.36]: parts.append([Vector3(0,y,z),Vector3(1.15,0.07,0.07),METAL])
			for i in range(5): parts.append([Vector3(-0.30+0.11*i,0.38,-0.34),Vector3(0.045,0.24,0.03),METAL])
		"lamp":
			parts.append([Vector3(0,0.08,0),Vector3(0.38,0.16,0.38),METAL,true])
			parts.append([Vector3(0,1.08,0),Vector3(0.10,2.0,0.10),METAL,true])
			parts.append([Vector3(0,2.03,0),Vector3(0.29,0.23,0.29),Color("e4d8a0"),true])
			parts.append([Vector3(0,2.17,0),Vector3(0.38,0.06,0.38),METAL,true])
		"sprinkler":
			parts.append([Vector3(0,0.08,0),Vector3(0.46,0.16,0.46),METAL,true])
			parts.append([Vector3(0,0.40,0),Vector3(0.12,0.65,0.12),METAL,true])
			parts.append([Vector3(0,0.75,0),Vector3(0.48,0.10,0.10),Color("4b99a8")])
			parts.append([Vector3(0,0.80,0),Vector3(0.16,0.08,0.16),METAL,true])
		"water_station":
			parts.append([Vector3(0,0.12,0),Vector3(1.65,0.24,0.9),DARK])
			for x in [-0.49,0.49]:
				parts.append([Vector3(x,0.62,0),Vector3(0.62,0.90,0.62),Color("607681") if x<0 else Color("769fa7"),true])
				for y in [0.34,0.92]: parts.append([Vector3(x,y,0),Vector3(0.67,0.065,0.67),METAL,true])
				parts.append([Vector3(x,1.08,0),Vector3(0.68,0.08,0.68),METAL,true])
			parts.append([Vector3(-0.49,1.34,0),Vector3(0.30,0.52,0.30),METAL,true])
			parts.append([Vector3(0.0,1.48,0),Vector3(1.04,0.10,0.10),Color("af9261")])
			parts.append([Vector3(0.49,1.28,0),Vector3(0.10,0.40,0.10),METAL,true])
			parts.append([Vector3(0.49,0.39,-0.38),Vector3(0.13,0.10,0.22),Color("bda36b")])
			parts.append([Vector3(-0.49,0.30,-0.36),Vector3(0.29,0.21,0.05),Color("383b3a")])
		"water_tank":
			parts.append([Vector3(0,0.12,0),Vector3(1.62,0.24,1.62),DARK,true])
			parts.append([Vector3(0,0.99,0),Vector3(1.48,1.50,1.48),Color("5b707a"),true])
			for y in [0.38,0.84,1.30,1.70]: parts.append([Vector3(0,y,0),Vector3(1.54,0.075,1.54),METAL,true])
			parts.append([Vector3(0,1.77,0),Vector3(1.52,0.12,1.52),Color("85979d"),true])
			parts.append([Vector3(0,1.89,0),Vector3(0.42,0.12,0.42),METAL,true])
			parts.append([Vector3(0,0.38,-0.77),Vector3(0.14,0.13,0.20),Color("bea16a")])
			parts.append([Vector3(0,0.48,-0.83),Vector3(0.23,0.04,0.07),Color("a64e40")])
		"rain_collector":
			parts.append([Vector3(0,0.13,0),Vector3(0.95,0.26,0.95),DARK,true])
			parts.append([Vector3(0,0.67,0),Vector3(0.95,0.85,0.95),Color("607681"),true])
			for y in [0.34,0.90]: parts.append([Vector3(0,y,0),Vector3(1.02,0.075,1.02),METAL,true])
			parts.append([Vector3(0,1.10,0),Vector3(0.54,0.12,0.54),Color("424b4c"),true])
			parts.append([Vector3(0,1.19,0),Vector3(0.86,0.08,0.86),Color("9a9e94"),true])
			for side in [-1.0,1.0]:
				parts.append([Vector3(side*0.52,1.32,0),Vector3(0.10,0.25,1.20),METAL])
				parts.append([Vector3(0,1.32,side*0.52),Vector3(1.20,0.25,0.10),METAL])
			parts.append([Vector3(0,0.36,-0.53),Vector3(0.12,0.12,0.19),Color("c2a15d")])
			parts.append([Vector3(0,0.45,-0.59),Vector3(0.20,0.04,0.05),Color("a74d3d")])
		"trough_feed","trough_water":
			var tint: Color=WOOD if kind=="trough_feed" else Color("697f85")
			parts.append([Vector3(0,0.19,0),Vector3(1.6,0.18,0.8),tint.darkened(0.2)])
			for x in [-0.77,0.77]: parts.append([Vector3(x,0.44,0),Vector3(0.10,0.42,0.85),tint])
			for z in [-0.38,0.38]:
				parts.append([Vector3(0,0.44,z),Vector3(1.45,0.42,0.09),tint])
				parts.append([Vector3(0,0.62,z),Vector3(1.65,0.06,0.09),tint.lightened(0.15)])
			for x in [-0.55,0.55]: parts.append([Vector3(x,0.08,0),Vector3(0.15,0.16,0.7),DARK])
	for part in parts:
		add_part(parent,part[0],part[1],part[2],factor,offset,ghost,part.size()>3 and bool(part[3]))

## Small, purely decorative tabletop equipment; no extra collisions or recipes.
static func decorate_workbench(parent: Node3D) -> void:
	var detail:=Node3D.new()
	detail.name="WorkbenchTools"
	parent.add_child(detail)
	for i in range(3):
		add_part(detail,Vector3(-0.46,1.025+0.035*i,0.20),Vector3(0.38,0.032,0.12),WOOD.lightened(0.06*i),1.0,Vector3.ZERO)
	# A small vise at the far edge and a wooden-handled mallet on the top.
	add_part(detail,Vector3(0.49,1.055,-0.24),Vector3(0.23,0.11,0.16),METAL,1.0,Vector3.ZERO)
	for x in [0.39,0.59]:
		add_part(detail,Vector3(x,1.14,-0.24),Vector3(0.06,0.07,0.17),METAL.lightened(0.18),1.0,Vector3.ZERO)
	var handle: MeshInstance3D=add_part(detail,Vector3(0.20,1.027,0.19),Vector3(0.045,0.26,0.045),EDGE,1.0,Vector3.ZERO,null,true)
	handle.rotation.z=PI/2.0
	add_part(detail,Vector3(0.32,1.045,0.19),Vector3(0.09,0.09,0.16),DARK,1.0,Vector3.ZERO)

# Copy only the render meshes and their local transforms. The original assets
# remain untouched, and no imported colliders or scripts enter the game.
static func collect_original(node: Node,pose: Transform3D,records: Array) -> void:
	var local_pose: Transform3D=pose
	if node is Node3D: local_pose=pose*node.transform
	if node is MeshInstance3D and node.mesh!=null:
		var materials: Array[Material]=[]
		for i in range(node.mesh.get_surface_count()): materials.append(node.get_active_material(i))
		records.append({"mesh":node.mesh,"pose":local_pose,"materials":materials})
	for child in node.get_children(): collect_original(child,local_pose,records)

static func original_record(kind: String) -> Dictionary:
	if original_cache.has(kind): return original_cache[kind]
	if not ORIGINALS.has(kind): return {}
	var scene: PackedScene=load(ORIGINALS[kind]) as PackedScene
	if scene==null: return {}
	var source: Node=scene.instantiate()
	var records: Array=[]
	collect_original(source,Transform3D.IDENTITY,records)
	source.free()
	if records.is_empty(): return {}
	var bounds: AABB=records[0].pose*records[0].mesh.get_aabb()
	for entry in records: bounds=bounds.merge(entry.pose*entry.mesh.get_aabb())
	if not bounds.size.is_finite() or bounds.size.x<=0.001 or bounds.size.y<=0.001 or bounds.size.z<=0.001: return {}
	var envelope: Vector3=Vector3(0.36,1.15,0.36) if kind=="torch" else SIZES[kind]
	var fit: float=minf(envelope.x/bounds.size.x,minf(envelope.y/bounds.size.y,envelope.z/bounds.size.z))
	var center: Vector3=bounds.get_center()
	var result: Dictionary={"meshes":records,"size":bounds.size*fit,"fit":fit,"origin":Vector3(center.x,bounds.position.y,center.z)}
	original_cache[kind]=result
	return result

static func attach_original(parent: Node3D,kind: String,factor: float,offset: Vector3,ghost: Material=null) -> void:
	var record: Dictionary=original_record(kind)
	if record.is_empty(): return
	var root:=Node3D.new()
	root.name="OriginalFurniture"
	root.set_meta("source_model",ORIGINALS[kind])
	root.set_meta("model_size",record.size*factor)
	parent.add_child(root)
	root.position=offset
	var fit: float=float(record.fit)*factor
	var frame:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*fit),-Vector3(record.origin)*fit)
	for entry in record.meshes:
		var display:=MeshInstance3D.new()
		display.mesh=entry.mesh
		root.add_child(display)
		display.transform=frame*entry.pose
		if ghost!=null:
			display.material_override=ghost
			display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			for i in range(entry.materials.size()):
				if entry.materials[i]!=null: display.set_surface_override_material(i,entry.materials[i])
