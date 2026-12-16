extends RefCounted
## Authored interiors. Selected original fixtures can contain finite site supplies.
## Dimensions are fixed envelopes used by collision and navigation, independent of assets.
const CABINS := [0,1,2,3,8]
const ASSET_ROOT := "res://assets/furniture/"
const MOTION=preload("res://game/fixture_motion.gd")
const STOCK=preload("res://game/fixture_stock.gd")
const PROP_ROOT := "res://assets/survival/"
const BED_HEIGHT: float=0.96
const BED_CLEARANCE: float=0.56
const BED_DECK_HEIGHT: float=0.80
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

# The original bed mesh has a very low frame. Raise and vertically fit the
# original model on four extensions, with a separate mattress/headboard shape.
# The reserved X/Z footprint and stable fixture index are unchanged.
static func raised_bed_cavity(body: StaticBody3D,size: Vector3) -> void:
	var deck: CollisionShape3D=body.get_child(0)
	var deck_shape:=BoxShape3D.new()
	deck_shape.size=Vector3(size.x,BED_DECK_HEIGHT-BED_CLEARANCE,size.z)
	deck.shape=deck_shape
	deck.position.y=(BED_DECK_HEIGHT+BED_CLEARANCE-size.y)*0.5
	var head:=CollisionShape3D.new()
	var head_shape:=BoxShape3D.new()
	head_shape.size=Vector3(size.x,BED_HEIGHT-BED_DECK_HEIGHT,size.z*0.10)
	head.shape=head_shape
	body.add_child(head)
	head.position=Vector3(0,(BED_HEIGHT+BED_DECK_HEIGHT-size.y)*0.5,-size.z*0.45)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			var leg:=CollisionShape3D.new()
			var shape:=BoxShape3D.new()
			shape.size=Vector3(0.14,BED_CLEARANCE,0.14)
			leg.shape=shape
			body.add_child(leg)
			leg.position=Vector3(x*(size.x*0.5-0.08),(BED_CLEARANCE-size.y)*0.5,z*(size.z*0.5-0.08))
	body.set_meta("crawl_cover",true)
	body.set_meta("crawl_clearance",BED_CLEARANCE)

static func render_bed_supports(world,body: StaticBody3D,size: Vector3) -> void:
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			world.box(body,Vector3(x*(size.x*0.5-0.08),(BED_CLEARANCE-size.y)*0.5,z*(size.z*0.5-0.08)),Vector3(0.14,BED_CLEARANCE,0.14),Color("655f50"))

static func render(world, parent: Node3D, site_id: int) -> void:
	render_items(world,parent,furniture(site_id))

static func render_items(world, parent: Node3D, items: Array[Dictionary]) -> void:
	for index in range(items.size()):
		var item: Dictionary=items[index]
		var at: Vector3=item.at
		var size: Vector3=item.size
		var raised_bed: bool=item.asset=="bedSingle.glb" and size.x>=1.2 and size.z>=1.8
		if raised_bed: size.y=BED_HEIGHT
		# Same solid/navigation bounds in headless and graphical sessions.
		# Parent original art to its existing collision body so the exact
		# surface hit can select and highlight the actual fixture.
		var center := at+Vector3.UP*size.y*0.5
		var body: StaticBody3D=world.collider(parent,center,size)
		body.name="SiteFixture_%d" % index
		if raised_bed: raised_bed_cavity(body,size)
		elif item.asset=="table.glb" and size.y>=0.75 and size.x>=1.2 and size.z>=0.8: table_cavity(body,size)
		body.set_meta("site_fixture_index",index)
		if FIXTURE_LABELS.has(item.asset):
			body.set_meta("site_fixture_label",FIXTURE_LABELS[item.asset])
			body.set_meta("site_fixture_asset",str(item.asset))
		world.mark_solid(parent.position+center,size)
		body.set_meta("fixture_bounds",world.building_bounds.back())
		if item.has("loose"): body.set_meta("surface_y",size.y*0.5)
		if world.network.dedicated: continue
		var base: Vector3=Vector3.DOWN*size.y*0.5
		if raised_bed: base.y+=BED_CLEARANCE
		var model: Node3D=world.model(body,ASSET_ROOT+str(item.asset),base,size.y)
		if is_instance_valid(model):
			var dimensions: Vector3=model.get_meta("model_size",size)
			if raised_bed:
				model.scale=Vector3(size.x/maxf(dimensions.x,0.001),(size.y-BED_CLEARANCE)/maxf(dimensions.y,0.001),size.z/maxf(dimensions.z,0.001))
				render_bed_supports(world,body,size)
				continue
			# Uniformly shrink to the reserved footprint; never intrude into the aisle.
			var factor := minf(1.0,minf(size.x/maxf(dimensions.x,0.001),size.z/maxf(dimensions.z,0.001)))
			model.scale*=factor
			if item.has("loose"): body.set_meta("surface_y",base.y+dimensions.y*factor)
			MOTION.attach(body,model,str(item.asset))
			if FIXTURE_LABELS.has(item.asset): body.set_meta("fixture_model",model)
			# Keep the surface prop on the actual scaled model, not the invisible envelope.
			if not str(item.prop).is_empty():
				var decoration: Node3D=world.model(body,PROP_ROOT+str(item.prop),base+Vector3.UP*dimensions.y*factor,0.25,0.30)
				if is_instance_valid(decoration) and str(item.prop) in STOCK.STOCK_DECOR: body.set_meta("fixture_stock_decoration",decoration)
		else:
			if raised_bed:
				render_bed_supports(world,body,size)
				world.box(body,Vector3(0,(BED_DECK_HEIGHT+BED_CLEARANCE-size.y)*0.5,0),Vector3(size.x,BED_DECK_HEIGHT-BED_CLEARANCE,size.z),Color("817b6e"))
				world.box(body,Vector3(0,(BED_HEIGHT+BED_DECK_HEIGHT-size.y)*0.5,-size.z*0.45),Vector3(size.x,BED_HEIGHT-BED_DECK_HEIGHT,size.z*0.10),Color("655f50"))
			elif body.get_meta("crawl_cover",false):
				world.box(body,Vector3(0,(size.y-0.14)*0.5,0),Vector3(size.x,0.14,size.z),Color("716554"))
				for x in [-1.0,1.0]:
					for z in [-1.0,1.0]:
						world.box(body,Vector3(x*(size.x*0.5-0.08),-0.07,z*(size.z*0.5-0.08)),Vector3(0.12,size.y-0.14,0.12),Color("716554"))
			else: world.box(body,Vector3.ZERO,size,Color("716554"))
