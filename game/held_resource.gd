extends Node3D
## Lightweight cosmetic held props. Never creates a collision body or changes inventory.
const PACK_ART=preload("res://game/survival_models.gd")
const GRIP := Vector3(0,-0.095,0.025)
const FURNITURE_ART = preload("res://game/furniture_art.gd")
const TOOL_PARTS = preload("res://game/tool_parts.gd")
const TOOL_VISUAL = preload("res://game/tool_visual.gd")
const PORTABLE_LIGHT = preload("res://game/portable_light.gd")
const COLORS := {
	"gear":Color("8c978f"),
	"plate":Color("a3a8ac"),
	"wire":Color("cb773d"),
	"furniture_pump":Color("488091"),
	"furniture_shower":Color("86afbe"),
	"furniture_switch":Color("8a9951"),
	"furniture_floodlight":Color("e6ca86"),

	"scrap_iron":Color("787879"),
	"scrap_steel":Color("53646a"),
	"scrap_copper":Color("b37049"),
	"scrap_glass":Color("81a6af"),
	"scrap_wood":Color("916347"),
	"scrap_cloth":Color("999081"),
	"scrap_engine":Color("696261"),
	"scrap_battery":Color("45413b"),
	"scrap_tire":Color("493d37"),
	"scrap_tank":Color("60655e"),
	"furniture_recycler":Color("b97837"),

	"wood":Color("89603b"),"stone":Color("777d83"),"raw_iron":Color("9d8270"),
	"iron":Color("bfc7cc"),"coal":Color("343439"),"steel":Color("7398b0"),
	"raw_copper":Color("b7774b"),"copper":Color("c78046"),"glass":Color("9dd9e2"),"fuel":Color("b64e35"),
	"part_vehicle_engine":Color("797f86"),"part_vehicle_battery":Color("363f46"),
	"part_vehicle_tire":Color("343537"),"part_vehicle_tank":Color("72847d"),
	"food":Color("bda775"),"ammo":Color("bd9848"),"seed_greens":Color("739554"),
	"seed_carrot":Color("cf8745"),"seed_tomato":Color("c75c4c"),"greens":Color("5b944d"),
	"carrot":Color("e58a31"),"tomato":Color("cc4938"),"fish":Color("6a9daf"),
	"eggs":Color("e8ddbc"),"saplings":Color("5c8643"),"raw_meat":Color("9e4946"),"hide":Color("90613f"),"milk":Color("e8e6d7"),"water":Color("918f57"),"clean_water":Color("77b8d1"),"furniture_bench":Color("89603b"),"furniture_chest":Color("89603b"),"furniture_bed":Color("89603b"),"furniture_furnace":Color("89603b"),"furniture_generator":Color("89603b"),"furniture_lamp":Color("89603b"),"furniture_sprinkler":Color("89603b"),"furniture_trough_feed":Color("89603b"),"furniture_trough_water":Color("89603b"),"furniture_rain_collector":Color("697f85"),"furniture_water_station":Color("6b8585"),"furniture_water_tank":Color("607681"),"pipe_kit":Color("7398a2"),"part_handle":Color("89603b"),"part_handle_reinforced":Color("89603b"),"part_axe_wood":Color("89603b"),"part_pick_wood":Color("89603b"),"part_axe_stone":Color("777d83"),"part_pick_stone":Color("777d83"),"part_handle_heavy":Color("9b7147"),"part_axe_iron":Color("c6cbd0"),"part_pick_iron":Color("c6cbd0"),"part_axe_steel":Color("7293a7"),"part_pick_steel":Color("7293a7"),"part_plank":Color("a37b50"),"furniture_table":Color("a57b50"),"furniture_chair":Color("a57b50"),"furniture_shelf":Color("9a754b"),"furniture_sofa":Color("7c8a73"),"furniture_torch":Color("926c40"),"hand_lantern":Color("56636a"),"cloth":Color("b0a69a"),"bandage":Color("ded8c3"),"medkit":Color("8c4a43")}

func part(shape: Mesh, at: Vector3, tint: Color, stretch: Vector3=Vector3.ONE) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh=shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=0.82
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.position=at
	mesh.scale=stretch
	return mesh

