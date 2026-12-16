extends RefCounted
## Render-only meshes. Shared geometry, never imported scene scripts or colliders.
const ART=preload("res://game/furniture_art.gd")
const ROOT: String="res://assets/survival/"
const PICK: String="res://assets/tools/mining_pick_head.obj"
const HELD := {
	"wood":["WoodLog",0.32],
	"fuel":["GasCan",0.235],
	"food":["Can_Closed",0.16],
	"milk":["WaterBottle_3",0.225],
	"water":["WaterBottle_2",0.24],
	"clean_water":["WaterBottle_1",0.24]
}
const TIERS := [Color("a16e48"),Color("797671"),Color("adbbc1"),Color("65819b")]
static var cache: Dictionary={}
static var finishes: Dictionary={}

# These pack models have one mesh each. Preserve its import transform. Use
# actual vertices for fitting, since transformed FBX boxes can be oversized.
static func record(name: String,section: String="") -> Dictionary:
	var key:=name+"/"+section
	if cache.has(key): return cache[key]
	var path:=ROOT+name+".fbx"
	if not ResourceLoader.exists(path): return {}
	var packed:=load(path) as PackedScene
	if packed==null: return {}
	var source:=packed.instantiate()
	var entries: Array=[]
	ART.collect_original(source,Transform3D.IDENTITY,entries)
	source.free()
	if entries.size()!=1: return {}
	var entry: Dictionary=entries[0]
	var original: Mesh=entry.mesh
	var mesh: Mesh=original if section.is_empty() else ArrayMesh.new()
	var materials: Array[Material]=[]
	var bounds:=AABB()
	var first:=true
	for i in range(original.get_surface_count()):
		var mat: Material=entry.materials[i]
		var label: String=mat.resource_name if mat else ""
		if section=="handle" and label!="DarkWood": continue
		if section=="head" and label=="DarkWood": continue
		if section=="flame" and label!="Fire": continue
		var arrays:=original.surface_get_arrays(i)
		if not section.is_empty():
			(mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		materials.append(mat)
		for vertex in arrays[Mesh.ARRAY_VERTEX]:
			var point: Vector3=entry.pose*vertex
			if first: bounds=AABB(point,Vector3.ZERO)
			else: bounds=bounds.expand(point)
			first=false
	if first: return {}
	cache[key]={"mesh":mesh,"materials":materials,"pose":entry.pose,"bounds":bounds,"path":path}
	return cache[key]

static func finish(color: Color,metal: bool=false) -> StandardMaterial3D:
	var key:=color.to_html()+str(metal)
	if not finishes.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.roughness=0.48 if metal else 0.84
		mat.metallic=0.48 if metal else 0.0
		finishes[key]=mat
	return finishes[key]

static func display(parent: Node3D,data: Dictionary,frame: Transform3D) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=data.mesh
	node.transform=frame*data.pose
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("source_model",data.path)
	for i in range(data.materials.size()):
		if data.materials[i]!=null: node.set_surface_override_material(i,data.materials[i])
	parent.add_child(node)
	return node

static func centered(parent: Node3D,name: String,span: float,at: Vector3,section: String="") -> MeshInstance3D:
	var data:=record(name,section)
	if data.is_empty(): return null
	var bounds: AABB=data.bounds
	var scale_factor: float=span/bounds.size[bounds.size.max_axis_index()]
	var frame:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),at-bounds.get_center()*scale_factor)
	var node:=display(parent,data,frame)
	node.set_meta("model_size",bounds.size*scale_factor)
	return node

# Place a prop by the center of its base, optionally lying on its back.
static func on_surface(parent: Node3D,name: String,span: float,base: Vector3,flat: bool=false) -> void:
	var node:=centered(parent,name,span,Vector3.ZERO)
	if node==null: return
	var size: Vector3=node.get_meta("model_size")
	if flat: node.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3.ZERO)*node.transform
	node.position+=base+Vector3.UP*0.5*(size.z if flat else size.y)

