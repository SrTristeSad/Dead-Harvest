extends RefCounted
## Abandoned exploration sites; no live town or commerce.
const LEGACY_LAYOUT := 1
const EXPANDED_LAYOUT := 2
const RURAL_LAYOUT := 3
const TRACK_LAYOUT := 4
const BRIDGE_LAYOUT := 5
const INTERIOR_LAYOUT := 6
const RESIDENTIAL_LAYOUT := 7
const COMMUNITY_LAYOUT := 8
const FINISH = preload("res://game/site_finish.gd")
const COMMUNITY = preload("res://game/community_sites.gd")
const HOUSE_SALVAGE = preload("res://game/house_salvage.gd")
const HOUSES = preload("res://game/rural_houses.gd")
const SITE_DOOR = preload("res://game/site_door.gd")
const SITE_WARDROBE = preload("res://game/site_wardrobe.gd")
const INTERIORS = preload("res://game/site_interiors.gd")
const SITE_SUPPLIES = preload("res://game/site_supplies.gd")
const SITE_NOTES = preload("res://game/site_notes.gd")
const ATMOSPHERE = preload("res://game/site_atmosphere.gd")
const SITE_NAMES := ["Oficina abandonada","Deposito abandonado","Acampamento abandonado","Posto de socorro","Pedreira abandonada","Estacao eletrica","Galpao agricola","Posto de vigilancia","Mercearia saqueada","Casa rural abandonada","Residencia da fazenda","Posto de combustivel abandonado","Escola rural abandonada"]
const SITE_LOOT := [{"iron":24,"wood":12,"food":1},{"iron":16,"wood":30,"food":2},{"iron":8,"wood":12,"food":4},{"food":6,"wood":6},{"stone":24,"raw_iron":15,"coal":8},{"raw_copper":15,"copper":4,"coal":6},{"wood":12,"seed_greens":4,"seed_carrot":3,"seed_tomato":3},{"iron":10,"wood":8,"fuel":2},{"food":8,"seed_greens":2,"wood":6},{"food":4,"wood":4,"seed_carrot":2},{"food":3,"seed_greens":3,"seed_tomato":2,"wood":4},{"fuel":8,"iron":8,"food":2},{"wood":10,"food":4,"seed_greens":2}]
const SITE_XP := [25,25,25,30,35,40,30,35,30,25,25,35,30]

static func site_limit(layout_version: int) -> int:
	if layout_version>=COMMUNITY_LAYOUT: return SITE_NAMES.size()
	if layout_version>=RESIDENTIAL_LAYOUT: return 11
	if layout_version>=RURAL_LAYOUT: return 9
	return 6 if layout_version>=EXPANDED_LAYOUT else 3

static func reward_for(id: int) -> Dictionary:
	if id<0 or id>=SITE_LOOT.size(): return {}
	var reward: Dictionary=SITE_LOOT[id].duplicate()
	if id in [0,1,5]: reward.fuel=3
	# Finite additional medical finds. Existing saves keep their exact loot.
	match id:
		2: reward.merge({"cloth":2,"bandage":1},true)
		3: reward.merge({"cloth":6,"bandage":3,"medkit":1},true)
		9: reward.merge({"cloth":2,"bandage":1},true)
		10: reward.merge({"cloth":3,"bandage":2},true)
		12: reward.merge({"bandage":1,"medkit":1},true)
	return reward

static func xp_for(id: int) -> int:
	return int(SITE_XP[id]) if id>=0 and id<SITE_XP.size() else 0
var salvage:=HOUSE_SALVAGE.new()
var sites: Array[Dictionary]=[]
var doors: Dictionary={}
var wardrobes: Dictionary={}
var notes: Dictionary={}
var read_notes: Array[int]=[]
var planned_layout: int=LEGACY_LAYOUT
var world

func part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	FINISH.box(world,parent,at,size,tint,FINISH.PLASTER if size.y>1.5 else FINISH.CONCRETE,true)
	world.mark_solid(parent.position+at,size)

func cabin(parent: Node3D, tint: Color) -> void:
	# Walk-in front with physical walls, roof and furniture.
	part(parent,Vector3(0,1.4,-2.5),Vector3(6,2.8,0.22),tint)
	for side in [-1.0,1.0]:
		part(parent,Vector3(side*2.9,1.4,0),Vector3(0.22,2.8,5),tint)
		part(parent,Vector3(side*2.1,1.4,2.5),Vector3(1.8,2.8,0.22),tint)
	FINISH.box(world,parent,Vector3(0,2.92,0),Vector3(6.4,0.24,5.4),Color("484e4a"),FINISH.ROOF,true)
	FINISH.box(world,parent,Vector3(0,0.04,0),Vector3(6,0.08,5),Color("928e7e"),FINISH.CONCRETE)

