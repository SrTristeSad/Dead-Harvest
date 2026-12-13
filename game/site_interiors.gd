extends RefCounted
## Authored interior layouts for new worlds. Furniture is scenery, not storage.
## Dimensions are fixed envelopes used by collision and navigation, independent of assets.
const CABINS := [0,1,2,3,8]
const ASSET_ROOT := "res://assets/furniture/"
const PROP_ROOT := "res://assets/survival/"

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

static func render(world, parent: Node3D, site_id: int) -> void:
	render_items(world,parent,furniture(site_id))

static func render_items(world, parent: Node3D, items: Array[Dictionary]) -> void:
	for item in items:
		var at: Vector3=item.at
		var size: Vector3=item.size
		# Same solid/navigation bounds in headless and graphical sessions.
		var center := at+Vector3.UP*size.y*0.5
		world.collider(parent,center,size)
		world.mark_solid(parent.position+center,size)
		if world.network.dedicated: continue
		var model: Node3D=world.model(parent,ASSET_ROOT+str(item.asset),at,size.y)
		if is_instance_valid(model):
			var dimensions: Vector3=model.get_meta("model_size",size)
			# Uniformly shrink to the reserved footprint; never intrude into the aisle.
			var factor := minf(1.0,minf(size.x/maxf(dimensions.x,0.001),size.z/maxf(dimensions.z,0.001)))
			model.scale*=factor
			# Keep the surface prop on the actual scaled model, not the invisible envelope.
			if not str(item.prop).is_empty():
				world.model(parent,PROP_ROOT+str(item.prop),at+Vector3.UP*dimensions.y*factor,0.25,0.30)
		else:
			world.box(parent,center,size,Color("716554"))
