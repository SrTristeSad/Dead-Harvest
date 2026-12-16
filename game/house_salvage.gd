extends RefCounted
## Keys use the same stable residential site and fixture slots as site supplies.
## A loose object is independent until the supporting furniture is taken apart.
const HOUSES = preload("res://game/rural_houses.gd")
const SUPPLIES = preload("res://game/site_supplies.gd")
const LOOT = preload("res://game/loot.gd")
const MATERIALS := {
	"kitchenFridge.glb":["Geladeira",{"iron":6,"copper":3,"glass":2}],
	"kitchenCabinet.glb":["Armário de cozinha",{"wood":4,"iron":1}],
	"bedSingle.glb":["Cama",{"wood":4,"cloth":3}],
	"loungeSofa.glb":["Sofá",{"wood":3,"cloth":4}],
	"bookcaseOpen.glb":["Estante",{"wood":5}],
	"desk.glb":["Escrivaninha",{"wood":4,"iron":1}],
	"tableCoffee.glb":["Mesa de centro",{"wood":2}],
	"table.glb":["Mesa de jantar",{"wood":5}],
	"chair.glb":["Cadeira",{"wood":2}],
	"Radio.fbx":["Rádio",{"iron":1,"copper":2}],
	"Phone.fbx":["Celular",{"copper":1,"glass":1}],
	"WaterBottle_1.fbx":["Garrafa",{"glass":1}]
}
var removed: Array[String]=[]
var targets: Dictionary={}

static func key_for(id: int,slot: int) -> String:
	return "%d/%d" % [id,slot]

static func valid_record(raw: Variant) -> bool:
	if not raw is Array: return false
	if raw.is_empty(): return true
	var available: Dictionary={}
	for id in HOUSES.IDS:
		var items: Array[Dictionary]=HOUSES.furniture(id)
		for slot in range(items.size()):
			var key:=key_for(id,slot)
			available[key]=true
			if items[slot].has("loose"): available[key+"/top"]=true
	if raw.size()>available.size(): return false
	for key in raw:
		if not key is String or not available.erase(key): return false
		if key+"/top" in raw: return false
	return true

func register(body: StaticBody3D,key: String,asset: String) -> void:
	targets[key]=body
	body.set_meta("house_key",key)
	body.set_meta("site_fixture_label",MATERIALS[asset][0])
	body.set_meta("site_fixture_asset",asset)

func attach(world,parent: Node3D,id: int) -> void:
	var items:=HOUSES.furniture(id)
	for slot in range(items.size()):
		var item: Dictionary=items[slot]
		var body:=parent.get_node("SiteFixture_%d" % slot) as StaticBody3D
		var key:=key_for(id,slot)
		register(body,key,item.asset)
		if item.has("loose"): attach_object(world,body,key+"/top",item.loose)

func attach_object(world,body: StaticBody3D,key: String,asset: String) -> void:
	# Fit the pick volume to the imported art. A phone lies flat, so the
	# coffee table's original oversized collision must end at its visible top.
	var surface: float=body.get_meta("surface_y")
	var flat: bool=asset=="Phone.fbx"
	if flat:
		var top:=body.get_child(0) as CollisionShape3D
		var excess: float=top.shape.size.y*0.5-surface
		top.shape.size.y-=excess
		top.position.y-=excess*0.5
	var width: float=0.11 if flat else (0.12 if asset=="WaterBottle_1.fbx" else 0.30)
	var art: Node3D=world.model(body,HOUSES.INTERIORS.PROP_ROOT+asset,Vector3.ZERO,0.25,width)
	var size:=Vector3(width,0.25,width)
	if is_instance_valid(art): size=art.get_meta("model_size",size)
	if flat: size=Vector3(size.x,size.z,size.y)
	var pick_size:=size.max(Vector3(0.18,0.07,0.18))
	var prop: StaticBody3D=world.collider(body,Vector3.UP*(surface+pick_size.y*0.5),pick_size)
	prop.name="LooseObject"
	register(prop,key,asset)
	if is_instance_valid(art):
		art.reparent(prop,false)
		art.position=Vector3.DOWN*pick_size.y*0.5
		if flat:
			art.rotation.x=-PI*0.5
			art.position+=Vector3(0,size.y*0.5,size.z*0.5)
	else:
		world.box(prop,Vector3.ZERO,size,Color("575d61"))

func reward(body: StaticBody3D) -> Dictionary:
	var key: String=body.get_meta("house_key")
	var result:=preload("res://game/recycling.gd").raw(MATERIALS[body.get_meta("site_fixture_asset")][1])
	if targets.has(key+"/top"):
		var extra:=reward(targets[key+"/top"])
		for kind in extra: result[kind]=int(result.get(kind,0))+int(extra[kind])
	return result

func hint(body: StaticBody3D,close: bool) -> String:
	var key: String=body.get_meta("house_key")
	var title: String=body.get_meta("site_fixture_label")
	if not close: return title+" | Aproxime-se para desmontar"
	if targets.has(key+"/top"): title+=" + "+str(targets[key+"/top"].get_meta("site_fixture_label"))
	return title+" | F4 • Desmontar\n"+LOOT.describe(reward(body))

func retire(world,key: String) -> void:
	if not targets.has(key): return
	var body: StaticBody3D=targets[key]
	if targets.has(key+"/top"):
		targets[key+"/top"].collision_layer=0
		targets.erase(key+"/top")
	removed.erase(key+"/top")
	removed.append(key)
	targets.erase(key)
	if body.has_meta("fixture_bounds"):
		world.building_bounds.erase(body.get_meta("fixture_bounds"))
		world.navigation_dirty=true
	body.collision_layer=0
	body.hide()
	body.queue_free()

func restore(world,raw: Array) -> void:
	for key in raw: retire(world,key)

func dismantle(world,hit: Dictionary) -> String:
	if not world.fixture_search_allowed() or world.fixture_search_active(): return "Não é possível desmontar agora."
	if not is_instance_valid(hit.get("collider")): return "Objeto indisponível."
	var body: StaticBody3D=hit.collider
	var key: String=body.get_meta("house_key")
	if targets.get(key)!=body or body.is_queued_for_deletion(): return "Objeto indisponível."
	if world.player.global_position.distance_to(hit.position)>LOOT.REACH: return "Aproxime-se para desmontar."
	if is_instance_valid(SUPPLIES.linked_cache(body,world.loot_crates)): return "Retire todos os itens antes de desmontar."
	var at:=body.global_position
	# A table still occupies the floor beneath a separately salvaged object.
	var drop_at:=at
	if key.ends_with("/top"): drop_at=world.player.global_position
	drop_at.y=world.terrain.surface_height_at(drop_at.x,drop_at.z)+0.08
	var payout: Dictionary=world.grant_salvage(world.rules.living("local"),reward(body),drop_at)
	if not payout.hit: return payout.message
	if not world.creative_mode: preload("res://game/hygiene.gd").soil(world.rules.living("local"),3.0)
	world.interaction_highlight.clear()
	retire(world,key)
	world.structure_sound("break",at)
	world.refresh()
	return "Desmontagem concluída • Leve à fornalha • "+str(payout.message)
