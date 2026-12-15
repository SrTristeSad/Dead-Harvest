extends Node
## Cosmetic stock, derived exclusively from the existing linked crate.
## The native GLB coordinates keep objects on actual shelves/drawer bottoms.
const HELD=preload("res://game/held_resource.gd")
const LOOT=preload("res://game/loot.gd")
const MOTION=preload("res://game/fixture_motion.gd")
const MAX_PROPS: int=6
const ASSETS := ["desk.glb","kitchenCabinet.glb","kitchenFridge.glb","bookcaseOpen.glb","table.glb","cardboardBoxClosed.glb"]
const STOCK_DECOR := ["GasCan.fbx","Can_Open.fbx","Can_Closed.fbx","FirstAidKit_Hard.fbx","WaterBottle_1.fbx","Battery_Big.fbx"]
var asset: String=""
var model: Node3D
var main: MeshInstance3D
var native_root: Node3D
var drawer_root: Node3D
var props_root: Node3D
var open_box: Node3D
var payload: Dictionary={}
var props: Array[Node3D]=[]
var opened: bool=false
var rebuilds: int=0

static func for_fixture(body: Node3D) -> Node:
	return body.get_node_or_null("FixtureStock") if is_instance_valid(body) else null

static func reserve(body: StaticBody3D) -> void:
	if not is_instance_valid(body) or not body.has_meta("fixture_stock_decoration"): return
	var decor: Variant=body.get_meta("fixture_stock_decoration")
	if is_instance_valid(decor): decor.hide()

static func ensure(body: StaticBody3D) -> Node:
	if not is_instance_valid(body): return null
	reserve(body)
	var existing: Node=for_fixture(body)
	if is_instance_valid(existing): return existing
	if not body.has_meta("fixture_model"): return null
	var art: Variant=body.get_meta("fixture_model")
	var asset_name: String=str(body.get_meta("site_fixture_asset",""))
	if not is_instance_valid(art) or asset_name not in ASSETS: return null
	var primary: MeshInstance3D
	var largest: float=0.0
	for candidate in art.find_children("*","MeshInstance3D",true,false):
		var size: Vector3=candidate.get_aabb().size
		var volume: float=size.x*size.y*size.z
		if volume>largest:
			largest=volume
			primary=candidate
	if not is_instance_valid(primary): return null
	var controller=load("res://game/fixture_stock.gd").new()
	controller.name="FixtureStock"
	controller.asset=asset_name
	controller.model=art
	controller.main=primary
	body.add_child(controller)
	controller.native_root=Node3D.new()
	controller.native_root.name="StockNative"
	primary.get_parent().add_child(controller.native_root)
	controller.native_root.transform=primary.transform
	if asset_name=="desk.glb":
		var motion=MOTION.for_fixture(body)
		if is_instance_valid(motion) and not motion.parts.is_empty():
			var drawer: Node3D=motion.parts[0].node
			controller.drawer_root=Node3D.new()
			controller.drawer_root.name="DrawerStock"
			drawer.add_child(controller.drawer_root)
	if asset_name=="cardboardBoxClosed.glb": controller.make_box()
	return controller

# At most six representatives. First give each visible resource type one
# representative, then spend remaining slots round-robin. Each representative
# accounts for a positive share of the exact amount of its resource.
static func plan(raw: Dictionary) -> Array[Dictionary]:
	var clean: Dictionary=LOOT.contents(raw)
	var groups: Array[Dictionary]=[]
	var remaining: Dictionary={}
	for key in LOOT.KEYS:
		if not clean.has(key) or not HELD.COLORS.has(key): continue
		if groups.size()>=MAX_PROPS: break
		groups.append({"kind":key,"amount":1})
		remaining[key]=int(clean[key])-1
	while groups.size()<MAX_PROPS:
		var changed: bool=false
		for key in remaining:
			if groups.size()>=MAX_PROPS: break
			if int(remaining[key])<=0: continue
			groups.append({"kind":key,"amount":1})
			remaining[key]-=1
			changed=true
		if not changed: break
	for group in groups:
		var key: String=group.kind
		if int(remaining.get(key,0))<=0: continue
		group.amount+=int(remaining[key])
		remaining[key]=0
	return groups