static func held(parent: Node3D,kind: String,opened: bool=false) -> bool:
	if kind=="medkit" and opened:
		return centered(parent,"FirstAidKit",0.235,Vector3(0,-0.02,-0.035))!=null
	if not HELD.has(kind): return false
	var name: String=HELD[kind][0]
	if opened and kind=="food": name="Can_Open"
	var span: float=HELD[kind][1]
	var center:=Vector3(0,-0.095+span*0.43,-0.035)
	if kind=="wood": center.y=-0.058
	if kind in ["milk","water","clean_water","fuel"]: center.z=-0.016
	var node:=centered(parent,name,span,center)
	if node==null: return false
	# Distinguish the bottles even when seen side by side in storage.
	if kind in ["milk","water","clean_water"]:
		var colors: Dictionary={"milk":Color("efe7cd"),"water":Color("968763"),"clean_water":Color("73b9d6")}
		node.set_surface_override_material(0,finish(colors[kind]))
	return true

static func head(parent: Node3D,axe: bool,tier: int,at: Vector3,span: float) -> MeshInstance3D:
	var node: MeshInstance3D
	if axe:
		node=centered(parent,"Axe_Small" if tier<2 else "Axe",span,at,"head")
		if node==null: return null
		var data:=record("Axe_Small" if tier<2 else "Axe","head")
		for i in range(data.materials.size()):
			var edge: bool=data.materials[i]!=null and data.materials[i].resource_name=="LightGrey"
			var color: Color=TIERS[tier].lightened(0.23) if edge else TIERS[tier]
			if tier==2 and not edge: continue # Keep the original red finish.
			node.set_surface_override_material(i,finish(color,tier>=2))
	else:
		if not ResourceLoader.exists(PICK): return null
		var mesh:=load(PICK) as Mesh
		if mesh==null: return null
		node=MeshInstance3D.new()
		node.mesh=mesh
		node.material_override=finish(TIERS[tier],tier>=2)
		node.set_meta("source_model",PICK)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position=at
		node.scale=Vector3.ONE*(span/mesh.get_aabb().size.x)
		parent.add_child(node)
	node.name="ToolHead"
	return node

# Local origin is the palm on the curved wooden handle. The authored head
# and handle retain their relative alignment when a tool is turned or dropped.
static func tool(parent: Node3D,axe: bool,tier: int) -> Node3D:
	var variant: String="Axe_Small" if axe and tier<2 else "Axe"
	var handle:=record(variant,"handle")
	if handle.is_empty(): return null
	var tool_root:=Node3D.new()
	tool_root.name="HarvestTool"
	var bounds: AABB=handle.bounds
	var height: float=(0.36 if tier<2 else 0.43) if axe else 0.44
	var factor:=height/bounds.size.y
	var palm:=bounds.get_center()
	palm.y=bounds.position.y+bounds.size.y*0.29
	palm.x+=bounds.size.x*0.09
	var frame:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),-palm*factor)
	var grip:=display(tool_root,handle,frame)
	grip.name="ToolHandle"
	var tip: MeshInstance3D
	if axe:
		var source:=record(variant,"head")
		if not source.is_empty():
			var cap: AABB=source.bounds
			tip=head(tool_root,true,tier,frame*cap.get_center(),cap.size[cap.size.max_axis_index()]*factor)
	else:
		tip=head(tool_root,false,tier,Vector3(-0.008,height*0.71-0.008,0),0.405)
	if tip==null:
		tool_root.free()
		return null
	tool_root.set_meta("tier",tier)
	tool_root.set_meta("tool_kind","axe" if axe else "pick")
	parent.add_child(tool_root)
	return tool_root

static func flat_tool(parent: Node3D,axe: bool,tier: int,at: Vector3,span: float) -> bool:
	var model:=tool(parent,axe,tier)
	if model==null: return false
	model.rotation=Vector3(PI/2,PI/2,0)
	var bounds:=AABB()
	for child in model.get_children():
		var box: AABB=model.transform*child.transform*child.get_aabb()
		bounds=box if not bounds.has_volume() else bounds.merge(box)
	var fit: float=span/bounds.size.x
	model.scale=Vector3.ONE*fit
	model.position=at-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*fit
	return true

# A loose stack uses the same model as the hand, but sits on the floor.
static func rest_on_floor(prop: Node3D) -> void:
	var bottom: float=INF
	for mesh in prop.find_children("*","MeshInstance3D",true,false):
		var local: Transform3D=prop.global_transform.affine_inverse()*mesh.global_transform
		var box: AABB=local*mesh.get_aabb()
		bottom=minf(bottom,box.position.y)
	if is_finite(bottom): prop.position.y=0.008-bottom