# Separate deterministic planning from rendering so it can be tested headlessly.
static func choose_sites(terrain, seed_value: int, layout_version: int) -> Array[Dictionary]:
	# Preserve the deterministic prefix of all earlier layouts; layout 8 extends the sequence.
	var result: Array[Dictionary]=[]
	if layout_version>=RURAL_LAYOUT:
		result=choose_sites(terrain,seed_value,EXPANDED_LAYOUT)
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ (194731 if layout_version>=RURAL_LAYOUT else 712657)
	var limit := site_limit(layout_version)
	var attempts := 4000 if layout_version>=EXPANDED_LAYOUT else 1600
	for attempt in range(attempts):
		if result.size()>=limit: break
		var at := Vector3(snappedf(rng.randf_range(-100,100),2),0,snappedf(rng.randf_range(-100,100),2))
		if at.length()<38 or not terrain.dry_area(Vector2(at.x,at.z),7): continue
		var area := Rect2(at.x-5,at.z-5,10,10)
		if not terrain.flat_area(area): continue
		var spaced := true
		var spacing := 35.0 if result.size()<3 else (22.0 if layout_version>=RURAL_LAYOUT and result.size()>=6 else 27.0)
		for site in result:
			if at.distance_to(site.at)<spacing: spaced=false
		if not spaced: continue
		var index := result.size()
		result.append({"id":index,"at":at,"name":SITE_NAMES[index],"area":area})
	return result

func render_site(node: Node3D, index: int, layout_version: int=LEGACY_LAYOUT) -> void:
	if layout_version>=COMMUNITY_LAYOUT and index in COMMUNITY.IDS:
		COMMUNITY.render(world,node,index)
		return
	if layout_version>=RESIDENTIAL_LAYOUT and index in HOUSES.IDS:
		HOUSES.render(world,node,index)
		return
	if layout_version>=INTERIOR_LAYOUT and index in INTERIORS.CABINS:
		var tint := Color("6e6c61") if index<3 else (Color("a1a99f") if index==3 else Color("9a8875"))
		cabin(node,tint)
		INTERIORS.render(world,node,index)
		if index==3:
			world.box(node,Vector3(0,2.63,2.62),Vector3(1.1,0.22,0.08),Color("b04645"))
			world.box(node,Vector3(0,2.63,2.62),Vector3(0.22,0.68,0.09),Color("b04645"))
		elif index==8:
			world.box(node,Vector3(0,2.62,2.63),Vector3(1.6,0.26,0.08),Color("b6a36d"))
	elif index<3:
		# Preserve legacy shapes, placements and asset choices exactly.
		cabin(node,Color("6e6c61"))
		world.model(node,"res://assets/survival/"+["GasCan.fbx","Radio.fbx","Tent.fbx"][index],Vector3(-1.8,0,-1),0.65 if index<2 else 1.8)
	elif index==3:
		cabin(node,Color("a1a99f"))
		world.model(node,"res://assets/furniture/bedSingle.glb",Vector3(-1.7,0,-0.8),0.8)
		world.model(node,"res://assets/survival/FirstAidKit_Hard.fbx",Vector3(1.7,0,-1.2),0.45)
		world.box(node,Vector3(0,2.63,2.62),Vector3(1.1,0.22,0.08),Color("b04645"))
		world.box(node,Vector3(0,2.63,2.62),Vector3(0.22,0.68,0.09),Color("b04645"))
	elif index==4:
		# Open quarry, with the cache accessible from the front.
		part(node,Vector3(0,0.55,-2.6),Vector3(6.0,1.1,0.75),Color("686969"))
		for x in [-2.6,2.6]:
			part(node,Vector3(x,0.36,-0.6),Vector3(1.3,0.72,2.2),Color("77736b"))
		world.model(node,"res://assets/survival/Shovel.fbx",Vector3(-1.1,0,-1.4),0.9)
		world.model(node,"res://assets/survival/WoodLog.fbx",Vector3(1.5,0,-1.5),0.38)
	elif index==5:
		# Partially open electrical shelter and salvage equipment.
		part(node,Vector3(0,1.3,-2.5),Vector3(6,2.6,0.25),Color("555b58"))
		part(node,Vector3(-2.9,1.3,-0.8),Vector3(0.25,2.6,3.4),Color("555b58"))
		part(node,Vector3(2.9,1.3,-0.8),Vector3(0.25,2.6,3.4),Color("555b58"))
		world.box(node,Vector3(0,2.72,-0.8),Vector3(6.3,0.2,3.6),Color("3d4546"),true)
		world.model(node,"res://assets/survival/Battery_Big.fbx",Vector3(-1.7,0,-1.4),0.85)
		world.model(node,"res://assets/survival/PropaneTank.fbx",Vector3(1.7,0,-1.4),0.95)
	elif index==6:
		# Open-front farm shed; side equipment leaves a clear route to the cache.
		part(node,Vector3(0,1.3,-2.5),Vector3(6,2.6,0.22),Color("826747"))
		for x in [-2.8,2.8]:
			part(node,Vector3(x,1.3,-0.8),Vector3(0.24,2.6,3.4),Color("826747"))
			part(node,Vector3(x,1.3,2.4),Vector3(0.25,2.6,0.25),Color("5e4836"))
		world.box(node,Vector3(0,2.76,0),Vector3(6.4,0.25,5.4),Color("555b53"),true)
		world.model(node,"res://assets/survival/Shovel.fbx",Vector3(-1.9,0,-1.4),0.95)
		world.model(node,"res://assets/survival/WoodLog.fbx",Vector3(1.9,0,-1.4),0.45)
	elif index==7:
		# Low barricades and a radio shelter, not an inaccessible elevated tower.
		part(node,Vector3(0,1.25,-2.5),Vector3(5.8,2.5,0.24),Color("626960"))
		for x in [-2.7,2.7]:
			part(node,Vector3(x,0.6,0),Vector3(0.55,1.2,4.5),Color("79786d"))
		world.box(node,Vector3(0,2.62,-1.6),Vector3(5.9,0.23,2.0),Color("444b45"),true)
		part(node,Vector3(-1.7,0.45,-1.6),Vector3(1.2,0.9,0.65),Color("544c3d"))
		world.model(node,"res://assets/survival/Radio.fbx",Vector3(-1.7,0.9,-1.6),0.38)
		world.PACK_ART.on_surface(node,"Compass_Open",0.19,Vector3(-2.12,0.901,-1.51),true)
		world.PACK_ART.on_surface(node,"Battery_Small",0.115,Vector3(-1.29,0.901,-1.51))
		world.model(node,"res://assets/survival/GasCan.fbx",Vector3(1.7,0,-1.5),0.48)
	elif index==8:
		cabin(node,Color("9a8875"))
		# Shelves sit against the rear/side walls, away from the entrance.
		for x in [-2.15,2.15]:
			part(node,Vector3(x,0.65,-1.5),Vector3(0.75,1.3,1.4),Color("62594c"))
			world.box(node,Vector3(x,1.38,-1.5),Vector3(0.85,0.16,1.5),Color("b5a58f"))
		world.model(node,"res://assets/survival/Can_Closed.fbx",Vector3(-2.15,1.46,-1.5),0.22)
		world.model(node,"res://assets/survival/WaterBottle_1.fbx",Vector3(2.15,1.46,-1.5),0.28)
		world.box(node,Vector3(0,2.62,2.63),Vector3(1.6,0.26,0.08),Color("b6a36d"))

