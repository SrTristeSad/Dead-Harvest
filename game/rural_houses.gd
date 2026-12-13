extends RefCounted
## Residential ruins for exploration layout 7. No player-built furniture or extra save state.
const INTERIORS = preload("res://game/site_interiors.gd")
const IDS := [9,10]
const WIDTH := 8.4
const DEPTH := 7.6
const HEIGHT := 2.8
const THICK := 0.22
const DOOR_WIDTH := 2.0
const LOOT_AT := Vector3(0,0,-2.45)

static func wall(at: Vector3, size: Vector3, nav: bool=true) -> Dictionary:
	return {"at":at,"size":size,"nav":nav}

static func wall_parts() -> Array[Dictionary]:
	var result: Array[Dictionary]=[
		wall(Vector3(0,1.4,-3.8),Vector3(WIDTH,HEIGHT,THICK)),
		wall(Vector3(0,2.5,3.8),Vector3(DOOR_WIDTH,0.6,THICK),false),
		wall(Vector3(0,2.5,0),Vector3(DOOR_WIDTH,0.6,THICK),false)
	]
	for side in [-1.0,1.0]:
		result.append(wall(Vector3(side*4.1,1.4,0),Vector3(THICK,HEIGHT,DEPTH)))
		# Open central passage between the living area and the bedroom.
		result.append(wall(Vector3(side*2.55,1.4,0),Vector3(3.1,HEIGHT,THICK)))
		# Front window opening between the solid jambs, sill and lintel.
		result.append(wall(Vector3(side*1.325,1.4,3.8),Vector3(0.65,HEIGHT,THICK)))
		result.append(wall(Vector3(side*3.775,1.4,3.8),Vector3(0.85,HEIGHT,THICK)))
		result.append(wall(Vector3(side*2.5,0.475,3.8),Vector3(1.7,0.95,THICK)))
		result.append(wall(Vector3(side*2.5,2.4,3.8),Vector3(1.7,0.8,THICK),false))
	return result

static func furniture(site_id: int) -> Array[Dictionary]:
	match site_id:
		9:
			# Living room / kitchen in front, bedroom and desk in back.
			return [
				INTERIORS.entry("loungeSofa.glb",-2.65,2.35,Vector3(1.9,0.85,0.9)),
				INTERIORS.entry("tableCoffee.glb",-2.65,1.05,Vector3(1.0,0.5,0.65)),
				INTERIORS.entry("kitchenCabinet.glb",2.65,2.55,Vector3(1.65,0.9,0.75),"Can_Closed.fbx"),
				INTERIORS.entry("kitchenFridge.glb",2.8,1.05,Vector3(0.75,1.7,0.75)),
				INTERIORS.entry("bedSingle.glb",-2.6,-2.1,Vector3(1.4,0.85,2.1)),
				INTERIORS.entry("desk.glb",2.6,-2.7,Vector3(1.45,0.85,0.85),"Radio.fbx"),
				INTERIORS.entry("bookcaseOpen.glb",2.7,-1.05,Vector3(0.85,1.65,0.65))
			]
		10:
			# Farm family residence: dining area, kitchen and two beds.
			return [
				INTERIORS.entry("table.glb",-2.65,2.5,Vector3(1.65,0.75,0.9),"WaterBottle_1.fbx"),
				INTERIORS.entry("chair.glb",-2.65,1.25,Vector3(0.65,0.95,0.65)),
				INTERIORS.entry("kitchenCabinet.glb",2.65,2.55,Vector3(1.65,0.9,0.75)),
				INTERIORS.entry("kitchenFridge.glb",2.8,1.05,Vector3(0.75,1.7,0.75)),
				INTERIORS.entry("bedSingle.glb",-2.6,-2.1,Vector3(1.4,0.85,2.1)),
				INTERIORS.entry("bedSingle.glb",2.6,-2.1,Vector3(1.4,0.85,2.1))
			]
	return []

static func render(world, parent: Node3D, site_id: int) -> void:
	var tint := Color("a49b86") if site_id==9 else Color("7f8c77")
	var roof_tint := Color("66544b") if site_id==9 else Color("454e50")
	for section in wall_parts():
		var at: Vector3=section.at
		var size: Vector3=section.size
		var material := Color("c3b8a3") if is_zero_approx(at.z) and size.x>1.0 else tint
		world.box(parent,at,size,material,true)
		if section.nav: world.mark_solid(parent.position+at,size)
	# Keep the ground walkable; floor and threshold are thin visual finishes.
	world.box(parent,Vector3(0,0.04,0),Vector3(WIDTH,0.08,DEPTH),Color("8a7964"))
	world.box(parent,Vector3(0,0.04,4.4),Vector3(2.4,0.08,0.95),Color("77756c"))
	# Two sloping solid roof panels. Never rasterize overhead geometry into ground navigation.
	for side in [-1.0,1.0]:
		var panel: Node3D=world.box(parent,Vector3(side*2.15,3.52,0),Vector3(4.7,0.20,8.5),roof_tint,true)
		panel.rotation.z=-side*deg_to_rad(18.0)
	# Stepped gables close the visible front and rear under the roof.
	for z in [-3.8,3.8]:
		for i in range(5):
			var y: float=2.91+float(i)*0.26
			var width: float=maxf(0.6,8.0-float(i)*1.48)
			world.box(parent,Vector3(0,y,z),Vector3(width,0.27,THICK),tint)
	# Distinct window frames, with no obstruction in the central entrance.
	for side in [-1.0,1.0]:
		world.box(parent,Vector3(side*2.5,0.95,3.95),Vector3(1.86,0.09,0.22),Color("d0c4af"))
		world.box(parent,Vector3(side*2.5,2.0,3.95),Vector3(1.86,0.09,0.22),Color("d0c4af"))
		for dx in [-0.85,0.85]:
			world.box(parent,Vector3(side*2.5+dx,1.48,3.95),Vector3(0.10,1.1,0.17),Color("d0c4af"))
	INTERIORS.render_items(world,parent,furniture(site_id))