static func slot(asset_name: String,index: int,desktop: bool=false) -> Dictionary:
	var col: int=index%3
	var row: int=floori(float(index)/3.0)
	var at: Vector3
	var fit: Vector3
	match asset_name:
		"desk.glb":
			if desktop:
				at=Vector3(0.15+float(col)*0.21,0.3845,-0.28+float(row)*0.18)
				fit=Vector3(0.17,0.22,0.15)
			else:
				at=Vector3(0.055+float(index%2)*0.087,0.0105,0.044+float(floori(float(index)/2.0))*0.037)
				fit=Vector3(0.060,0.032,0.030)
		"kitchenCabinet.glb":
			at=Vector3(0.091+float(col)*0.124,0.0855+float(row)*0.153,-0.18)
			fit=Vector3(0.108,0.113,0.18)
		"kitchenFridge.glb":
			at=Vector3(0.091+float(col)*0.124,0.0875 if row==0 else 0.7175,-0.135)
			fit=Vector3(0.108,0.155,0.17)
		"bookcaseOpen.glb":
			at=Vector3(0.109+float(index%2)*0.182,0.1305+float(floori(float(index)/2.0))*0.24,-0.115)
			fit=Vector3(0.138,0.18,0.17)
		"table.glb":
			at=Vector3(0.15+float(col)*0.27,0.3272,-0.32+float(row)*0.20)
			fit=Vector3(0.20,0.23,0.16)
		_:
			at=Vector3(0.06+float(index%2)*0.092,0.013,-0.166+float(floori(float(index)/2.0))*0.058)
			fit=Vector3(0.075,0.17,0.047)
	return {"at":at,"fit":fit}

func make_box() -> void:
	open_box=Node3D.new()
	open_box.name="OpenCarton"
	native_root.add_child(open_box)
	var cardboard:=Color("927b54")
	panel(Vector3(0.106,0.006,-0.106),Vector3(0.212,0.012,0.212),cardboard.darkened(0.1))
	for x in [0.006,0.206]:
		panel(Vector3(x,0.116,-0.106),Vector3(0.012,0.22,0.212),cardboard)
	for z in [-0.206,-0.006]:
		panel(Vector3(0.106,0.116,z),Vector3(0.188,0.22,0.012),cardboard.lightened(0.04))
	# Folded outward flaps keep the opening clear and preserve the closed
	# carton model for the ordinary idle state.
	for side in [-1.0,1.0]:
		var flap:=panel(Vector3(0.106+side*0.135,0.214,-0.106),Vector3(0.064,0.009,0.206),cardboard.lightened(0.08))
		flap.rotation.z=-side*0.30
		var end:=panel(Vector3(0.106,0.214,-0.106+side*0.135),Vector3(0.188,0.009,0.064),cardboard.lightened(0.06))
		end.rotation.x=side*0.30
	open_box.hide()

func panel(at: Vector3,size: Vector3,tint: Color) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=size
	mesh.mesh=shape
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=0.96
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	open_box.add_child(mesh)
	mesh.position=at
	return mesh

func set_open(value: bool) -> void:
	opened=value
	if is_instance_valid(open_box):
		open_box.visible=value
		main.visible=not value
		if is_instance_valid(props_root): props_root.visible=value

func sync(raw: Dictionary) -> void:
	var clean: Dictionary=LOOT.contents(raw)
	if clean==payload and is_instance_valid(props_root): return
	payload=clean
	rebuilds+=1
	props.clear()
	if is_instance_valid(props_root):
		props_root.hide()
		props_root.get_parent().remove_child(props_root)
		props_root.queue_free()
	var desktop: bool=asset=="desk.glb" and (payload.has("fuel") or not is_instance_valid(drawer_root))
	var parent: Node3D=drawer_root if asset=="desk.glb" and not desktop else native_root
	props_root=Node3D.new()
	props_root.name="StockContents"
	parent.add_child(props_root)
	var groups: Array[Dictionary]=plan(payload)
	for index in range(groups.size()):
		var group: Dictionary=groups[index]
		var placement: Dictionary=slot(asset,index,desktop)
		var prop:=HELD.new()
		props_root.add_child(prop)
		prop.configure(group.kind)
		var bounds:=AABB()
		var found: bool=false
		for mesh in prop.find_children("*","MeshInstance3D",true,false):
			var local: AABB=(prop.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
			bounds=bounds.merge(local) if found else local
			found=true
		if not found:
			prop.queue_free()
			continue
		var fit: Vector3=placement.fit
		var factor: float=minf(1.0,minf(fit.x/maxf(bounds.size.x,0.001),minf(fit.y/maxf(bounds.size.y,0.001),fit.z/maxf(bounds.size.z,0.001))))
		prop.scale=Vector3.ONE*factor
		prop.position=Vector3(placement.at)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
		prop.set_meta("stock_kind",group.kind)
		prop.set_meta("stock_amount",group.amount)
		prop.set_meta("stock_slot",placement)
		props.append(prop)
	set_open(opened)
