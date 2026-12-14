extends RefCounted
## Two distinct community buildings, within the settlement's existing 10 x 10 m reservation.
## Scenery uses the original models; walls, pumps and roofs share physical collision with their visuals.
const FINISH = preload("res://game/site_finish.gd")
const INTERIORS = preload("res://game/site_interiors.gd")
const FUEL_STATION := 11
const SCHOOL := 12
const IDS := [FUEL_STATION,SCHOOL]
const ENTRY := Vector3(0,0,5.25)
const LOOT_AT := Vector3(0,0,-2.75)

static func section(at: Vector3,size: Vector3,tint: Color,nav: bool=true,roof: bool=false) -> Dictionary:
	return {"at":at,"size":size,"tint":tint,"nav":nav,"roof":roof}

static func parts(site_id: int) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if site_id==FUEL_STATION:
		var wall := Color("8c9590")
		var trim := Color("5e6664")
		result.append(section(Vector3(0,1.4,-3.95),Vector3(8.8,2.8,0.24),wall))
		for side in [-1.0,1.0]:
			result.append(section(Vector3(side*4.28,1.4,-2.65),Vector3(0.24,2.8,2.6),wall))
			result.append(section(Vector3(side*4.1,1.55,3.45),Vector3(0.28,3.1,0.28),trim))
			# Low island and pump body; the central vehicle aisle remains open.
			result.append(section(Vector3(side*2.45,0.075,1.25),Vector3(1.15,0.15,1.8),Color("797a72")))
			result.append(section(Vector3(side*2.45,0.95,1.25),Vector3(0.72,1.7,0.65),Color("a4956d")))
		result.append(section(Vector3(0,3.22,0),Vector3(9.4,0.24,8.7),trim,false,true))
	elif site_id==SCHOOL:
		var wall := Color("b0a48c")
		result.append(section(Vector3(0,1.4,-3.95),Vector3(8.8,2.8,0.24),wall))
		for side in [-1.0,1.0]:
			result.append(section(Vector3(side*4.28,1.4,0),Vector3(0.24,2.8,7.9),wall))
			# Central doorway and two genuine window openings above solid sills.
			result.append(section(Vector3(side*1.43,1.4,3.95),Vector3(0.46,2.8,0.24),wall))
			result.append(section(Vector3(side*3.94,1.4,3.95),Vector3(0.92,2.8,0.24),wall))
			result.append(section(Vector3(side*2.57,0.55,3.95),Vector3(1.82,1.1,0.24),wall))
			result.append(section(Vector3(side*2.57,2.48,3.95),Vector3(1.82,0.64,0.24),wall,false))
		result.append(section(Vector3(0,2.5,3.95),Vector3(2.4,0.6,0.24),wall,false))
		result.append(section(Vector3(0,2.94,0),Vector3(9.1,0.26,8.4),Color("565650"),false,true))
	return result

static func furniture(site_id: int) -> Array[Dictionary]:
	match site_id:
		FUEL_STATION:
			return [
				INTERIORS.entry("table.glb",-2.65,-2.8,Vector3(1.65,0.85,0.85),"GasCan.fbx"),
				INTERIORS.entry("bookcaseOpen.glb",2.65,-2.8,Vector3(1.2,1.8,0.65),"Battery_Big.fbx"),
				INTERIORS.entry("cardboardBoxClosed.glb",-2.65,-1.45,Vector3(0.75,0.7,0.75))
			]
		SCHOOL:
			var result: Array[Dictionary]=[
				INTERIORS.entry("desk.glb",-2.55,-2.9,Vector3(1.55,0.95,0.85),"Radio.fbx"),
				INTERIORS.entry("bookcaseOpen.glb",2.65,-2.9,Vector3(1.1,1.8,0.65))
			]
			for side in [-1.0,1.0]:
				for z in [-0.7,1.35]:
					result.append(INTERIORS.entry("desk.glb",side*2.5,z,Vector3(1.45,0.8,0.75)))
					result.append(INTERIORS.entry("chair.glb",side*2.5,z+0.8,Vector3(0.62,0.86,0.62)))
			return result
	return []

static func render(world,parent: Node3D,site_id: int) -> void:
	for piece in parts(site_id):
		var at: Vector3=piece.at
		var size: Vector3=piece.size
		var finish: int=FINISH.ROOF if piece.roof else (FINISH.PLASTER if size.y>2.0 and maxf(size.x,size.z)>1.5 else FINISH.CONCRETE)
		FINISH.box(world,parent,at,size,piece.tint,finish,true)
		if piece.nav: world.mark_solid(parent.position+at,size)
	FINISH.box(world,parent,Vector3(0,0.035,0),Vector3(8.8,0.07,8.0),Color("858680") if site_id==FUEL_STATION else Color("a58f72"),FINISH.CONCRETE if site_id==FUEL_STATION else FINISH.WOOD)
	INTERIORS.render_items(world,parent,furniture(site_id))
	if site_id==FUEL_STATION:
		# Colored canopy fascia and pump displays are visual, not additional obstacles.
		world.box(parent,Vector3(0,3.22,4.39),Vector3(9.35,0.26,0.10),Color("ae7950"))
		for side in [-1.0,1.0]:
			world.box(parent,Vector3(side*2.45,1.41,1.59),Vector3(0.51,0.36,0.045),Color("353e40"))
			world.box(parent,Vector3(side*2.45,1.44,1.62),Vector3(0.30,0.08,0.025),Color("c6cba7"))
			world.box(parent,Vector3(side*2.85,0.96,1.25),Vector3(0.10,0.90,0.10),Color("373a39"))
			world.model(parent,"res://assets/survival/GasCan.fbx",Vector3(side*3.5,0.08,-2.9),0.43)
	else:
		# Chalkboard, window trim and facade distinguish the classroom from a residence.
		world.box(parent,Vector3(0,1.72,-3.80),Vector3(3.3,1.1,0.08),Color("41554c"))
		world.box(parent,Vector3(0,1.12,-3.72),Vector3(3.5,0.08,0.18),Color("85694c"))
		for side in [-1.0,1.0]:
			for y in [1.1,2.16]:
				world.box(parent,Vector3(side*2.57,y,4.10),Vector3(1.88,0.10,0.24),Color("6a7d76"))
			for x in [side*1.66,side*3.48]:
				world.box(parent,Vector3(x,1.63,4.10),Vector3(0.10,1.16,0.20),Color("6a7d76"))
		world.box(parent,Vector3(0,2.64,4.10),Vector3(1.85,0.30,0.09),Color("6a7d76"))