func plan_sites(seed_value: int, layout_version: int=LEGACY_LAYOUT) -> void:
	planned_layout=layout_version
	sites=choose_sites(world.terrain,seed_value,layout_version)
	for site in sites:
		world.spawn_exclusions.append(site.area)
		var node := Node3D.new()
		node.name="ExplorationSite_%d" % int(site.id)
		world.add_child(node)
		node.position=site.at
		render_site(node,int(site.id),layout_version)
		# Planned stock fixtures must not regrow static supply-looking props
		# after their authoritative cache has been exhausted in a save.
		for cache in cache_plan(int(site.id),layout_version):
			if cache.has("fixture"):
				INTERIORS.STOCK.reserve(node.get_node_or_null("SiteFixture_%d" % int(cache.fixture)) as StaticBody3D)
		add_site_door(node,int(site.id),layout_version)
		if layout_version>=RESIDENTIAL_LAYOUT and int(site.id) in HOUSES.IDS:
			if world.rules.survival_mode: salvage.attach(world,node,int(site.id))
			wardrobes[int(site.id)]=SITE_WARDROBE.attach(world,node)
		var note: Dictionary=SITE_NOTES.plan(int(site.id),layout_version)
		if not note.is_empty(): notes[int(site.id)]=SITE_NOTES.render(world,node,note)
		if not world.network.dedicated:
			var id: int=int(site.id)
			var traces: Array[Dictionary]=ATMOSPHERE.plan(id,layout_version,seed_value,interior_items(id,layout_version),cache_plan(id,layout_version))
			ATMOSPHERE.attach(node,traces)

func read_note(note: Node3D) -> String:
	if not is_instance_valid(note) or note.is_queued_for_deletion(): return ""
	var id: int=int(note.get_meta("note_id",-1))
	if notes.get(id)!=note: return ""
	if id not in read_notes: read_notes.append(id)
	return str(note.get_meta("note_title"))+"\n"+str(note.get_meta("note_text"))

