extends RefCounted
## Deterministic town and exploration sites. No continuous NPC simulation.
const TOWN := Rect2(-15,-26,30,20)
const SHOPS := [
	{"id":"farm","name":"Sementes e colheitas","at":Vector3(-9,0,-17),"color":Color("718b52")},
	{"id":"supply","name":"Armazem de suprimentos","at":Vector3(0,0,-17),"color":Color("8b7961")},
	{"id":"clinic","name":"Posto medico","at":Vector3(9,0,-17),"color":Color("67969a")}
]
const SITE_NAMES := ["Oficina abandonada","Deposito abandonado","Acampamento abandonado"]
const SITE_LOOT := [{"iron":24,"wood":12,"food":1},{"iron":16,"wood":30,"food":2},{"iron":8,"wood":12,"food":4}]
var sites: Array[Dictionary]=[]
var world

func label_at(parent: Node3D, at: Vector3, title: String, tint: Color) -> void:
	var label := Label3D.new()
	label.text=title
	label.position=at
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=36
	label.pixel_size=0.008
	label.modulate=tint
	parent.add_child(label)

func part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	world.box(parent,at,size,tint,true)
	world.mark_solid(parent.position+at,size)

func cabin(parent: Node3D, tint: Color) -> void:
	# Walk-in front with physical walls, roof and furniture.
	part(parent,Vector3(0,1.4,-2.5),Vector3(6,2.8,0.22),tint)
	for side in [-1.0,1.0]:
		part(parent,Vector3(side*2.9,1.4,0),Vector3(0.22,2.8,5),tint)
		part(parent,Vector3(side*2.1,1.4,2.5),Vector3(1.8,2.8,0.22),tint)
	world.box(parent,Vector3(0,2.92,0),Vector3(6.4,0.24,5.4),Color("484e4a"),true)
	world.box(parent,Vector3(0,0.04,0),Vector3(6,0.08,5),Color("928e7e"))

func build_town() -> void:
	world.spawn_exclusions.append(TOWN)
	# Surface-only road so players and vehicles can cross freely.
	world.box(world,Vector3(0,0.025,-11),Vector3(28,0.05,3),Color("767a70"))
	for shop in SHOPS:
		var origin: Vector3=shop.at+Vector3(0,0,-2)
		var node := Node3D.new()
		world.add_child(node)
		node.position=origin
		cabin(node,shop.color)
		if is_instance_valid(world.survival): world.survival.social.register(str(shop.id),origin+Vector3(0,0,-1.6))
		world.model(node,"res://assets/furniture/table.glb",Vector3(-1.6,0,-0.8),0.85)
		world.collider(node,Vector3(-1.6,0.43,-0.8),Vector3(1.1,0.86,0.7))
		world.mark_solid(origin+Vector3(-1.6,0.43,-0.8),Vector3(1.1,0.86,0.7))
		var prop: String={"farm":"WoodLog.fbx","supply":"Backpack.fbx","clinic":"FirstAidKit.fbx"}[shop.id]
		world.model(node,"res://assets/survival/"+prop,Vector3(-1.6,0.85,-0.8),0.35)
		label_at(node,Vector3(0,3.3,2.5),shop.name+"\nM: negociar",Color("ffe4a2"))

func plan_sites(seed_value: int) -> void:
	sites.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ 712657
	for attempt in range(1600):
		if sites.size()>=SITE_NAMES.size(): break
		var at := Vector3(snappedf(rng.randf_range(-100,100),2),0,snappedf(rng.randf_range(-100,100),2))
		if at.length()<38 or not world.terrain.dry_area(Vector2(at.x,at.z),7): continue
		var area := Rect2(at.x-5,at.z-5,10,10)
		if not world.terrain.flat_area(area): continue
		var spaced := true
		for site in sites:
			if at.distance_to(site.at)<35: spaced=false
		if not spaced: continue
		var index := sites.size()
		sites.append({"id":index,"at":at,"name":SITE_NAMES[index]})
		world.spawn_exclusions.append(area)
		var node := Node3D.new()
		world.add_child(node)
		node.position=at
		cabin(node,Color("6e6c61"))
		world.model(node,"res://assets/survival/"+["GasCan.fbx","Radio.fbx","Tent.fbx"][index],Vector3(-1.8,0,-1),0.65 if index<2 else 1.8)
		label_at(node,Vector3(0,3.25,2.5),SITE_NAMES[index],Color("e5b18a"))

func spawn_site_loot() -> void:
	for site in sites:
		var crate: Node3D=world.spawn_loot_crate(site.at+Vector3(0,0,0.5),SITE_LOOT[int(site.id)],0.0,true)
		crate.set_meta("site_id",int(site.id))