func block(at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size=size
	return part(shape,at,tint)

func ball(at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius=0.5
	shape.height=1.0
	shape.radial_segments=8
	shape.rings=4
	return part(shape,at,tint,size)

func cylinder(at: Vector3, radius: float, length: float, tint: Color, top_ratio: float=1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius=radius*top_ratio
	shape.bottom_radius=radius
	shape.height=length
	shape.radial_segments=8
	return part(shape,at,tint)

func configure(kind: String,consuming: bool=false) -> void:
	if not COLORS.has(kind): return
	if PACK_ART.held(self,kind,consuming): return
	var tint: Color=COLORS[kind]
	if kind=="wire":
		for x in [-0.055,-0.02,0.015,0.05]:
			cylinder(Vector3(x,0,-0.05),0.086,0.032,tint).rotation.z=PI/2
		block(Vector3(0,0,-0.05),Vector3(0.03,0.19,0.18),Color("303330"))
		return
	if kind=="gear":
		cylinder(Vector3(0,0,-0.05),0.093,0.036,tint)
		for i in 10:
			var r:=i*TAU/10.0
			block(Vector3(0,0,-0.05)+Vector3.RIGHT.rotated(Vector3.UP,r)*0.10,Vector3(0.04,0.036,0.028),tint).rotation.y=r
		cylinder(Vector3(0,0,-0.05),0.032,0.044,Color("333638"))
		return
	if kind=="plate":
		for y in [-0.022,0.0,0.022]: block(Vector3(0,y,-0.065),Vector3(0.21,0.018,0.15),tint)
		return
	if kind.begins_with("scrap_"):
		for i in range(4):
			var shard:=block(Vector3(0,-0.05+i*0.027,-0.045),Vector3(0.18-0.013*i,0.031,0.093),tint.lightened(0.055*i))
			shard.rotation.y=-0.31+i*0.25
		block(Vector3(0,-0.009,-0.045),Vector3(0.025,0.123,0.128),Color("493b32"))
		return
	if kind==PORTABLE_LIGHT.ID:
		PORTABLE_LIGHT.attach(self)
		return
	if kind in ["bandage","medkit"]:
		var record: Dictionary=FURNITURE_ART.original_record(kind)
		if not record.is_empty():
			var fit: float=float(record.fit)
			var frame:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*fit),Vector3(0,-0.065,-0.045)-Vector3(record.origin)*fit)
			for entry in record.meshes:
				var mesh:=MeshInstance3D.new()
				mesh.mesh=entry.mesh
				add_child(mesh)
				mesh.transform=frame*entry.pose
				mesh.set_meta("source_model",FURNITURE_ART.ORIGINALS[kind])
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for i in range(entry.materials.size()):
					if entry.materials[i]!=null: mesh.set_surface_override_material(i,entry.materials[i])
		elif kind=="bandage":
			for x in [-0.052,0.052]:
				var roll:=cylinder(Vector3(x,0.0,-0.04),0.047,0.09,tint)
				roll.rotation.x=PI/2.0
				var core:=cylinder(Vector3(x,0.0,0.006),0.018,0.004,Color("aa9575"))
				core.rotation.x=PI/2.0
		else:
			block(Vector3(0,0,-0.04),Vector3(0.25,0.12,0.17),tint)
			block(Vector3(0,0.062,-0.04),Vector3(0.10,0.004,0.025),Color("eee9dd"))
			block(Vector3(0,0.063,-0.04),Vector3(0.025,0.004,0.10),Color("eee9dd"))
			for x in [-0.082,0.082]:
				block(Vector3(x,0.0,0.047),Vector3(0.025,0.035,0.008),Color("393d3d"))
		return
	if kind=="cloth":
		for i in range(3):
			var fold:=block(Vector3(0,-0.06+float(i)*0.025,-0.04),Vector3(0.24-float(i)*0.012,0.025,0.15),tint.lightened(float(i)*0.045))
			fold.rotation.y=float(i-1)*0.10
			var edge:=cylinder(Vector3(0,-0.06+float(i)*0.025,0.032),0.013,0.22-float(i)*0.012,tint.darkened(0.12))
			edge.rotation.z=PI/2.0
		for i in range(7):
			var stitch:=block(Vector3(-0.081+float(i)*0.027,0.004,0.018),Vector3(0.013,0.002,0.003),tint.darkened(0.24))
			stitch.rotation.y=0.10
		return
	if TOOL_PARTS.PARTS.has(kind):
		if kind=="part_plank":
			block(Vector3(0,0.02,-0.04),Vector3(0.33,0.045,0.105),tint)
			for x in [-0.10,0.08]: block(Vector3(x,0.044,-0.04),Vector3(0.008,0.004,0.095),tint.darkened(0.16))
		elif kind.begins_with("part_handle"):
			var handle:=PACK_ART.centered(self,"Axe" if kind=="part_handle_heavy" else "Axe_Small",0.33 if kind=="part_handle_heavy" else 0.29,Vector3(0,0.04,-0.04),"handle")
			if not is_instance_valid(handle):
				handle=cylinder(Vector3(0,0.04,-0.04),0.028,0.29,tint)
			handle.transform=Transform3D(Basis(Vector3.FORWARD,0.30),Vector3.ZERO)*handle.transform
			if kind in ["part_handle_reinforced","part_handle_heavy"]:
				for y in [-0.055,-0.015,0.025]:
					var wrap:=cylinder(Vector3(y*0.30,y,-0.04),0.037 if kind=="part_handle_heavy" else 0.031,0.023,Color("4a4236"))
					wrap.rotation.z=-0.30
		else:
			var info: Dictionary=TOOL_PARTS.PARTS[kind]
			var imported:=PACK_ART.head(self,bool(info.axe),int(info.tier),Vector3(0,-0.01,-0.04),0.19 if info.axe else 0.32)
			if is_instance_valid(imported): return
			var head:=part(TOOL_VISUAL.head_mesh(bool(info.axe),int(info.tier)),Vector3(0,-0.14,-0.04),tint,Vector3.ONE*0.46)
			if int(info.tier)>=2:
				var finish: StandardMaterial3D=head.material_override
				finish.metallic=0.55
				finish.roughness=0.48
				finish.cull_mode=BaseMaterial3D.CULL_DISABLED
		return
	if kind.begins_with("furniture_"):
		var furniture_kind: String=kind.trim_prefix("furniture_")
		var size: Vector3=FURNITURE_ART.SIZES[furniture_kind]
		var factor: float=0.30/maxf(size.x,maxf(size.y,size.z))
		FURNITURE_ART.attach(self,furniture_kind,factor,Vector3(0,-0.05,-0.04))
		for mesh in find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	match kind:
		"pipe_kit":
			for x in [-0.065,0.065]:
				var pipe:=cylinder(Vector3(x,0.02,-0.04),0.034,0.29,tint)
				pipe.rotation.x=PI/2.0
				var collar:=cylinder(Vector3(x,0.02,0.085),0.043,0.04,tint.lightened(0.25))
				collar.rotation.x=PI/2.0
			block(Vector3(0,0.07,-0.04),Vector3(0.20,0.035,0.075),Color("ac5948"))
		"wood":
			var log:=cylinder(Vector3(0,0.025,-0.04),0.065,0.31,tint)
			log.rotation.z=PI/2.0
			for side in [-1.0,1.0]:
				var end:=cylinder(Vector3(side*0.158,0.025,-0.04),0.058,0.008,tint.lightened(0.3))
				end.rotation.z=PI/2.0
		"stone","raw_iron","coal","raw_copper":
			ball(Vector3(0,0.01,-0.035),Vector3(0.21,0.17,0.19),tint.darkened(0.15))
			for i in range(3):
				var chip:=ball(Vector3(-0.065+0.065*i,0.06,-0.05),Vector3(0.08,0.07,0.08),tint.lightened(0.15))
				chip.rotation.z=0.45*i
		"part_vehicle_tire":
			var tire:=TorusMesh.new()
			tire.inner_radius=0.075
			tire.outer_radius=0.15
			tire.rings=20
			tire.ring_segments=8
			part(tire,Vector3(0,0.025,-0.04),tint,Vector3(1,1.35,1)).rotation.x=PI/2.0
		"part_vehicle_battery":
			block(Vector3(0,0.02,-0.04),Vector3(0.22,0.14,0.12),tint)
			for side in [-1,1]:
				cylinder(Vector3(0.075*side,0.102,-0.04),0.015,0.024,Color("cf5741") if side>0 else Color("919ba0"))
		"part_vehicle_tank":
			block(Vector3(0,0.015,-0.04),Vector3(0.26,0.13,0.15),tint)
			for side in [-1,1]:
				block(Vector3(0.085*side,0.015,-0.04),Vector3(0.018,0.14,0.16),tint.darkened(0.4))
			cylinder(Vector3(0.03,0.102,-0.04),0.028,0.045,tint.darkened(0.2))
		"part_vehicle_engine":
			block(Vector3(0,0.01,-0.04),Vector3(0.22,0.13,0.16),tint)
			for side in [-1,1]:
				block(Vector3(0,0.087,0.05*side-0.04),Vector3(0.24,0.06,0.065),tint.lightened(0.25)).rotation.x=0.32*side
			for i in range(4):
				cylinder(Vector3(0.05*i-0.075,0.02,0.05),0.018,0.11,tint.darkened(0.3))
		"glass":
			var pane := block(Vector3(0,0.03,-0.04),Vector3(0.22,0.16,0.012),tint)
			var finish: StandardMaterial3D=pane.material_override
			finish.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			finish.albedo_color=Color(tint,0.6)
			finish.roughness=0.12
			block(Vector3(0,0.11,-0.04),Vector3(0.22,0.006,0.013),tint.lightened(0.35))
		"iron","steel","copper":
			block(Vector3(0,0.005,-0.045),Vector3(0.23,0.09,0.13),tint)
			block(Vector3(0,0.058,-0.045),Vector3(0.20,0.035,0.11),tint.lightened(0.18))
		"fuel":
			block(Vector3(0,0.035,-0.04),Vector3(0.18,0.23,0.10),tint)
			block(Vector3(0,0.17,-0.04),Vector3(0.12,0.025,0.045),Color("343b3c"))
			cylinder(Vector3(0.065,0.165,-0.04),0.028,0.045,Color("343b3c"))
		"food":
			cylinder(Vector3(0,0.025,-0.04),0.073,0.13,tint)
			cylinder(Vector3(0,0.094,-0.04),0.075,0.012,Color("bfc4c2"))
			cylinder(Vector3(0,0.025,-0.04),0.075,0.055,Color("70884c"))
		"ammo":
			for i in range(3):
				var x: float=-0.05+0.05*i
				cylinder(Vector3(x,0,-0.035),0.021,0.105,tint)
				cylinder(Vector3(x,0.072,-0.035),0.019,0.046,Color("b57750"),0.2)
		"seed_greens","seed_carrot","seed_tomato":
			block(Vector3(0,0.025,-0.035),Vector3(0.145,0.19,0.044),Color("bda781"))
			block(Vector3(0,0.04,0),Vector3(0.11,0.09,0.009),tint)
		"greens","saplings":
			cylinder(Vector3(0,0.04,-0.03),0.018,0.23,Color("7d663c"))
			for i in range(3):
				var leaf:=ball(Vector3(0.05*(i-1),0.085+0.02*i,-0.04),Vector3(0.10,0.15,0.065),tint.lightened(0.07*i))
				leaf.rotation.z=0.55*(i-1)
		"carrot":
			var root:=cylinder(Vector3(0,0.02,-0.04),0.058,0.21,tint,0.08)
			root.rotation.z=PI
			for i in range(3):
				ball(Vector3(0.035*(i-1),0.15,-0.04),Vector3(0.045,0.09,0.04),Color("60944a"))
		"tomato":
			ball(Vector3(0,0.02,-0.04),Vector3(0.18,0.15,0.17),tint)
			ball(Vector3(0,0.10,-0.04),Vector3(0.08,0.025,0.08),Color("4d7741"))
		"fish":
			ball(Vector3(0,0.02,-0.04),Vector3(0.27,0.10,0.12),tint)
			var tail:=block(Vector3(-0.15,0.02,-0.04),Vector3(0.07,0.11,0.035),tint.darkened(0.15))
			tail.rotation.z=0.25
			ball(Vector3(0.09,0.045,0.009),Vector3(0.025,0.025,0.025),Color("202b31"))
		"eggs":
			ball(Vector3(-0.035,0.025,-0.04),Vector3(0.085,0.12,0.085),tint)
			ball(Vector3(0.045,0.015,-0.03),Vector3(0.085,0.12,0.085),tint.darkened(0.06))
		"raw_meat":
			ball(Vector3(0,0.025,-0.04),Vector3(0.21,0.09,0.17),tint)
			ball(Vector3(0.01,0.065,-0.04),Vector3(0.12,0.018,0.09),tint.lightened(0.25))
		"hide":
			block(Vector3(0,0.02,-0.04),Vector3(0.22,0.035,0.18),tint)
			block(Vector3(0,0.055,-0.04),Vector3(0.16,0.035,0.12),tint.darkened(0.12))
		"milk", "water", "clean_water":
			cylinder(Vector3(0,0.03,-0.04),0.06,0.17,tint)
			cylinder(Vector3(0,0.125,-0.04),0.035,0.035,tint)
			cylinder(Vector3(0,0.15,-0.04),0.04,0.015,Color("608497"))