func restore_notes(raw: Variant) -> void:
	read_notes.clear()
	if not SITE_NOTES.valid_record(raw): return
	for id in raw:
		if notes.has(id): read_notes.append(id)

func add_site_door(parent: Node3D,id: int,layout_version: int) -> void:
	var width: float=0.0
	var z: float=0.0
	if id in [0,1,2,3,8]:
		width=2.4
		z=2.5
	elif layout_version>=RESIDENTIAL_LAYOUT and id in HOUSES.IDS:
		width=2.0
		z=3.8
	elif layout_version>=COMMUNITY_LAYOUT and id==COMMUNITY.SCHOOL:
		width=2.4
		z=3.95
	if width<=0.0: return
	var door := SITE_DOOR.new()
	door.name="EntryDoor"
	parent.add_child(door)
	door.position=Vector3(0,0,z+0.14)
	door.configure(world,width)
	doors[id]=door

func door_record() -> Dictionary:
	var result: Dictionary={}
	for id in doors:
		if is_instance_valid(doors[id]): result[str(id)]=doors[id].record()
	for id in wardrobes:
		if is_instance_valid(wardrobes[id]): result["wardrobe_"+str(id)]=wardrobes[id].record()
	return result

func restore_doors(record: Dictionary) -> void:
	for id in doors:
		doors[id].restore(record.get(str(id),true))
	for id in wardrobes:
		wardrobes[id].restore(record.get("wardrobe_"+str(id),false))

func tick_doors(dt: float) -> void:
	for collection in [doors,wardrobes]:
		for door in collection.values():
			if is_instance_valid(door) and door.moving: door.tick_motion(dt)

func door_bounds() -> Array:
	var result: Array=[]
	for door in doors.values():
		if is_instance_valid(door): result.append_array(door.nav_rects())
	for door in wardrobes.values():
		if is_instance_valid(door): result.append_array(door.nav_rects())
	return result

static func loot_offset(site_id: int) -> Vector3:
	if site_id in COMMUNITY.IDS: return COMMUNITY.LOOT_AT
	return HOUSES.LOOT_AT if site_id in HOUSES.IDS else Vector3(0,0,0.5)

static func interior_items(site_id: int,layout: int=COMMUNITY_LAYOUT) -> Array[Dictionary]:
	if layout>=COMMUNITY_LAYOUT and site_id in COMMUNITY.IDS: return COMMUNITY.furniture(site_id)
	if layout>=RESIDENTIAL_LAYOUT and site_id in HOUSES.IDS: return HOUSES.furniture(site_id)
	if layout>=INTERIOR_LAYOUT and site_id in INTERIORS.CABINS: return INTERIORS.furniture(site_id)
	return []

static func cache_plan(site_id: int,layout: int=COMMUNITY_LAYOUT) -> Array[Dictionary]:
	var plan: Array[Dictionary]=SITE_SUPPLIES.plan(site_id,reward_for(site_id),loot_offset(site_id))
	var slot: int=int(SITE_SUPPLIES.FIXTURE_SLOTS.get(site_id,-1))
	var items: Array[Dictionary]=interior_items(site_id,layout)
	if plan.size()==2 and slot>=0 and slot<items.size() and INTERIORS.FIXTURE_LABELS.has(items[slot].asset):
		plan[1].at=items[slot].at
		plan[1].fixture=slot
	SITE_SUPPLIES.split_extra(plan,site_id,items,INTERIORS.FIXTURE_LABELS)
	return plan

func fixture_body(site_id: int,slot: int) -> StaticBody3D:
	if site_id<0 or site_id>=sites.size() or slot<0: return null
	var body: Node=world.get_node_or_null("ExplorationSite_%d/SiteFixture_%d" % [site_id,slot])
	if not is_instance_valid(body) or not body is StaticBody3D or body.is_queued_for_deletion() or not body.has_meta("site_fixture_label"): return null
	return body

func spawn_site_loot() -> void:
	for site in sites:
		var id: int=int(site.id)
		for cache in cache_plan(id,planned_layout):
			var body: StaticBody3D=fixture_body(id,int(cache.get("fixture",-1))) if world.rules.survival_mode else null
			var at: Vector3=site.at+cache.at
			# A missing fixture (legacy layout, incomplete asset) keeps the
			# same finite payload in its original accessible ground cache.
			if cache.has("fixture") and not is_instance_valid(body):
				at=site.at+SITE_SUPPLIES.fallback_offset(id,int(cache.fixture))
			var crate: Node3D=world.spawn_loot_crate(at,cache.loot,0.0,true,str(cache.kind),body)
			crate.set_meta("site_id",id)
