extends RefCounted
## Authored interiors. Selected original fixtures can contain finite site supplies.
## Dimensions are fixed envelopes used by collision and navigation, independent of assets.
const CABINS := [0,1,2,3,8]
const ASSET_ROOT := "res://assets/furniture/"
const PROP_ROOT := "res://assets/survival/"
const FIXTURE_LABELS := {
	"desk.glb":"Gavetas da mesa",
	"bookcaseOpen.glb":"Estante",
	"cardboardBoxClosed.glb":"Caixa de papelão",
	"kitchenCabinet.glb":"Armário",
	"kitchenFridge.glb":"Geladeira",
	"table.glb":"Mesa de suprimentos"
}

static func entry(asset: String, x: float, z: float, size: Vector3, prop: String="") -> Dictionary:
	return {"asset":asset,"at":Vector3(x,0.08,z),"size":size,"prop":prop}

static func furniture(site_id: int) -> Array[Dictionary]:
	match site_id:
		0: # Workshop: work table, tool rack, spare parts.
			return [entry("desk.glb",-1.95,-1.65,Vector3(1.45,0.85,0.85),"GasCan.fbx"),entry("bookcaseOpen.glb",1.95,-1.65,Vector3(0.9,1.8,0.65)),entry("cardboardBoxClosed.glb",1.95,0.5,Vector3(0.8,0.65,0.8))]
		1: # Depot: shelving and cartons.
			return [entry("bookcaseOpen.glb",-1.95,-1.65,Vector3(1.0,1.8,0.75)),entry("bookcaseOpen.glb",1.95,-1.65,Vector3(1.0,1.8,0.75)),entry("cardboardBoxClosed.glb",-1.95,0.55,Vector3(0.85,0.8,0.85)),entry("cardboardBoxClosed.glb",1.95,0.55,Vector3(0.85,0.65,0.85))]
		2: # Temporary camp: bed, table, supplies.
			return [entry("bedSingle.glb",-1.95,-0.8,Vector3(1.35,0.8,2.15)),entry("table.glb",1.95,-1.6,Vector3(1.45,0.75,0.85),"Can_Open.fbx"),entry("chair.glb",1.95,0.25,Vector3(0.65,1.0,0.65))]
		3: # Aid station: treatment bed, medical cabinet, desk.
			return [entry("bedSingle.glb",-1.95,-0.8,Vector3(1.35,0.8,2.15)),entry("desk.glb",1.95,-1.6,Vector3(1.45,0.85,0.85),"FirstAidKit_Hard.fbx"),entry("kitchenCabinet.glb",1.95,0.55,Vector3(0.85,0.9,0.85))]
		8: # Grocery: shelves and counter.
			return [entry("bookcaseOpen.glb",-1.95,-1.65,Vector3(1.0,1.8,0.75)),entry("bookcaseOpen.glb",1.95,-1.65,Vector3(1.0,1.8,0.75)),entry("kitchenCabinet.glb",-1.95,0.55,Vector3(1.05,0.95,0.85),"Can_Closed.fbx"),entry("table.glb",1.95,0.55,Vector3(1.45,0.75,0.85),"WaterBottle_1.fbx")]
	return []

static func footprint(item: Dictionary) -> Rect2:
	var p: Vector3=item.at
	var s: Vector3=item.size
	return Rect2(Vector2(p.x-s.x*0.5,p.z-s.z*0.5),Vector2(s.x,s.z))

# Preserve the original fixture body/index for loot and interaction rays, but
# tables need a genuine under-table cavity. The zombie grid retains the full
# footprint: standing zombies cannot fit beneath the tabletop.
static func table_cavity(body: StaticBody3D,size: Vector3) -> void:
	var top: CollisionShape3D=body.get_child(0)
	var top_shape:=BoxShape3D.new()
	var thickness: float=0.14
	top_shape.size=Vector3(size.x,thickness,size.z)
	top.shape=top_shape
	top.position.y=(size.y-thickness)*0.5
	var leg_height: float=size.y-thickness
	var leg_size:=Vector3(0.12,leg_height,0.12)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			var leg:=CollisionShape3D.new()
			var shape:=BoxShape3D.new()
			shape.size=leg_size
			leg.shape=shape
			body.add_child(leg)
			leg.position=Vector3(x*(size.x*0.5-0.08),-thickness*0.5,z*(size.z*0.5-0.08))
	body.set_meta("crawl_cover",true)

static func render(world, parent: Node3D, site_id: int) -> void:
	render_items(world,parent,furniture(site_id))

static func render_items(world, parent: Node3D, items: Array[Dictionary]) -> void:
	for index in range(items.size()):
		var item: Dictionary=items[index]
		var at: Vector3=item.at
		var size: Vector3=item.size
		# Same solid/navigation bounds in headless and graphical sessions.
		# Parent original art to its existing collision body so the exact
		# surface hit can select and highlight the actual fixture.
		var center := at+Vector3.UP*size.y*0.5
		var body: StaticBody3D=world.collider(parent,center,size)
		body.name="SiteFixture_%d" % index
		if item.asset=="table.glb" and size.y>=0.75 and size.x>=1.2 and size.z>=0.8: table_cavity(body,size)
		body.set_meta("site_fixture_index",index)
		if FIXTURE_LABELS.has(item.asset):
			body.set_meta("site_fixture_label",FIXTURE_LABELS[item.asset])
		world.mark_solid(parent.position+center,size)
		if world.network.dedicated: continue
		var base: Vector3=Vector3.DOWN*size.y*0.5
		var model: Node3D=world.model(body,ASSET_ROOT+str(item.asset),base,size.y)
		if is_instance_valid(model):
			var dimensions: Vector3=model.get_meta("model_size",size)
			# Uniformly shrink to the reserved footprint; never intrude into the aisle.
			var factor := minf(1.0,minf(size.x/maxf(dimensions.x,0.001),size.z/maxf(dimensions.z,0.001)))
			model.scale*=factor
			# Keep the surface prop on the actual scaled model, not the invisible envelope.
			if not str(item.prop).is_empty():
				world.model(body,PROP_ROOT+str(item.prop),base+Vector3.UP*dimensions.y*factor,0.25,0.30)
		else:
			if body.get_meta("crawl_cover",false):
				world.box(body,Vector3(0,(size.y-0.14)*0.5,0),Vector3(size.x,0.14,size.z),Color("716554"))
				for x in [-1.0,1.0]:
					for z in [-1.0,1.0]:
						world.box(body,Vector3(x*(size.x*0.5-0.08),-0.07,z*(size.z*0.5-0.08)),Vector3(0.12,size.y-0.14,0.12),Color("716554"))
			else: world.box(body,Vector3.ZERO,size,Color("716554"))
