extends RefCounted
## Local furniture and durable storage. No world simulation while offline.
const CAPACITY := 240
const TABLE_CAPACITY := 40
const SHELF_CAPACITY := 120
const DECOR_COSTS := {"table":{"wood":10},"chair":{"wood":6},"shelf":{"wood":14},"sofa":{"wood":12,"hide":4}}
const LIMIT := 24
const UTILITY=preload("res://game/utility_visual.gd")
const HYGIENE=preload("res://game/hygiene.gd")
const UTILITY_COSTS:={
	"pump":{"gear":2,"plate":2,"wire":1},"shower":{"plate":2,"wood":6,"glass":1},
	"switch":{"plate":1,"wire":1},"floodlight":{"plate":2,"wire":2,"glass":1}
}
const RAIN_COLLECTOR_CAPACITY := 36
const RAIN_COLLECTOR_RATE := 0.25
const WATER_STATION = preload("res://game/water_station.gd")
const WATER_NETWORK = preload("res://game/water_network.gd")
const POWER = preload("res://game/power.gd")
const TORCH = preload("res://game/torch_light.gd")
var torch_phase: float=0.0
const NEEDS = preload("res://game/wildlife_needs.gd")
var trough_clock: float = 0.0
var pipe_origin: Node3D
var legacy_plumbing: bool=false
const VEHICLES = preload("res://game/vehicle_survival.gd")
const CARRY = preload("res://game/carry_slots.gd")
const TOOL_PARTS = preload("res://game/tool_parts.gd")
const FURNITURE_ART = preload("res://game/furniture_art.gd")
const LOOT = preload("res://game/loot.gd")
const UI = preload("res://game/ui_identity.gd")
const STORAGE_CARD = preload("res://game/storage_card_button.gd")
const STORAGE_GRID = preload("res://game/storage_drop_grid.gd")
const STORAGE_VIEW = preload("res://game/storage_view.gd")
const STORAGE_FX=preload("res://game/storage_transfer_fx.gd")
const ITEM_PRESENTATION=preload("res://game/item_presentation.gd")
const RECYCLING=preload("res://game/recycling.gd")
const KEYS := ["gear","plate","wire","furniture_pump","furniture_shower","furniture_switch","furniture_floodlight","scrap_iron","scrap_steel","scrap_copper","scrap_glass","scrap_wood","scrap_cloth","scrap_engine","scrap_battery","scrap_tire","scrap_tank","furniture_recycler","wood","stone","iron","food","ammo","raw_iron","coal","steel","raw_copper","copper","glass","fuel","seed_greens","seed_carrot","seed_tomato","greens","carrot","tomato","fish","eggs","saplings","raw_meat","hide","milk","water","clean_water","furniture_bench","furniture_chest","furniture_bed","furniture_furnace","furniture_generator","furniture_lamp","furniture_sprinkler","furniture_trough_feed","furniture_trough_water","furniture_rain_collector","furniture_water_station","furniture_water_tank","pipe_kit","part_handle","part_handle_reinforced","part_axe_wood","part_pick_wood","part_axe_stone","part_pick_stone","part_handle_heavy","part_axe_iron","part_pick_iron","part_axe_steel","part_pick_steel","part_plank","furniture_table","furniture_chair","furniture_shelf","furniture_sofa","furniture_torch","hand_lantern","cloth","bandage","medkit","part_vehicle_engine","part_vehicle_battery","part_vehicle_tank","part_vehicle_tire"]
const LABELS := {"gear":"Engrenagem","plate":"Placa de ferro","wire":"Fio elétrico","furniture_pump":"Bomba de água","furniture_shower":"Chuveiro","furniture_switch":"Interruptor","furniture_floodlight":"Refletor","scrap_iron":"Sucata de ferro","scrap_steel":"Sucata de aço","scrap_copper":"Sucata de cobre","scrap_glass":"Cacos de vidro","scrap_wood":"Restos de madeira","scrap_cloth":"Retalhos","scrap_engine":"Motor para reciclar","scrap_battery":"Bateria para reciclar","scrap_tire":"Pneu para reciclar","scrap_tank":"Tanque para reciclar","furniture_recycler":"Recicladora","wood":"Madeira","stone":"Pedra","iron":"Ferro","food":"Comida","ammo":"Municao","raw_iron":"Minerio bruto","coal":"Carvao","steel":"Aco","raw_copper":"Cobre bruto","copper":"Cobre","glass":"Vidro","fuel":"Combustivel","seed_greens":"Sementes de hortalicas","seed_carrot":"Sementes de cenoura","seed_tomato":"Sementes de tomate","greens":"Hortalicas","carrot":"Cenouras","tomato":"Tomates","fish":"Peixes","eggs":"Ovos","saplings":"Mudas","raw_meat":"Carne crua","hide":"Couro cru","milk":"Leite cru","water":"Água não tratada","clean_water":"Água potável","furniture_bench":"Bancada","furniture_chest":"Baú","furniture_bed":"Cama","furniture_furnace":"Fornalha","furniture_generator":"Gerador","furniture_lamp":"Luminária","furniture_sprinkler":"Irrigador","furniture_trough_feed":"Cocho","furniture_trough_water":"Bebedouro","furniture_rain_collector":"Coletor de chuva","furniture_water_station":"Estação de tratamento","furniture_water_tank":"Reservatório de água","pipe_kit":"Kit de tubulação","part_handle":"Cabo simples","part_handle_reinforced":"Cabo reforçado","part_axe_wood":"Lâmina de madeira","part_pick_wood":"Cabeça de madeira","part_axe_stone":"Lâmina de pedra","part_pick_stone":"Cabeça de pedra","part_handle_heavy":"Cabo robusto","part_axe_iron":"Lâmina de ferro","part_pick_iron":"Cabeça de ferro","part_axe_steel":"Lâmina de aço","part_pick_steel":"Cabeça de aço","part_plank":"Tábua","furniture_table":"Mesa","furniture_chair":"Cadeira","furniture_shelf":"Estante","furniture_sofa":"Sofá","furniture_torch":"Tocha de chão","hand_lantern":"Lanterna de mão","cloth":"Tecido","bandage":"Curativo","medkit":"Kit médico","part_vehicle_engine":"Motor automotivo","part_vehicle_battery":"Bateria automotiva","part_vehicle_tank":"Tanque automotivo","part_vehicle_tire":"Pneu automotivo"}
var survival
var pieces: Array[Dictionary]=[]
var active_bed := -1
var selected_chest := -1
var selected_chest_node: Node3D
var player_grid: GridContainer
var storage_grid: GridContainer
var transfer_amount: OptionButton
var exact_amount: SpinBox
var storage_filter: OptionButton
var storage_search: LineEdit
var storage_sort: OptionButton
var storage_count: Label
var capacity_bar: ProgressBar
var deposit_resources_button: Button
var withdraw_resources_button: Button
var storage_notice: Label
var storage_fx: STORAGE_FX
var storage_target_name: String=""
var storage_signature := ""
var storage_session: int=0
var selected_car: Node3D
var cabin_storage := false
var refuel_button: Button
var component_status: Label
var body_repair: Button
var repair_component_choice: OptionButton
var repair_component_button: Button
var replace_component_button: Button
var module_slot_choice: OptionButton
var module_item_choice: OptionButton
var module_install_button: Button
var module_remove_button: Button
var module_status: Label
var module_rest_button: Button
var repair_component_detail: Label
var summary: Label
var placement_status:=""
var placement_ok:=false
var moving_node: Node3D
var placement_kind: String=""
var placement_precrafted: bool=false
var placement_turn: int=0
var placement_preview: Node3D
var placement_commit: bool=false
var placement_material: StandardMaterial3D

static func total(stock: Dictionary) -> int:
	var n := 0
	for key in KEYS: n+=maxi(0,int(stock.get(key,0)))
	return n+equipment(stock).size()

static func equipment(stock: Dictionary) -> Array:
	var entries: Variant=stock.get("equipment",[])
	return entries if entries is Array else []

# Keep valid old quantities, even if an old stock exceeds capacity.
static func clean_stock(stock: Dictionary) -> Dictionary:
	var clean: Dictionary={}
	for key in KEYS:
		if stock.has(key): clean[key]=maxi(0,int(stock[key]))
	var entries: Array=[]
	for item in equipment(stock):
		if not item is Dictionary: continue
		var valid: Dictionary=LOOT.ground_contents({"equipment":item}).get("equipment",{})
		if not valid.is_empty(): entries.append(valid)
	if not entries.is_empty(): clean.equipment=entries
	return clean

static func transfer(pack: Dictionary, stock: Dictionary, key: String, amount: int, deposit: bool, capacity: int=CAPACITY) -> int:
	if key not in KEYS or amount<=0 or not pack.get("alive",false): return 0
	var source := pack if deposit else stock
	var dest := stock if deposit else pack
	var moved := mini(amount,maxi(0,int(source.get(key,0))))
	if deposit: moved=mini(moved,maxi(0,capacity-total(stock)))
	else: moved=mini(moved,CARRY.space_for(pack,key))
	if moved<=0: return 0
	source[key]=int(source.get(key,0))-moved
	dest[key]=int(dest.get(key,0))+moved
	if pack.has("carry_slots"): CARRY.sync(pack)
	return moved

# Bulk operations use the existing transfer and capacity rules.
# Equipment identities, wear and loaded magazines are untouched.
static func transfer_resources(pack: Dictionary,stock: Dictionary,keys: Array[String],deposit: bool,capacity: int=CAPACITY) -> Dictionary:
	var result: Dictionary={"moved":0,"remaining":0,"kinds":0}
	if not pack.get("alive",false): return result
	CARRY.sync(pack)
	for key in KEYS:
		if key not in keys: continue
		var source: Dictionary=pack if deposit else stock
		var amount: int=maxi(0,int(source.get(key,0)))
		if amount<=0: continue
		var moved: int=transfer(pack,stock,key,amount,deposit,capacity)
		result.moved+=moved
		result.remaining+=amount-moved
		if moved>0: result.kinds+=1
	return result

# Trial removal avoids losing a loaded gun when the container cannot fit its ammo.
static func store_equipment(pack: Dictionary, stock: Dictionary, index: int, capacity: int=CAPACITY) -> bool:
	if not pack.get("alive",false): return false
	var trial: Dictionary=pack.duplicate(true)
	var payload: Dictionary=CARRY.remove_equipment(trial,index)
	if not payload.has("equipment"): return false
	var ammo: int=int(payload.get("ammo",0))
	if total(stock)+1+ammo>capacity: return false
	var entries: Array=equipment(stock)
	entries.append(payload.equipment)
	stock.equipment=entries
	if ammo>0: stock.ammo=int(stock.get("ammo",0))+ammo
	pack.merge(trial,true)
	return true

static func take_equipment(pack: Dictionary, stock: Dictionary, index: int) -> bool:
	if not pack.get("alive",false): return false
	var entries: Array=equipment(stock)
	if index<0 or index>=entries.size() or not entries[index] is Dictionary: return false
	if not CARRY.receive_equipment(pack,entries[index]): return false
	entries.remove_at(index)
	if entries.is_empty(): stock.erase("equipment")
	return true

# A visual projection of the legacy unit-based stock, not a second inventory.
static func stock_cards(stock: Dictionary) -> Array[Dictionary]:
	var cards: Array[Dictionary]=[]
	for key in KEYS:
		var remaining: int=maxi(0,int(stock.get(key,0)))
		var limit: int=int(CARRY.LIMITS[key])
		# Bound the number of widgets even for very large legacy stocks.
		var shown: int=0
		while remaining>0 and shown<24:
			var count: int=mini(remaining,limit)
			cards.append({"kind":"resource","key":key,"count":count})
			remaining-=count
			shown+=1
		if remaining>0: cards.append({"kind":"reserve","key":key,"count":remaining})
	var entries: Array=equipment(stock)
	for i in range(entries.size()):
		cards.append({"kind":"equipment","index":i,"item":entries[i].duplicate(true)})
	return cards

static func player_cards(pack: Dictionary) -> Array[Dictionary]:
	var cards: Array[Dictionary]=[]
	var slots: Array=pack.get("carry_slots",[])
	for i in range(slots.size()):
		var key: String=str(slots[i])
		var record: Dictionary=CARRY.stack(pack,key)
		var card: Dictionary={"kind":"empty","index":i,"ref":key}
		if not record.is_empty():
			card.merge({"kind":"resource","key":str(record.kind),"count":int(record.count)},true)
		elif key.begins_with("item:"):
			for tool in pack.get("tools",[]):
				if int(tool.id)==int(key.trim_prefix("item:")):
					card.merge({"kind":"equipment","item":tool.duplicate(true)},true)
					break
		elif key.begins_with("armor:"):
			var item: Dictionary=CARRY.armor_item(pack,key)
			if not item.is_empty(): card.merge({"kind":"equipment","item":item},true)
		elif key.begins_with("gun:"):
			card.merge({"kind":"equipment","item":{"kind":"gun","model":key.trim_prefix("gun:")}},true)
		cards.append(card)
	for key in KEYS:
		var excess: int=int(pack.get("resource_overflow",{}).get(key,0))
		if excess>0: cards.append({"kind":"reserve","key":key,"count":excess})
	return cards

# Remove from the chosen physical pile first. A generic total transfer may
# otherwise shrink another pile of the same resource during synchronization.
static func deposit_slot(pack: Dictionary, stock: Dictionary, index: int, amount: int, capacity: int=CAPACITY) -> int:
	if not pack.get("alive",false) or amount<=0: return 0
	CARRY.sync(pack)
	if index<0 or index>=pack.carry_slots.size(): return 0
	var ref: String=pack.carry_slots[index]
	var record: Dictionary=CARRY.stack(pack,ref)
	if record.is_empty(): return 0
	var key: String=str(record.kind)
	if key not in KEYS: return 0
	var moved: int=mini(mini(amount,int(record.count)),maxi(0,capacity-total(stock)))
	if moved<=0: return 0
	pack[key]=int(pack.get(key,0))-moved
	stock[key]=int(stock.get(key,0))+moved
	record.count-=moved
	if int(record.count)==0:
		pack.carry_stacks.erase(ref)
		pack.carry_slots[index]=""
	CARRY.sync(pack)
	return moved

static func card_amount(count: int, mode: int,exact: int=1) -> int:
	count=maxi(0,count)
	if mode==0: return mini(1,count)
	if mode==1: return mini(count,maxi(1,ceili(float(count)/2.0)))
	if mode==3: return mini(count,maxi(1,exact))
	return count

func at_aim() -> Dictionary:
	var w=survival.world
	var target: Dictionary=w.local_interaction_target(5.0)
	return target.get("hit",{})

func aimed_index(hit: Dictionary) -> int:
	if hit.is_empty(): return -1
	return int(hit.collider.get_meta("furniture_index",-1))

# Measure the nearest point on the rotated furniture instead of its floor pivot.
func use_distance(item: Dictionary) -> float:
	if not is_instance_valid(item.get("node")): return INF
	var size:=piece_size(item.kind)
	var local: Vector3=item.node.to_local(survival.world.player.global_position)
	var half:=size*0.5
	return local.distance_to(local.clamp(Vector3(-half.x,0,-half.z),Vector3(half.x,size.y,half.z)))

func interaction_hint(hit: Dictionary) -> String:
	var index := aimed_index(hit)
	if index<0 or index>=pieces.size(): return ""
	var item: Dictionary=pieces[index]
	var distance: float=use_distance(item)
	if WATER_NETWORK.source_kind(str(item.kind)) or WATER_NETWORK.capacity(str(item.kind))>0:
		var pack: Dictionary=survival.world.rules.living("local")
		if distance<=3.5 and CARRY.selected_stack_kind(pack)=="pipe_kit":
			return "Kit de tubulação | "+("Mire no destino e clique • Shift + clique cancela" if is_instance_valid(pipe_origin) else "Clique no coletor ou reservatório de origem")
	if item.kind in ["furnace","recycler"]:
		if distance>=3.5: return "Aproxime-se da máquina"
		if item.kind=="recycler": return "Recicladora • Botão direito para escolher o molde"
		var metal:=RECYCLING.liquid(item)
		if metal!="":
			return "%s líquido ×%d • " % [RECYCLING.METALS[metal],item.smelt_output]+("%d s" % ceili(item.smelt_left) if item.smelt_left>0 else "Use a recicladora a até 5 m")
		return "Fornalha • Botão direito para fundir sucata ou separar materiais"
	if item.kind=="shower":
		return "Chuveiro • Água %d/12 • Higiene %d%%\nBotão direito para banho (3 águas) • Shift + direito para abastecer ou retirar sem água na mochila" % [item.stock.get("water",0),roundi(HYGIENE.level(survival.world.rules.living("local")))]
	if item.kind in ["lamp","switch","floodlight","pump"]:
		var tip: String="Botão direito para ligar ou desligar"
		if item.kind in ["lamp","floodlight"]: tip+=" • Shift + direito muda a luz"
		if item.kind=="pump": tip+=" • Reserva %d/12 • Shift + direito retira água" % item.stock.get("water",0)
		return str(LABELS["furniture_"+item.kind])+" • "+power_status(item)+"\n"+tip
	if item.kind=="water_tank":
		return "Reservatório | %d/%d água bruta\nBotão direito: retirar • Shift + botão direito: depositar" % [int(item.stock.get("water",0)),WATER_NETWORK.TANK_CAPACITY]+pipe_hint(item) if distance<=3.5 else "Aproxime-se do reservatório"
	if item.kind=="water_station":
		if distance>3.5: return "Aproxime-se da estação"
		return "Tratamento | %d/%d bruta | %d/%d potável | %s\nBotão direito: iniciar lote • Shift + botão direito: retirar (potável primeiro)" % [int(item.stock.get("water",0)),WATER_STATION.RAW_CAPACITY,int(item.stock.get("clean_water",0)),WATER_STATION.CAPACITY,("%ds restantes" % ceili(float(item.smelt_left))) if int(item.smelt_output)>0 else "Disponível"]+pipe_hint(item)
	if item.kind=="sprinkler":
		if distance>3.5: return "Aproxime-se do irrigador"
		return "Irrigador | %d/%d água | %s\nBotão direito: ligar/desligar • Shift + botão direito: depositar água equipada ou retirar" % [int(item.stock.get("water",0)),WATER_NETWORK.SPRINKLER_CAPACITY,power_status(item)]+pipe_hint(item)
	if item.kind=="rain_collector":
		return "Coletor de chuva | %d/%d porções de água não tratada\nBotão direito: retirar • Shift + botão direito: depositar" % [int(item.stock.get("water",0)),RAIN_COLLECTOR_CAPACITY] if distance<=3.5 else "Aproxime-se do coletor"
	if item.kind in ["trough_feed","trough_water"]:
		var title: String="Cocho" if item.kind=="trough_feed" else "Bebedouro"
		return "%s | %d/%d porções\nBotão direito: abastecer • Shift + botão direito: retirar" % [title,total(item.stock),NEEDS.CAPACITY]+pipe_hint(item) if distance<=3.5 else "Aproxime-se: "+title
	var names := {"chest":"Baú","bed":"Cama","bench":"Bancada de trabalho","furnace":"Fornalha","generator":"Gerador","lamp":"Luminária","sprinkler":"Irrigador"}
	var name: String=str(names.get(item.kind,LABELS.get("furniture_"+str(item.kind),"Móvel")))
	if item.kind in ["chair","sofa","bed"]:
		if distance>3.5: return "Aproxime-se: "+name
		var seconds: int=int(survival.REST_RECOVERY.INTERVALS[item.kind])
		if item.kind=="bed": return "Cama | F3: dormir • +1 vida/%ds\nBotão direito: renascimento • Shift + botão direito: descansar" % seconds
		return "%s | +1 vida/%ds\nBotão direito: descansar" % [name,seconds]
	if item.kind=="torch":
		if distance>3.5: return "Aproxime-se: "+name
		var state: String="Acesa" if TORCH.burning(item) else ("Apagada" if float(item.fuel_left)>0.0 else "Sem combustível")
		return "Tocha • %s | %ds\nBotão direito: acender/apagar • Shift + botão direito: +1 madeira" % [state,ceili(float(item.fuel_left))]
	if FURNITURE_ART.ORIGINALS.has(item.kind):
		if distance>3.5: return "Aproxime-se: "+name
		if item.kind=="shelf": return "%s • %d/%d unidades\nBotão direito: abrir estante" % [name,total(item.stock),SHELF_CAPACITY]
		return "Mesa • %d/%d unidades\nBotão direito para guardar ou retirar" % [total(item.stock),TABLE_CAPACITY]
	if (item.kind in ["bench","furnace","generator","lamp","sprinkler"] and distance>=3.5) or (item.kind=="chest" and distance>5.5):
		return "Aproxime-se: "+name
	var labels := {"chest":"abrir baú","bed":"definir renascimento","bench":"usar bancada","furnace":"usar fornalha","generator":"abastecer gerador","lamp":"ligar/desligar","sprinkler":"ligar/desligar"}
	if item.kind=="chest": name+=" • %d itens" % total(item.stock)
	if item.kind=="generator": name+=" • %ds de energia" % ceili(float(item.get("fuel_left",0.0)))
	return name+"\nBotão direito • "+str(labels.get(item.kind,"interagir"))+""

# Site reservation rectangles are for natural generation, not interior furniture.
# Inspect actual geometry and the support surface at the player's aim point.
func placement_candidate(hit: Dictionary) -> Vector3:
	if hit.is_empty() or float(hit.normal.y)<0.9: return Vector3.INF
	var w=survival.world
	var body: CollisionObject3D=hit.collider
	if not is_instance_valid(body): return Vector3.INF
	var floor: bool=body in w.build_pieces and int(body.get("kind")) in [2,3,w.BUILD.TRIANGLE]
	if not floor and body.name!="NaturalTerrain": return Vector3.INF
	var at: Vector3=hit.position
	at.x=snappedf(at.x,0.10)
	at.z=snappedf(at.z,0.10)
	if not floor: at.y=w.terrain.grounded(at).y
	return at

static func footprint(at: Vector3,size: Vector3,turn: int=0) -> Rect2:
	var extent := Vector2(size.x,size.z) if posmod(turn,2)==0 else Vector2(size.z,size.x)
	return Rect2(Vector2(at.x,at.z)-extent/2.0,extent)

func placement(hit: Dictionary, kind: String,turn: int=0) -> Vector3:
	var at: Vector3=placement_candidate(hit)
	if at==Vector3.INF: return at
	if kind=="pump" and not near_water(at): return Vector3.INF
	var w=survival.world
	var body: CollisionObject3D=hit.collider
	var floor: bool=body in w.build_pieces and int(body.get("kind")) in [2,3,w.BUILD.TRIANGLE]
	var size: Vector3=piece_size(kind)
	var area: Rect2=footprint(at,size,turn)
	var center := Vector2(at.x,at.z)
	if absf(at.x)>w.MAP_EDGE-2 or absf(at.z)>w.MAP_EDGE-2: return Vector3.INF
	if center.distance_to(Vector2(w.spawn.x,w.spawn.z))<2.0: return Vector3.INF
	if not floor:
		if not w.terrain.dry_area(center,maxf(size.x,size.z)*0.5): return Vector3.INF
		if not w.terrain.flat_area(area): return Vector3.INF
		if not w.terrain.bridge.is_empty() and w.RURAL_BRIDGE.bounds(w.terrain.bridge).intersects(area): return Vector3.INF
	else:
		# Floor and roof slabs are four metres square. Keep the whole footprint
		# on the supporting slab; exact aim within it is no longer center-only.
		var support := Rect2(Vector2(body.global_position.x,body.global_position.z)-Vector2(1.99,1.99),Vector2(3.98,3.98))
		if not support.encloses(area): return Vector3.INF
		if body.kind==w.BUILD.TRIANGLE:
			for x in [area.position.x,area.end.x]:
				for z in [area.position.y,area.end.y]:
					if w.BUILD.triangle_distance(Vector3(x,0,z)-body.global_position,body.turn)>0: return Vector3.INF
	# Farms and other small outdoor objects may lack a physical collider.
	if not floor or at.y<0.3:
		for plot in survival.plots:
			if area.grow(0.30).has_point(Vector2(plot.pos.x,plot.pos.z)): return Vector3.INF
		for camp in survival.camps:
			if is_instance_valid(camp) and area.grow(0.55).has_point(Vector2(camp.position.x,camp.position.z)): return Vector3.INF
		for trap in survival.traps:
			if area.grow(0.4).has_point(Vector2(trap.pos.x,trap.pos.z)): return Vector3.INF
		for pen in survival.homestead.pens:
			if area.grow(0.65).has_point(Vector2(pen.pos.x,pen.pos.z)): return Vector3.INF
	var shape := BoxShape3D.new()
	shape.size=size+Vector3(0.04,0,0.04)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(Basis(Vector3.UP,posmod(turn,4)*PI/2.0),at+Vector3(0,size.y/2+0.035,0))
	query.collision_mask=1|2|4|8
	var exclusions: Array[RID]=[]
	if floor: exclusions.append(body.get_rid())
	if is_instance_valid(moving_node):
		for item in pieces:
			if item.node==moving_node: exclusions.append(item.body.get_rid())
	query.exclude=exclusions
	if not w.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return Vector3.INF
	return at

# Placement uses physical geometry, not virtual loot pickup bounds.
func placement_hit() -> Dictionary:
	var w=survival.world
	var origin: Vector3=w.player.camera.global_position
	var direction: Vector3=-w.player.camera.global_transform.basis.z
	var ignored: Array[RID]=[w.player.get_rid()]
	var moving:=moving_item()
	if not moving.is_empty(): ignored.append(moving.body.get_rid())
	var query := PhysicsRayQueryParameters3D.create(origin,origin+direction*5.0,15,ignored)
	return w.get_world_3d().direct_space_state.intersect_ray(query)

func piece_size(kind: String) -> Vector3:
	if FURNITURE_ART.ORIGINALS.has(kind) or kind in UTILITY_COSTS: return FURNITURE_ART.SIZES[kind]
	match kind:
		"chest": return Vector3(1.1,0.65,0.8)
		"bench": return Vector3(1.4,1.0,0.8)
		"furnace": return Vector3(1.1,1.2,1.1)
		"generator": return Vector3(1.2,0.9,0.85)
		"lamp": return Vector3(0.38,2.2,0.38)
		"sprinkler": return Vector3(0.48,0.85,0.48)
		"trough_feed","trough_water": return Vector3(1.65,0.65,0.85)
		"recycler","rain_collector","water_station","water_tank": return FURNITURE_ART.SIZES[kind]
	return Vector3(0.95,0.48,1.8)

func add_piece(kind: String, at: Vector3, stock: Dictionary={},turn: int=0) -> void:
	var w=survival.world
	var node := Node3D.new()
	w.add_child(node)
	node.position=at
	node.rotation.y=posmod(turn,4)*PI/2.0
	var size: Vector3=piece_size(kind)
	var body: StaticBody3D=w.collider(node,Vector3(0,size.y/2,0),size)
	body.set_meta("furniture_index",pieces.size())
	if kind in UTILITY_COSTS:
		FURNITURE_ART.attach(node,kind)
		if kind=="floodlight": UTILITY.light_fixture(node,kind)
	elif kind=="torch":
		FURNITURE_ART.attach(node,kind)
		var model: Node3D=node.get_node_or_null("OriginalFurniture")
		var tip: float=0.20+float(model.get_meta("model_size",Vector3(0.2,1.0,0.2)).y) if is_instance_valid(model) else size.y
		TORCH.add_effect(node,tip)
	elif FURNITURE_ART.ORIGINALS.has(kind):
		FURNITURE_ART.attach(node,kind)
	elif kind in ["chest","recycler"]:
		FURNITURE_ART.attach(node,kind)
	elif kind=="bench":
		FURNITURE_ART.attach(node,kind)
		FURNITURE_ART.decorate_workbench(node)
		w.PACK_ART.flat_tool(node,true,2,Vector3(-0.25,1.003,-0.08),0.48)
	elif kind=="furnace":
		FURNITURE_ART.attach(node,kind)
		var glow: Node3D=w.box(node,Vector3(0,0.3,-0.59),Vector3(0.42,0.12,0.03),Color("f39b35"))
		glow.name="FurnaceGlow"
		glow.hide()
	elif kind=="generator":
		w.box(node,Vector3(0,0.35,0),Vector3(1.15,0.7,0.8),Color("525b61"))
		w.model(node,"res://assets/survival/Battery_Big.fbx",Vector3(0,0.7,0),0.24,0.55)
	elif kind=="lamp":
		w.box(node,Vector3(0,0.08,0),Vector3(0.38,0.16,0.38),Color("66696c"))
		w.box(node,Vector3(0,1.08,0),Vector3(0.12,2.05,0.12),Color("555f64"))
		UTILITY.light_fixture(node,kind)
	elif kind=="sprinkler":
		w.box(node,Vector3(0,0.08,0),Vector3(0.46,0.16,0.46),Color("66696c"))
		w.box(node,Vector3(0,0.40,0),Vector3(0.12,0.65,0.12),Color("637c85"))
		var head := Node3D.new()
		head.name="SprinklerHead"
		node.add_child(head)
		head.position.y=0.76
		w.box(head,Vector3.ZERO,Vector3(0.48,0.12,0.12),Color("4b99a8"))
	elif kind=="water_station":
		FURNITURE_ART.attach(node,kind)
		var glow: Node3D=w.box(node,Vector3(-0.49,0.30,-0.393),Vector3(0.23,0.12,0.02),Color("ee9b3b"))
		glow.name="TreatmentGlow"
		glow.hide()
	elif kind in ["rain_collector","water_tank"]:
		FURNITURE_ART.attach(node,kind)
		var gauge_z: float=-0.76 if kind=="water_tank" else -0.49
		var gauge: Node3D=w.box(node,Vector3(0.32,0.63,gauge_z),Vector3(0.10,0.58,0.035),Color("333b40"))
		gauge.name="RainGauge"
		var level: Node3D=w.box(node,Vector3(0.32,0.36,gauge_z-0.025),Vector3(0.075,0.52,0.025),Color("8ab8cd"))
		level.name="RainLevel"
	elif kind in ["trough_feed","trough_water"]:
		var color: Color=Color("987044") if kind=="trough_feed" else Color("697f85")
		w.box(node,Vector3(0,0.19,0),Vector3(1.6,0.18,0.8),color.darkened(0.2))
		for x in [-0.77,0.77]:
			w.box(node,Vector3(x,0.44,0),Vector3(0.10,0.42,0.85),color)
		for z in [-0.38,0.38]:
			w.box(node,Vector3(0,0.44,z),Vector3(1.45,0.42,0.09),color)
		for x in [-0.55,0.55]:
			w.box(node,Vector3(x,0.08,0),Vector3(0.15,0.16,0.7),color.darkened(0.25))
		var fill: Node3D=w.box(node,Vector3(0,0.36,0),Vector3(1.43,0.05,0.65),Color("9cab54") if kind=="trough_feed" else Color("5babc9"))
		fill.name="TroughFill"
	else:
		FURNITURE_ART.attach(node,"bed")
	var label := Label3D.new()
	label.position.y=size.y+0.35
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.004
	label.font_size=32
	label.text="BAU | F2" if kind=="chest" else ("BANCADA | F8" if kind=="bench" else ("FORNALHA | F9" if kind=="furnace" else "CAMA | F3"))
	if FURNITURE_ART.ORIGINALS.has(kind): label.text=str(LABELS["furniture_"+kind]).to_upper()
	if kind in UTILITY_COSTS: label.text=LABELS["furniture_"+kind].to_upper()
	if kind=="recycler": label.text="RECICLADORA"
	if kind=="generator": label.text="GERADOR | F11"
	if kind=="lamp": label.text="LUMINARIA | F12"
	if kind=="sprinkler": label.text="IRRIGADOR | SHIFT+F12"
	node.add_child(label)
	label.hide()
	var clean := clean_stock(stock)
	if kind in ["pump","shower"]: clean={"water":clampi(int(clean.get("water",0)),0,12)}
	if kind in ["rain_collector","water_tank"]: clean={"water":clampi(int(clean.get("water",0)),0,WATER_NETWORK.TANK_CAPACITY if kind=="water_tank" else RAIN_COLLECTOR_CAPACITY)}
	if kind=="water_station": clean={"clean_water":clampi(int(clean.get("clean_water",0)),0,WATER_STATION.CAPACITY),"water":clampi(int(clean.get("water",0)),0,WATER_STATION.RAW_CAPACITY)}
	if kind=="sprinkler": clean={"water":clampi(int(clean.get("water",0)),0,WATER_NETWORK.SPRINKLER_CAPACITY)}
	if kind in ["trough_feed","trough_water"]:
		for key in clean.keys():
			if not NEEDS.accepts(kind,str(key)): clean.erase(key)
	pieces.append({"kind":kind,"at":at,"node":node,"stock":clean,"smelt_left":0.0,"smelt_output":0,"smelt_kind":"iron","fuel_left":0.0,"enabled":kind!="torch","label":label,"body":body,"turn":posmod(turn,4),"bounds":footprint(at,size,turn),"rain_fill":0.0})
	if kind in POWER.INPUTS: pieces.back().wired=true
	if kind in ["trough_feed","trough_water"]: update_trough(pieces.back())
	if kind in ["rain_collector","water_tank"]: update_rain_collector(pieces.back())
	w.navigation_dirty=true

# Contextual E only interacts with an existing piece; it never places furniture.
func interact_existing(index: int,alternate: bool=false) -> void:
	var w=survival.world
	if survival.market_open or w.rules.living("local").is_empty(): return
	if index<0 or index>=pieces.size(): return
	var item: Dictionary=pieces[index]
	if not is_instance_valid(item.get("node")) or item.node.is_queued_for_deletion(): return
	var kind: String=str(item.kind)
	var reach: float=5.5 if kind in ["chest","bed"] else 3.5
	if use_distance(item)>reach:
		w.message("Aproxime-se do móvel")
		return
	if WATER_NETWORK.capacity(kind)>0 and Input.is_physical_key_pressed(KEY_CTRL):
		if not item.has("pipe_source"):
			w.message("Não há tubulação conectada")
		elif alternate:
			if WATER_NETWORK.disconnect_pipe(w.rules.living("local"),item,Callable(w,"drop_crafted_output")):
				update_water_pipe(item,{})
				w.message("Tubulação removida")
			else: w.message("Sem espaço para recuperar a tubulação")
		else:
			item.pipe_open=not bool(item.get("pipe_open",true))
			w.message("Válvula aberta" if item.pipe_open else "Válvula fechada")
		if is_instance_valid(w.inventory): w.inventory.apply_selected()
		w.refresh()
		return
	if CARRY.selected_stack_kind(w.rules.living("local"))=="pipe_kit" and (WATER_NETWORK.source_kind(kind) or WATER_NETWORK.capacity(kind)>0):
		interact_pipe_kit(item,alternate)
		return
	pipe_origin=null
	match kind:
		"recycler": open_furnace(index)
		"shower": use_shower(item,alternate)
		"switch": use_power(index)
		"pump":
			if alternate: draw_water(item)
			else: use_power(index)
		"lamp","floodlight":
			if alternate:
				item.tone=(int(item.get("tone",0))+1)%3
				w.message("Iluminação • "+UTILITY.MODES[item.tone])
				tick_power(0)
			else: use_power(index)
		"chest","shelf","table": open(index)
		"chair","sofa": survival.begin_rest(item)
		"trough_feed","trough_water": use_trough(item,alternate)
		"rain_collector","water_tank": use_rain_collector(item,alternate)
		"water_station": use_water_station(item,alternate)
		"sprinkler":
			if alternate:
				var pack: Dictionary=w.rules.living("local")
				var deposit: bool=CARRY.selected_stack_kind(pack)=="water"
				var moved: int=transfer(pack,item.stock,"water",1,deposit,WATER_NETWORK.SPRINKLER_CAPACITY)
				w.message(("Água depositada" if deposit else "Água retirada") if moved>0 else "Sem água ou espaço")
				if is_instance_valid(w.inventory): w.inventory.apply_selected()
				w.refresh()
			else: use_power(index)
		"generator": use_power(index)
		"torch":
			var was_lit: bool=TORCH.burning(item)
			var fuel_before: float=float(item.fuel_left)
			w.message(TORCH.interact(w.rules.living("local"),item,alternate))
			var lit: bool=TORCH.burning(item)
			if was_lit!=lit:
				w.structure_sound("torch_ignite" if lit else "torch_extinguish",item.at+Vector3.UP)
			elif float(item.fuel_left)>fuel_before:
				w.structure_sound("refuel",item.at+Vector3.UP*0.5)
			TORCH.update_visual(item,torch_phase)
			if is_instance_valid(w.inventory): w.inventory.apply_selected()
			w.refresh()
		"bench":
			if survival.near_bench(): survival.open_market(true,true)
			else: w.message("Aproxime-se da bancada")
		"furnace": open_furnace(index)
		"bed":
			if alternate:
				survival.begin_rest(item)
			else:
				active_bed=index
				update_beds()
				w.message("Renascimento definido. F3 para dormir. Shift + botão direito para descansar.")

func use(kind: String) -> void:
	var w=survival.world
	if survival.market_open or w.rules.living("local").is_empty(): return
	if kind=="bed":
		var car: Node3D=w.aimed_vehicle(4.5)
		if is_instance_valid(car) and car.get_meta("modules",{}).get("front","")=="bed":
			survival.open_sleep({"kind":"bed","node":w.vehicle_rest_bed(car),"vehicle":car})
			return
	var hit := at_aim()
	var index := aimed_index(hit)
	if index>=0 and index<pieces.size():
		if pieces[index].kind!=kind:
			w.message("Use o botão direito para interagir com o móvel na mira.")
			return
		if kind=="bed": survival.open_sleep(pieces[index])
		else: interact_existing(index)
		return
	if w.creative_mode:
		begin_placement(kind)
		return
	# Shortcuts obey the same portable-item workflow as crafting menus.
	var pack: Dictionary=w.rules.living("local")
	if int(pack.get("furniture_"+kind,0))>0:
		begin_placement(kind,true)
	else:
		w.message(survival.fabricate("place_"+kind))

static func recipe_cost(kind: String) -> Dictionary:
	if UTILITY_COSTS.has(kind): return UTILITY_COSTS[kind].duplicate()
	if DECOR_COSTS.has(kind): return DECOR_COSTS[kind].duplicate()
	if POWER.COSTS.has(kind): return POWER.COSTS[kind].duplicate()
	match kind:
		"recycler": return RECYCLING.COST.duplicate()
		"chest","bench": return {"wood":12}
		"bed": return {"wood":16}
		"furnace": return {"stone":20}
		"trough_feed": return {"wood":8}
		"trough_water": return {"wood":6,"iron":2}
		"rain_collector": return {"wood":8,"iron":4,"cloth":2}
		"water_station": return WATER_STATION.BUILD_COST.duplicate()
		"water_tank": return WATER_NETWORK.TANK_COST.duplicate()
		"torch": return {"wood":3,"stone":2}
	return {}

func recipe_error(kind: String) -> String:
	var cost: Dictionary=recipe_cost(kind)
	var pack: Dictionary=survival.world.rules.living("local")
	if cost.is_empty() or pack.is_empty(): return "Receita indisponível"
	if pieces.size()>=LIMIT: return "Limite de %d móveis" % LIMIT
	if survival.world.creative_mode: return ""
	for key in cost:
		if int(pack.get(key,0))<int(cost[key]): return "Precisa de %d %s" % [int(cost[key]),LABELS.get(key,key)]
	return ""

# Direct shortcuts and visual catalogue share exactly the same validation/payment.
func place_piece(kind: String,hit: Dictionary,turn: int=0,precrafted: bool=false) -> bool:
	var w=survival.world
	var error: String=placement_error(kind,precrafted)
	if not error.is_empty():
		w.message(error)
		return false
	var at: Vector3=placement(hit,kind,turn)
	if at==Vector3.INF:
		w.message("Escolha um espaço livre no chão ou piso. Q gira o móvel.")
		return false
	var pack: Dictionary=w.rules.living("local")
	var changes: Dictionary={}
	if precrafted: changes["furniture_"+kind]=-1
	else:
		for key in recipe_cost(kind): changes[key]=-int(recipe_cost(kind)[key])
	if not w.creative_mode and not CARRY.try_change(pack,changes): return false
	add_piece(kind,at,{},turn)
	w.structure_sound("place",at)
	if not w.creative_mode and kind in ["generator","lamp","sprinkler"]: w.rules.gain(pack,8,0)
	if kind=="bed":
		active_bed=pieces.size()-1
		update_beds()
	var hints: Dictionary={"chest":"Baú construído. Mire e clique com o botão direito.","bench":"Bancada construída. Aproxime-se e clique com o botão direito.","furnace":"Fornalha construída. Mire e clique com o botão direito.","bed":"Cama instalada. Renascimento definido.","generator":"Gerador: botão direito para abastecer com carvão","lamp":"Use B → Fios para conectar a luminária","sprinkler":"Use B → Fios e Canos para ligar o irrigador","switch":"B → Fios • Ligue o gerador ao interruptor e depois aos aparelhos","floodlight":"B → Fios • Shift + botão direito muda a iluminação","pump":"B → Fios para receber energia e Canos para enviar água","shower":"Use B → Canos ou abasteça com Shift + botão direito"}
	w.message(hints.get(kind,"Construído"))
	return true

# The live object stays at its origin until the new position is confirmed.
# Resolve it by node so moving a container preserves the contents and bed index.
func move_error(item: Dictionary) -> String:
	if item.is_empty() or not is_instance_valid(item.node) or item.node.is_queued_for_deletion(): return "Móvel indisponível"
	if use_distance(item)>5.0: return "Fique a até 5 m do móvel"
	var lock:=POWER.connection_lock(item,pieces)
	if not lock.is_empty(): return lock
	if item.has("pipe_source"): return "Desconecte a tubulação primeiro"
	for other in pieces:
		if other.get("pipe_source",Vector3.INF)==item.at: return "Desconecte a tubulação primeiro"
	if survival.rest_active() and survival.rest_session.get("node")==item.node: return "Encerre o descanso primeiro"
	return ""

func moving_item() -> Dictionary:
	if is_instance_valid(moving_node):
		for item in pieces:
			if item.node==moving_node: return item
	return {}

func relocate(at: Vector3) -> bool:
	var item:=moving_item()
	if at==Vector3.INF or not move_error(item).is_empty(): return false
	item.node.position=at
	item.node.rotation.y=placement_turn*PI/2.0
	item.at=at
	item.turn=placement_turn
	item.bounds=footprint(at,piece_size(item.kind),placement_turn)
	survival.world.navigation_dirty=true
	survival.world.structure_sound("place",at)
	survival.world.message("Móvel reposicionado")
	return true

func begin_placement(kind: String,precrafted: bool=false,source: Dictionary={}) -> bool:
	var w=survival.world
	var error: String=placement_error(kind,precrafted) if source.is_empty() else move_error(source)
	if not error.is_empty():
		w.message(error)
		return false
	cancel_placement()
	if not source.is_empty(): moving_node=source.node
	placement_kind=kind
	placement_precrafted=precrafted
	placement_turn=int(source.get("turn",0))
	w.player.build_mode=false
	w.player.cancel_consumption()
	w.player.suppress_attack_until_release=true
	w.player.suppress_support_until_release=true
	w.player.preview_tap=false
	placement_preview=Node3D.new()
	placement_preview.name="FurniturePlacementPreview"
	placement_material=StandardMaterial3D.new()
	placement_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	placement_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	w.add_child(placement_preview)
	FURNITURE_ART.attach(placement_preview,kind,1.0,Vector3.ZERO,placement_material)
	placement_preview.hide()
	placement_status="Mire em solo plano ou piso livre"
	placement_ok=false
	return true

func cancel_placement() -> void:
	moving_node=null
	placement_kind=""
	placement_precrafted=false
	placement_turn=0
	placement_commit=false
	if is_instance_valid(placement_preview):
		placement_preview.hide()
		placement_preview.queue_free()
	placement_preview=null

func update_placement() -> void:
	if placement_kind.is_empty(): return
	var w=survival.world
	if w.rules.living("local").is_empty() or w.gameplay_ui_open() or is_instance_valid(w.player.car) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		cancel_placement()
		return
	var hit: Dictionary=placement_hit()
	var candidate: Vector3=placement_candidate(hit)
	var at: Vector3=placement(hit,placement_kind,placement_turn)
	var error: String=move_error(moving_item()) if moving_node!=null else placement_error(placement_kind,placement_precrafted)
	var valid: bool=at!=Vector3.INF and error.is_empty()
	if is_instance_valid(placement_preview):
		placement_preview.visible=candidate!=Vector3.INF
		if candidate!=Vector3.INF:
			placement_preview.position=candidate
			placement_preview.rotation.y=placement_turn*PI/2.0
			placement_material.albedo_color=Color(0.12,0.85,0.95,0.38) if valid else Color(1,0.2,0.2,0.4)
	if placement_kind=="pump" and candidate!=Vector3.INF and not near_water(candidate): error="Coloque a bomba em terra firme a até 6 m do rio ou lago"
	placement_ok=valid
	placement_status="Local válido" if valid else (error if not error.is_empty() else "Mire em solo plano ou piso livre")
	w.interaction_hint.text="Posicionar móvel | Q gira • Clique confirma • botão direito cancela\n"+placement_status
	if placement_commit:
		placement_commit=false
		if not valid:
			w.message(error if not error.is_empty() else "Escolha um piso livre")
			return
		var placed:=relocate(at) if moving_node!=null else place_piece(placement_kind,hit,placement_turn,placement_precrafted)
		if placed:
			cancel_placement()
			w.interaction_hint.text=""
			if is_instance_valid(w.inventory): w.inventory.apply_selected()
			w.player.suppress_attack_until_release=true
			w.refresh()

func use_power(index: int) -> void:
	var w=survival.world
	var item: Dictionary=pieces[index]
	if use_distance(item)>=3.5:
		w.message("Aproxime-se do equipamento")
		return
	if item.kind=="generator":
		if POWER.refuel(w.rules.living("local"),item):
			w.message("+120 s de energia")
			w.structure_sound("refuel",item.at+Vector3.UP*0.5)
		else: w.message("Precisa de 1 carvao ou tanque ja cheio")
	else:
		item.enabled=not bool(item.enabled)
		w.structure_sound("light_click",item.at+Vector3.UP*0.5)
		w.message(str(LABELS["furniture_"+item.kind])+" • "+power_status(item))
	tick_power(0.0)
	w.refresh()

func tick_power(dt: float) -> void:
	POWER.advance(pieces,dt)
	torch_phase=fmod(torch_phase+maxf(0.0,dt),TAU*100.0)
	for item in pieces:
		if item.kind=="torch":
			TORCH.advance(item,dt)
			TORCH.update_visual(item,torch_phase+float(item.at.x)*0.7+float(item.at.z)*0.4)
			item.label.text="TOCHA | %ds" % ceili(float(item.fuel_left)) if TORCH.burning(item) else "TOCHA APAGADA"
		elif item.kind=="generator":
			item.label.text="GERADOR | %ds | F11" % ceili(float(item.fuel_left))
		elif item.kind in ["lamp","floodlight"]:
			var powered: bool=POWER.is_powered(item,pieces)
			UTILITY.update_light(item,powered)
			item.label.text="LUZ | F12" if powered else ("SEM ENERGIA | F12" if item.enabled else "DESLIGADA | F12")
		elif item.kind=="sprinkler":
			var powered: bool=POWER.is_powered(item,pieces)
			var head: Node3D=item.node.get_node_or_null("SprinklerHead")
			var watered: bool=float(item.get("smelt_left",0.0))>0.0 or int(item.stock.get("water",0))>0
			if is_instance_valid(head): head.rotate_y(float(item.get("irrigating_time",0.0))*3.0 if dt>0.0 else 0.0)
			item.label.text=("DESLIGADO" if not item.enabled else ("SEM ENERGIA" if not powered else ("IRRIGANDO" if watered else "SEM ÁGUA")))+" | SHIFT+F12"

func open_furnace(index: int) -> void:
	if survival.market_open or use_distance(pieces[index])>=3.5: return
	survival.market_open=true
	survival.active_shop=pieces[index].kind
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var panel:=preload("res://game/foundry_panel.gd").new()
	survival.market_layer=panel
	survival.add_child(panel)
	panel.setup(self,pieces[index])

func update_furnace(item: Dictionary) -> void:
	var left := float(item.smelt_left)
	var output := int(item.smelt_output)
	var liquid:=RECYCLING.liquid(item)
	item.label.text="FORNALHA"
	if left>0: item.label.text+=" | %ds" % ceili(left)
	elif output>0: item.label.text+=" | "+("MOLDAR" if liquid!="" else "RECOLHER")
	var glow: Node3D=item.node.get_node_or_null("FurnaceGlow")
	if is_instance_valid(glow): glow.visible=left>0 or liquid!=""

func tick_furnaces(dt: float) -> void:
	for item in pieces:
		if item.kind=="water_station":
			WATER_STATION.advance(item,dt)
			update_water_station(item)
			continue
		if item.kind!="furnace" or float(item.smelt_left)<=0: continue
		item.smelt_left=maxf(0.0,float(item.smelt_left)-dt)
		update_furnace(item)

func bounds() -> Array:
	var result: Array=[]
	for item in pieces: result.append(item.bounds)
	return result

func dismantle(expected: Node3D=null) -> void:
	var w=survival.world
	var hit:=at_aim()
	if expected!=null:
		var aimed:=aimed_index(hit)
		if aimed<0 or aimed>=pieces.size() or pieces[aimed].node!=expected: return
	if not hit.is_empty() and hit.collider.has_meta("house_key"):
		w.message(survival.settlement.salvage.dismantle(w,hit))
		return
	var index := aimed_index(hit)
	if index<0 or index>=pieces.size():
		w.message("Mire no móvel ou objeto a desmontar")
		return
	var item: Dictionary=pieces[index]
	var error:=removal_error(item)
	if not error.is_empty():
		w.message(error)
		return
	var pack: Dictionary=w.rules.living("local")
	if pack.is_empty(): return
	var receipt: Dictionary=w.recover_build_materials(w.player,pack,recovery(item.kind))
	if not receipt.ok:
		w.message(receipt.message)
		return
	if survival.rest_active() and survival.rest_session.get("node")==item.node: survival.stop_rest("Descanso encerrado.")
	w.structure_sound("break",item.at)
	if w.interaction_highlight.focused==item.node: w.interaction_highlight.clear()
	item.body.collision_layer=0
	item.node.queue_free()
	pieces.remove_at(index)
	for i in range(pieces.size()): pieces[i].body.set_meta("furniture_index",i)
	if active_bed==index: active_bed=-1
	elif active_bed>index: active_bed-=1
	update_beds()
	w.navigation_dirty=true
	w.message("Móvel desmontado • "+str(receipt.message))

static func recovery(kind: String) -> Dictionary:
	var reward: Dictionary={}
	var bill:=recipe_cost(kind)
	for key in bill:
		var amount:=floori(float(bill[key])*0.5)
		if amount>0: reward[key]=amount
	return reward

func removal_error(item: Dictionary) -> String:
	var lock:=POWER.connection_lock(item,pieces)
	if not lock.is_empty(): return lock
	if item.has("pipe_source"): return "Desconecte a entrada com Ctrl + Shift + botão direito"
	for other in pieces:
		if other.get("pipe_source",Vector3.INF)==item.at: return "Desconecte as tubulações nos destinos primeiro"
	if total(item.stock)>0: return "Esvazie o móvel antes de desmontar"
	if int(item.get("smelt_output",0))>0 or (item.kind!="torch" and float(item.get("fuel_left",0.0))>0) or TORCH.burning(item):
		return "Retire o produto ou aguarde o combustível acabar"
	return ""

func update_beds() -> void:
	for i in range(pieces.size()):
		if pieces[i].kind=="bed": pieces[i].label.text="CAMA ATIVA | F3" if i==active_bed else "CAMA | F3"

func respawn(fallback: Vector3) -> Vector3:
	if active_bed<0 or active_bed>=pieces.size() or pieces[active_bed].kind!="bed": return fallback
	var w=survival.world
	var bed: Vector3=pieces[active_bed].at
	var space: PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
	for offset in [Vector3(1.25,0,0),Vector3(-1.25,0,0),Vector3(0,0,1.65),Vector3(0,0,-1.65)]:
		var pos: Vector3=bed+offset
		var ray:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*0.35,pos-Vector3.UP*0.55,1,[w.player.get_rid()])
		var surface:=space.intersect_ray(ray)
		if not surface.is_empty() and surface.collider in w.build_pieces and surface.collider.kind in [2,3,w.BUILD.TRIANGLE]:
			pos.y=surface.position.y
		else:
			pos=w.terrain.grounded(pos)
			if absf(pos.y-bed.y)>0.55 or not w.terrain.dry_area(Vector2(pos.x,pos.z),0.45): continue
		var shape := CapsuleShape3D.new()
		shape.radius=0.43
		shape.height=1.8
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape=shape
		query.transform=Transform3D(Basis.IDENTITY,Vector3(pos.x,maxf(pos.y,bed.y)+1.0,pos.z))
		query.collision_mask=1|2|4|8
		query.exclude=[w.player.get_rid()]
		if space.intersect_shape(query,1).is_empty(): return query.transform.origin
	return fallback

func nearby_car() -> Node3D:
	var car: Node3D=survival.world.aimed_vehicle(4.5)
	if not is_instance_valid(car) or not str(car.get_meta("driver","")).is_empty(): return null
	return car

func vehicle_access() -> bool:
	var w=survival.world
	if not is_instance_valid(selected_car) or selected_car.is_queued_for_deletion() or selected_car not in w.cars: return false
	if not is_instance_valid(w.player) or w.rules.living("local").is_empty(): return false
	var owner: String=str(selected_car.get_meta("driver",""))
	if cabin_storage:
		return w.player.car==selected_car and owner=="local" and absf(w.player.drive_speed)<=0.05 and absf(float(selected_car.get_meta("speed",0.0)))<=0.05
	return not is_instance_valid(w.player.car) and owner.is_empty() and w.player.global_position.distance_to(selected_car.global_position)<4.5

# In the driver's seat only inventory transfers are available. Recheck on
# every callback in case an old panel closes or the parked vehicle moves.
func service_access() -> bool:
	return is_instance_valid(survival) and survival.market_open and survival.active_shop=="vehicle_storage" and not cabin_storage and vehicle_access()

func open_driver_storage() -> void:
	var w=survival.world
	if w.gameplay_ui_open() or w.client_mode or not is_instance_valid(w.player.car): return
	selected_car=w.player.car
	cabin_storage=true
	if not vehicle_access():
		cabin_storage=false
		w.message("Pare o veículo para acessar o porta-malas.")
		return
	selected_chest=-1
	selected_chest_node=null
	open_storage(true)

func open_vehicle() -> void:
	if survival.market_open: return
	selected_car=nearby_car()
	if not vehicle_access():
		survival.world.message("Mire em um veiculo estacionado ao alcance.")
		return
	selected_chest=-1
	selected_chest_node=null
	open_storage(true)

func open(index: int) -> void:
	if survival.market_open or index<0 or index>=pieces.size() or not is_storage_kind(str(pieces[index].kind)): return
	selected_car=null
	selected_chest=index
	selected_chest_node=pieces[index].node
	if chest_access():
		survival.world.structure_sound("chest",pieces[selected_chest].at)
		open_storage(false)

func chest_access() -> bool:
	var w=survival.world
	if not is_instance_valid(selected_chest_node) or not is_instance_valid(w.player) or is_instance_valid(w.player.car) or w.rules.living("local").is_empty(): return false
	# Resolve by node, not array position: dismantling another piece can shift indices.
	for i in range(pieces.size()):
		if pieces[i].node==selected_chest_node and is_storage_kind(str(pieces[i].kind)):
			selected_chest=i
			return use_distance(pieces[i])<=(3.5 if pieces[i].kind!="chest" else 5.5)
	return false

func open_storage(vehicle: bool) -> void:
	clear_storage_feedback()
	storage_session+=1
	survival.market_open=true
	survival.active_shop="vehicle_storage" if vehicle else "storage"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer=30
	survival.add_child(layer)
	survival.market_layer=layer
	var bg := ColorRect.new()
	bg.color=UI.OVERLAY
	UI.apply(bg)
	layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size=Vector2(1040,0)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",8)
	panel.add_child(col)
	var header := HBoxContainer.new()
	col.add_child(header)
	var title := Label.new()
	storage_target_name="Porta-malas" if vehicle else str(LABELS["furniture_"+pieces[selected_chest].kind])
	title.text=storage_target_name.to_upper()
	title.add_theme_font_size_override("font_size",24)
	title.add_theme_color_override("font_color",UI.ACCENT)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text="Fechar [Esc]"
	close.pressed.connect(survival.close_market)
	header.add_child(close)
	summary=Label.new()
	col.add_child(summary)
	capacity_bar=ProgressBar.new()
	capacity_bar.custom_minimum_size=Vector2(0,8)
	capacity_bar.show_percentage=false
	col.add_child(capacity_bar)
	var controls := HBoxContainer.new()
	col.add_child(controls)
	var instruction := Label.new()
	instruction.text="Clique ou arraste para o outro lado. Quantidade:"
	instruction.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.add_child(instruction)
	transfer_amount=OptionButton.new()
	for label in ["1 unidade","Metade","Pilha inteira","Quantidade exata"]: transfer_amount.add_item(label)
	transfer_amount.select(2)
	controls.add_child(transfer_amount)
	exact_amount=SpinBox.new()
	exact_amount.min_value=1
	exact_amount.max_value=1000000
	exact_amount.step=1
	exact_amount.value=1
	exact_amount.custom_minimum_size.x=108
	controls.add_child(exact_amount)
	exact_amount.hide()
	transfer_amount.item_selected.connect(func(index: int): exact_amount.visible=index==3)
	var filters := HBoxContainer.new()
	col.add_child(filters)
	storage_search=LineEdit.new()
	storage_search.placeholder_text="Buscar no recipiente..."
	storage_search.clear_button_enabled=true
	storage_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(storage_search)
	storage_filter=OptionButton.new()
	for category_name in STORAGE_VIEW.CATEGORIES: storage_filter.add_item(category_name)
	filters.add_child(storage_filter)
	storage_sort=OptionButton.new()
	for label in ["Ordem original","Maior quantidade","Nome A–Z"]: storage_sort.add_item(label)
	filters.add_child(storage_sort)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",16)
	col.add_child(columns)
	player_grid=make_storage_grid(columns,"MÃOS / MOCHILA  →  GUARDAR",true)
	storage_grid=make_storage_grid(columns,"RECIPIENTE  →  RETIRAR",false)
	storage_count=Label.new()
	col.add_child(storage_count)
	var bulk := HBoxContainer.new()
	col.add_child(bulk)
	deposit_resources_button=Button.new()
	deposit_resources_button.text="Guardar todos os recursos"
	deposit_resources_button.tooltip_text="Inclui materiais, alimentos, munição de reserva e combustível. Não guarda equipamentos."
	deposit_resources_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	deposit_resources_button.pressed.connect(move_resources.bind(true))
	bulk.add_child(deposit_resources_button)
	withdraw_resources_button=Button.new()
	withdraw_resources_button.text="Retirar recursos filtrados"
	withdraw_resources_button.tooltip_text="Retira os tipos de recurso mostrados no recipiente até o limite da mochila. Não retira equipamentos."
	withdraw_resources_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	withdraw_resources_button.pressed.connect(move_resources.bind(false))
	bulk.add_child(withdraw_resources_button)
	var note := Label.new()
	note.text="Capacidade em unidades. Transferências em lote não movem equipamentos."
	note.modulate=Color("b5c9d9")
	col.add_child(note)
	if vehicle and not cabin_storage:
		refuel_button=Button.new()
		refuel_button.text="Abastecer (+25% por galão da mochila)"
		refuel_button.pressed.connect(refuel_vehicle)
		col.add_child(refuel_button)
		body_repair=Button.new()
		body_repair.pressed.connect(repair_body)
		col.add_child(body_repair)
		component_status=Label.new()
		component_status.add_theme_font_size_override("font_size",13)
		component_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		col.add_child(component_status)
		var maintenance := HBoxContainer.new()
		col.add_child(maintenance)
		repair_component_choice=OptionButton.new()
		for part_name in VEHICLES.COMPONENT_NAMES: repair_component_choice.add_item(part_name)
		maintenance.add_child(repair_component_choice)
		repair_component_detail=Label.new()
		repair_component_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		repair_component_detail.add_theme_font_size_override("font_size",13)
		maintenance.add_child(repair_component_detail)
		repair_component_button=Button.new()
		repair_component_button.text="Reparar"
		repair_component_button.pressed.connect(repair_selected_component)
		maintenance.add_child(repair_component_button)
		replace_component_button=Button.new()
		replace_component_button.text="Substituir"
		replace_component_button.pressed.connect(replace_selected_component)
		maintenance.add_child(replace_component_button)
		repair_component_choice.item_selected.connect(func(_index: int): update_ui())
		if int(selected_car.get_meta("car_index",0))==2:
			var modular := HBoxContainer.new()
			col.add_child(modular)
			module_status=Label.new()
			module_status.add_theme_font_size_override("font_size",12)
			module_status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			modular.add_child(module_status)
			module_slot_choice=OptionButton.new()
			module_slot_choice.add_item("Encaixe dianteiro")
			module_slot_choice.add_item("Encaixe traseiro")
			modular.add_child(module_slot_choice)
			module_item_choice=OptionButton.new()
			for module in VEHICLES.MODULE_KINDS: module_item_choice.add_item(str(VEHICLES.MODULE_LABELS[module]))
			modular.add_child(module_item_choice)
			module_install_button=Button.new()
			module_install_button.text="Instalar"
			module_install_button.pressed.connect(install_vehicle_module)
			modular.add_child(module_install_button)
			module_remove_button=Button.new()
			module_remove_button.text="Retirar"
			module_remove_button.pressed.connect(remove_vehicle_module)
			modular.add_child(module_remove_button)
			module_rest_button=Button.new()
			module_rest_button.text="Descansar"
			module_rest_button.pressed.connect(rest_in_vehicle)
			modular.add_child(module_rest_button)
			module_slot_choice.item_selected.connect(func(_index: int): update_ui())
			module_item_choice.item_selected.connect(func(_index: int): update_ui())
		else: clear_module_controls()
	else:
		clear_module_controls()
		refuel_button=null
		component_status=null
		repair_component_choice=null
		repair_component_detail=null
		repair_component_button=null
		replace_component_button=null
	storage_notice=Label.new()
	storage_notice.text="Saia do veículo para acessar a manutenção e os módulos." if cabin_storage else "Clique ou arraste uma pilha ou equipamento para o outro painel."
	col.add_child(storage_notice)
	storage_search.text_changed.connect(func(_value: String): update_ui())
	storage_filter.item_selected.connect(func(_index: int): update_ui())
	storage_sort.item_selected.connect(func(_index: int): update_ui())
	storage_fx=STORAGE_FX.new()
	storage_fx.name="StorageTransferFeedback"
	bg.add_child(storage_fx)
	storage_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	storage_signature=""
	update_ui()

func make_storage_grid(parent: Control, heading: String, deposit: bool) -> GridContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	var title := Label.new()
	title.text=heading
	title.add_theme_font_size_override("font_size",16)
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(506,350)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := STORAGE_GRID.new()
	grid.storage=self
	grid.deposit=deposit
	grid.mouse_filter=Control.MOUSE_FILTER_PASS
	grid.custom_minimum_size=Vector2(492,340)
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.columns=4
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	scroll.add_child(grid)
	return grid

func card_icon(card: Dictionary) -> String:
	if card.kind=="equipment": return ITEM_PRESENTATION.equipment_icon(card.item)
	return ITEM_PRESENTATION.resource_icon(str(card.get("key","")))

func fill_storage_grid(grid: GridContainer, cards: Array[Dictionary], deposit: bool) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for card in cards:
		var button := STORAGE_CARD.new()
		button.storage=self
		button.card=card.duplicate(true)
		button.deposit=deposit
		button.custom_minimum_size=Vector2(120,62)
		button.add_theme_font_size_override("font_size",12)
		button.clip_text=true
		var prefix: String=""
		if deposit and card.has("index"):
			var index: int=int(card.index)
			prefix=("Mão %d" % (index+1) if index<2 else "Espaço %d" % (index+1))+"  |  "
		if card.kind=="empty":
			button.text=prefix+"Vazio"
			button.focus_mode=Control.FOCUS_NONE
			button.tooltip_text="Espaço vazio: solte um item do outro painel."
		else:
			var description: String=LOOT.describe({"equipment":card.item}) if card.kind=="equipment" else "%s ×%d" % [LABELS[card.key],int(card.count)]
			if card.kind=="reserve": prefix="Reserva | "
			button.text=description
			button.tooltip_text=prefix+description+"\nClique ou arraste para "+("guardar" if deposit else "retirar")
			button.icon=ITEM_PRESENTATION.texture(card_icon(card))
			button.add_theme_constant_override("icon_max_width",22)
		grid.add_child(button)
	if cards.is_empty():
		var empty := STORAGE_CARD.new()
		empty.storage=self
		empty.deposit=deposit
		empty.text="Vazio"
		empty.tooltip_text="Solte itens aqui."
		empty.custom_minimum_size=Vector2(120,62)
		empty.focus_mode=Control.FOCUS_NONE
		grid.add_child(empty)

func update_ui() -> void:
	if not is_instance_valid(summary): return
	var vehicle: bool=survival.active_shop=="vehicle_storage"
	if vehicle and not vehicle_access(): return
	if not vehicle and (survival.active_shop!="storage" or not chest_access()): return
	var stock: Dictionary=selected_car.get_meta("cargo") if vehicle else pieces[selected_chest].stock
	var capacity: int=VEHICLES.capacity(int(selected_car.get_meta("car_index",0)),selected_car.get_meta("modules",{})) if vehicle else storage_capacity(str(pieces[selected_chest].kind))
	var pack: Dictionary=survival.world.rules.living("local")
	CARRY.sync(pack)
	var occupied: int=pack.carry_slots.size()-pack.carry_slots.count("")
	var stored: int=total(stock)
	summary.text="Guardado: %d / %d unidades   |   Mãos/mochila: %d / %d espaços" % [stored,capacity,occupied,pack.carry_slots.size()]
	capacity_bar.max_value=maxi(1,capacity)
	capacity_bar.value=mini(stored,capacity)
	if vehicle:
		var fuel: float=float(selected_car.get_meta("fuel",0.0))
		summary.text+="   |   Tanque: %d%%" % ceili(fuel)
		if not cabin_storage:
			var hp: int=selected_car.get_meta("integrity",100)
			var burned: bool=selected_car.get_meta("burned",false)
			body_repair.visible=not burned
			body_repair.text="Carroceria %d%%  •  Reparar +25%%  (%s)" % [hp,"livre" if survival.world.creative_mode else "2 ferro"]
			body_repair.disabled=hp>=100 or (not survival.world.creative_mode and pack.get("iron",0)<2)
			refuel_button.disabled=hp==0 or int(pack.get("fuel",0))<=0 or fuel>VEHICLES.TANK-VEHICLES.CAN_VALUE
			if is_instance_valid(component_status):
				component_status.text="Estado mecânico: "+VEHICLES.component_summary(selected_car.get_meta("components",{}))
			update_repair_controls(pack)
			update_module_controls(pack)
	var left: Array[Dictionary]=player_cards(pack)
	var all_cards: Array[Dictionary]=stock_cards(stock)
	var right: Array[Dictionary]=visible_stock(all_cards)
	storage_count.text="%d de %d pilhas/equipamentos exibidos" % [right.size(),all_cards.size()]
	var resource_total: int=0
	for key in KEYS: resource_total+=maxi(0,int(pack.get(key,0)))
	deposit_resources_button.disabled=resource_total==0 or stored>=capacity
	withdraw_resources_button.disabled=STORAGE_VIEW.resource_keys(right).is_empty()
	var signature: String=str(left)+str(all_cards)+str([storage_filter.selected,storage_search.text,storage_sort.selected])
	if signature==storage_signature: return
	storage_signature=signature
	fill_storage_grid(player_grid,left,true)
	fill_storage_grid(storage_grid,right,false)

func visible_stock(cards: Array[Dictionary]) -> Array[Dictionary]:
	return STORAGE_VIEW.filter_cards(cards,LABELS,storage_filter.selected,storage_search.text,storage_sort.selected)

func clear_storage_feedback() -> void:
	if is_instance_valid(storage_fx):
		storage_fx.clear()
		storage_fx.hide()
		storage_fx.queue_free()
	storage_fx=null

func show_storage_transfer(deposit: bool,moved: int,card: Dictionary={},kinds: int=0) -> void:
	if moved<=0: return
	var origin_name: String="Mochila" if deposit else storage_target_name
	var destination_name: String=storage_target_name if deposit else "Mochila"
	var direction: String=origin_name+" → "+destination_name
	var description: String=""
	var icon_key: String="chest"
	if card.is_empty():
		description="%d unidade(s) · %d tipo(s)" % [moved,kinds]
	else:
		icon_key=card_icon(card)
		description="%s ×%d" % [STORAGE_VIEW.title(card,LABELS),moved]
	storage_notice.text=direction+"  |  "+description
	if not is_instance_valid(storage_fx): return
	var source: GridContainer=player_grid if deposit else storage_grid
	var destination: GridContainer=storage_grid if deposit else player_grid
	var from: Vector2=storage_fx.point_for(source,card,deposit)
	var to: Vector2=storage_fx.point_for(destination,{},not deposit)
	storage_fx.show_transfer(deposit,moved,icon_key,from,to,description)

func move_resources(deposit: bool) -> void:
	if not storage_access(): return
	var vehicle: bool=survival.active_shop=="vehicle_storage"
	var pack: Dictionary=survival.world.rules.living("local")
	var stock: Dictionary=selected_car.get_meta("cargo") if vehicle else pieces[selected_chest].stock
	var capacity: int=VEHICLES.capacity(int(selected_car.get_meta("car_index",0)),selected_car.get_meta("modules",{})) if vehicle else storage_capacity(str(pieces[selected_chest].kind))
	var keys: Array[String]=[]
	if deposit:
		for key in KEYS: keys.append(key)
	else: keys=STORAGE_VIEW.resource_keys(visible_stock(stock_cards(stock)))
	var result: Dictionary=transfer_resources(pack,stock,keys,deposit,capacity)
	if int(result.moved)>0:
		show_storage_transfer(deposit,int(result.moved),{},int(result.kinds))
		storage_notice.text+="  |  %d restantes na origem" % int(result.remaining)
		if is_instance_valid(survival.world.inventory): survival.world.inventory.apply_selected()
	else:
		storage_notice.text="Nenhum recurso transferido. %d restantes na origem." % int(result.remaining)
	update_ui()
	survival.world.refresh()

# Drag payloads are scoped to this storage session and its displayed contents.
# Dropping onto a pane transfers to that inventory, not to a specific slot.
static func drag_matches(data: Variant, target_deposit: bool, owner: int, session: int, signature: String) -> bool:
	if not data is Dictionary: return false
	if data.get("storage_owner",-1)!=owner or data.get("session",-1)!=session: return false
	if data.get("signature",null)!=signature: return false
	if not data.get("deposit") is bool or data.deposit==target_deposit: return false
	var card: Variant=data.get("card")
	return card is Dictionary and card.get("kind","") in ["resource","equipment","reserve"]

func make_storage_drag(card: Dictionary, deposit: bool) -> Dictionary:
	if not storage_access() or card.get("kind","") not in ["resource","equipment","reserve"]: return {}
	return {"storage_owner":get_instance_id(),"session":storage_session,"signature":storage_signature,"card":card.duplicate(true),"deposit":deposit}

func storage_access() -> bool:
	if not is_instance_valid(survival) or not survival.market_open: return false
	if survival.active_shop=="vehicle_storage": return vehicle_access()
	return survival.active_shop=="storage" and chest_access()

func can_storage_drop(data: Variant, target_deposit: bool) -> bool:
	return storage_access() and drag_matches(data,target_deposit,get_instance_id(),storage_session,storage_signature)

func drop_storage_drag(data: Variant, target_deposit: bool) -> void:
	if not can_storage_drop(data,target_deposit): return
	# Refresh before transfer to reject stale source identities or quantities.
	update_ui()
	if not can_storage_drop(data,target_deposit): return
	move_card(data.card,data.deposit)

func move_card(card: Dictionary, deposit: bool) -> void:
	if not survival.market_open: return
	var vehicle: bool=survival.active_shop=="vehicle_storage"
	if vehicle and not vehicle_access(): return
	if not vehicle and (survival.active_shop!="storage" or not chest_access()): return
	var pack: Dictionary=survival.world.rules.living("local")
	var stock: Dictionary=selected_car.get_meta("cargo") if vehicle else pieces[selected_chest].stock
	var capacity: int=VEHICLES.capacity(int(selected_car.get_meta("car_index",0)),selected_car.get_meta("modules",{})) if vehicle else storage_capacity(str(pieces[selected_chest].kind))
	CARRY.sync(pack)
	var current: Array[Dictionary]=player_cards(pack) if deposit else visible_stock(stock_cards(stock))
	if card not in current or card.kind=="empty":
		storage_notice.text="Os itens mudaram. Selecione novamente."
		update_ui()
		return
	var moved: int=0
	if card.kind=="equipment":
		var ok: bool=store_equipment(pack,stock,int(card.index),capacity) if deposit else take_equipment(pack,stock,int(card.index))
		moved=1 if ok else 0
	else:
		var amount: int=card_amount(int(card.count),transfer_amount.selected,int(exact_amount.value))
		if deposit and card.kind=="resource": moved=deposit_slot(pack,stock,int(card.index),amount,capacity)
		else: moved=transfer(pack,stock,str(card.key),amount,deposit,capacity)
	if moved>0:
		show_storage_transfer(deposit,moved,card)
		if is_instance_valid(survival.world.inventory): survival.world.inventory.apply_selected()
	else:
		storage_notice.text="Sem espaço ou item indisponível."
	update_ui()
	survival.world.refresh()

func clear_module_controls() -> void:
	module_slot_choice=null
	module_item_choice=null
	module_install_button=null
	module_remove_button=null
	module_rest_button=null
	module_status=null

func module_selection() -> Dictionary:
	if not is_instance_valid(module_slot_choice) or not is_instance_valid(module_item_choice): return {}
	var slot_index: int=module_slot_choice.selected
	var module_index: int=module_item_choice.selected
	if slot_index<0 or slot_index>=VEHICLES.MODULE_SLOTS.size() or module_index<0 or module_index>=VEHICLES.MODULE_KINDS.size(): return {}
	return {"slot":VEHICLES.MODULE_SLOTS[slot_index],"module":VEHICLES.MODULE_KINDS[module_index]}

func update_module_controls(pack: Dictionary) -> void:
	if not is_instance_valid(module_status): return
	var selection: Dictionary=module_selection()
	if selection.is_empty(): return
	var kind: int=int(selected_car.get_meta("car_index",0))
	var modules: Dictionary=selected_car.get_meta("modules",{})
	var slot: String=selection.slot
	var module: String=selection.module
	var installed: String=str(modules.get(slot,""))
	var front: String=str(VEHICLES.MODULE_LABELS.get(modules.get("front",""),"Livre"))
	var rear: String="Ocupado pela cama" if modules.get("front","")=="bed" else str(VEHICLES.MODULE_LABELS.get(modules.get("rear",""),"Livre"))
	module_status.text="Caçamba: %s / %s" % [front,rear]
	module_install_button.disabled=selected_car.get_meta("burned",false) or not VEHICLES.can_mount(kind,modules,slot,module) or int(pack.get("furniture_"+module,0))<1
	module_install_button.tooltip_text="Usa 1 móvel fabricado. Cama ocupa os dois encaixes; baú acrescenta %d unidades." % VEHICLES.MODULE_CHEST_CAPACITY
	module_remove_button.disabled=installed.is_empty() or not VEHICLES.can_unmount(kind,modules,slot,total(selected_car.get_meta("cargo",{}))) or CARRY.space_for(pack,"furniture_"+installed)<1
	module_remove_button.tooltip_text="Devolve o móvel à mochila; baús só saem se a carga couber na capacidade restante."
	if is_instance_valid(module_rest_button):
		var bed: Node3D=survival.world.vehicle_rest_bed(selected_car)
		module_rest_button.disabled=not is_instance_valid(bed)
		module_rest_button.tooltip_text="Descanse na cama instalada com o veículo estacionado. Recupera vida usando alimento e água." if not module_rest_button.disabled else "Instale uma cama primeiro."

func rest_in_vehicle() -> void:
	if not service_access(): return
	var car: Node3D=selected_car
	if not is_instance_valid(survival.world.vehicle_rest_bed(car)): return
	# Rest is a live world interaction, not healing while the inventory is open.
	survival.close_market()
	survival.begin_vehicle_rest(car)

func install_vehicle_module() -> void:
	if not service_access() or selected_car.get_meta("burned",false): return
	var selection: Dictionary=module_selection()
	if selection.is_empty(): return
	var slot: String=selection.slot
	var module: String=selection.module
	var kind: int=int(selected_car.get_meta("car_index",0))
	var modules: Dictionary=selected_car.get_meta("modules",{}).duplicate(true)
	if not VEHICLES.can_mount(kind,modules,slot,module): return
	var pack: Dictionary=survival.world.rules.living("local")
	var payment: Dictionary={}
	payment["furniture_"+module]=-1
	if not CARRY.try_change(pack,payment): return
	modules[slot]=module
	selected_car.set_meta("modules",modules)
	survival.world.refresh_vehicle_modules(selected_car)
	storage_notice.text=str(VEHICLES.MODULE_LABELS[module])+" instalado na caçamba."
	update_ui()
	survival.world.refresh()

func remove_vehicle_module() -> void:
	if not service_access(): return
	var selection: Dictionary=module_selection()
	if selection.is_empty(): return
	var slot: String=selection.slot
	var kind: int=int(selected_car.get_meta("car_index",0))
	var modules: Dictionary=selected_car.get_meta("modules",{}).duplicate(true)
	if not VEHICLES.can_unmount(kind,modules,slot,total(selected_car.get_meta("cargo",{}))): return
	var module: String=modules[slot]
	var pack: Dictionary=survival.world.rules.living("local")
	var refund: Dictionary={}
	refund["furniture_"+module]=1
	if not CARRY.try_change(pack,refund): return
	modules.erase(slot)
	selected_car.set_meta("modules",modules)
	survival.world.refresh_vehicle_modules(selected_car)
	storage_notice.text=str(VEHICLES.MODULE_LABELS[module])+" retirado para a mochila."
	update_ui()
	survival.world.refresh()

func selected_component_key() -> String:
	if not is_instance_valid(repair_component_choice): return ""
	var index: int=repair_component_choice.selected
	return VEHICLES.COMPONENT_KEYS[index] if index>=0 and index<VEHICLES.COMPONENT_KEYS.size() else ""

func update_repair_controls(pack: Dictionary) -> void:
	if not is_instance_valid(repair_component_button) or not is_instance_valid(repair_component_detail): return
	if selected_car.get_meta("integrity",100)==0:
		repair_component_detail.text="Carcaça • recupere a carga e os módulos" if selected_car.get_meta("burned",false) else "Repare a carroceria primeiro"
		repair_component_button.disabled=true
		replace_component_button.disabled=true
		return
	var key: String=selected_component_key()
	var condition: Dictionary=selected_car.get_meta("components",{})
	var quote: Dictionary=VEHICLES.repair_quote(condition,key)
	var replacement: Dictionary=VEHICLES.replacement_quote(condition,key)
	repair_component_button.disabled=not VEHICLES.can_repair(pack,quote)
	if is_instance_valid(replace_component_button):
		replace_component_button.disabled=not VEHICLES.can_repair(pack,replacement)
		if replacement.is_empty():
			replace_component_button.tooltip_text="A peça instalada já está em condição igual ou superior à peça recuperada."
		else:
			var spare: String=VEHICLES.SPARE_KEYS[key]
			replace_component_button.tooltip_text="1 %s da mochila: %.1f%% → %.1f%%" % [str(LABELS.get(spare,spare)),float(replacement.before),float(replacement.after)]
	if quote.is_empty():
		repair_component_detail.text="Componente em perfeito estado"
		return
	var parts:=PackedStringArray()
	for resource in quote.cost:
		parts.append("%d %s" % [int(quote.cost[resource]),str(LABELS.get(resource,resource))])
	repair_component_detail.text="%.1f%% → %.1f%%   |   %s" % [float(quote.before),float(quote.after)," + ".join(parts)]
	if repair_component_button.disabled: repair_component_detail.text+="   |   Faltam materiais"

func repair_body() -> void:
	if not service_access() or selected_car.get_meta("burned",false): return
	var hp: int=selected_car.get_meta("integrity",100)
	if hp>=100: return
	var w=survival.world
	if not w.creative_mode and not CARRY.try_change(w.rules.living("local"),{"iron":-2}): return
	selected_car.set_meta("integrity",mini(hp+25,100))
	update_ui()
	w.refresh()

func repair_selected_component() -> void:
	if not is_instance_valid(selected_car) or selected_car.get_meta("integrity",100)==0: return
	# Recheck access and payment on every click, including stale UI callbacks.
	if not service_access(): return
	var key: String=selected_component_key()
	var pack: Dictionary=survival.world.rules.living("local")
	var repaired: Dictionary=VEHICLES.repair_component(pack,selected_car.get_meta("components",{}),key)
	if repaired.is_empty():
		storage_notice.text="Reparo indisponível: confira a condição e os materiais."
		update_ui()
		return
	selected_car.set_meta("components",repaired)
	CARRY.sync(pack)
	var label: String=VEHICLES.COMPONENT_NAMES[VEHICLES.COMPONENT_KEYS.find(key)]
	storage_notice.text="%s reparado: %.1f%%" % [label,float(repaired[key])]
	update_ui()
	survival.world.refresh()

func replace_selected_component() -> void:
	if not is_instance_valid(selected_car) or selected_car.get_meta("integrity",100)==0: return
	if not service_access(): return
	var key: String=selected_component_key()
	var pack: Dictionary=survival.world.rules.living("local")
	var replaced: Dictionary=VEHICLES.replace_component(pack,selected_car.get_meta("components",{}),key)
	if replaced.is_empty():
		storage_notice.text="Substituição indisponível: confira a peça e a condição."
		update_ui()
		return
	selected_car.set_meta("components",replaced)
	CARRY.sync(pack)
	var label: String=VEHICLES.COMPONENT_NAMES[VEHICLES.COMPONENT_KEYS.find(key)]
	storage_notice.text="%s substituído: %.1f%%. Peça danificada descartada." % [label,float(replaced[key])]
	update_ui()
	survival.world.refresh()

func refuel_vehicle() -> void:
	if not is_instance_valid(selected_car) or selected_car.get_meta("integrity",100)==0: return
	if not service_access(): return
	var pack: Dictionary=survival.world.rules.living("local")
	selected_car.set_meta("fuel",VEHICLES.refuel(pack,float(selected_car.get_meta("fuel",0.0))))
	CARRY.sync(pack)
	update_ui()
	survival.world.refresh()

func record() -> Dictionary:
	var saved: Array=[]
	for item in pieces:
		var row: Array=[item.kind,item.at,item.stock.duplicate(true),item.smelt_left,item.smelt_output,item.get("smelt_kind","iron"),item.get("fuel_left",0.0),item.get("enabled",true),int(item.get("turn",0))]
		if item.kind in ["trough_water","rain_collector"]: row.append(float(item.get("rain_fill",0.0)))
		saved.append(row)
	var grid: Array=[]
	for device in pieces:
		if device.get("wired",false) or device.get("tone",0)!=0:
			grid.append([device.at,device.get("wire_source"),bool(device.get("wire_paid",false)),int(device.get("tone",0)),bool(device.get("wired",false))])
	var result: Dictionary={"pieces":saved,"bed":active_bed}
	if not grid.is_empty(): result.grid=grid
	if not legacy_plumbing:
		var links: Array=[]
		for item in pieces:
			if item.has("pipe_source"):
				links.append([item.pipe_source,item.at,bool(item.get("pipe_open",true)),bool(item.get("pipe_paid",false))])
		result.water_links=links
	return result

func restore(data: Dictionary) -> void:
	pipe_origin=null
	legacy_plumbing=not data.has("water_links")
	for item in data.get("pieces",[]):
		if item.size()>=3 and (item[0] in ["chest","bed","bench","furnace","generator","lamp","sprinkler","trough_feed","trough_water","rain_collector","water_station","water_tank","torch","recycler"] or DECOR_COSTS.has(item[0]) or UTILITY_COSTS.has(item[0])) and pieces.size()<LIMIT:
			add_piece(item[0],item[1],item[2],posmod(int(item[8]),4) if item.size()>8 else 0)
			if item[0] in ["trough_water","rain_collector"] and item.size()>9: pieces.back().rain_fill=clampf(float(item[9]),0.0,0.999999)
			if item[0]=="sprinkler" and item.size()>=5: pieces.back().smelt_left=clampf(float(item[3]),0.0,WATER_NETWORK.WATER_SECONDS)
			if item[0]=="water_station" and item.size()>=5:
				pieces.back().smelt_left=clampf(float(item[3]),0.0,WATER_STATION.DURATION)
				pieces.back().smelt_output=int(item[4])
				update_water_station(pieces.back())
			if item[0]=="furnace" and item.size()>=5:
				pieces.back().smelt_left=clampf(float(item[3]),0.0,18.0)
				pieces.back().smelt_output=clampi(int(item[4]),0,RECYCLING.BATCH_LIMIT)
				pieces.back().smelt_kind=str(item[5]) if item.size()>=6 and item[5] in ["iron","steel","copper","liquid_iron","liquid_steel","liquid_copper"] else "iron"
				update_furnace(pieces.back())
			if item.size()>=8:
				pieces.back().fuel_left=clampf(float(item[6]),0.0,TORCH.MAX_FUEL if item[0]=="torch" else POWER.MAX_FUEL)
				pieces.back().enabled=bool(item[7]) and (item[0]!="torch" or float(pieces.back().fuel_left)>0.0)
	for link in data.get("water_links",[]):
		var target: Dictionary=water_piece_at(link[1])
		if not target.is_empty() and not water_piece_at(link[0]).is_empty():
			target.pipe_source=link[0]
			target.pipe_open=link[2]
			target.pipe_paid=link[3]
	for device in pieces:
		if device.kind in ["lamp","sprinkler"]: device.wired=false
	for row in data.get("grid",[]):
		var receiver:=water_piece_at(row[0])
		if receiver.is_empty(): continue
		receiver.wired=row[4]
		receiver.tone=row[3]
		if row[1]==null: continue
		var source:=water_piece_at(row[1])
		if source.is_empty(): continue
		receiver.wire_source=row[1]
		receiver.wire_paid=row[2]
		UTILITY.cable(receiver,source)
	tick_power(0.0)
	active_bed=int(data.get("bed",-1))
	if active_bed<0 or active_bed>=pieces.size() or pieces[active_bed].kind!="bed": active_bed=-1
	update_beds()

func update_trough(item: Dictionary) -> void:
	var fill: Node3D=item.node.get_node_or_null("TroughFill")
	if is_instance_valid(fill):
		var count: int=total(item.stock)
		fill.visible=count>0
		fill.position.y=0.30+0.25*clampf(float(count)/NEEDS.CAPACITY,0.0,1.0)

func use_trough(item: Dictionary,alternate: bool=false) -> void:
	var w=survival.world
	var pack: Dictionary=w.rules.living("local")
	var key: String=NEEDS.supply_key(item.kind,item.stock) if alternate else CARRY.selected_stack_kind(pack)
	if not NEEDS.accepts(item.kind,key):
		w.message("Cocho vazio ou equipe vegetais" if item.kind=="trough_feed" else "Bebedouro vazio ou equipe água")
		return
	var count: int=transfer(pack,item.stock,key,1,not alternate,NEEDS.CAPACITY)
	if count<=0:
		w.message("Sem espaço ou recurso disponível")
		return
	update_trough(item)
	if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.message("Porção retirada" if alternate else "Porção depositada")
	w.refresh()

func update_water_station(item: Dictionary) -> void:
	if not is_instance_valid(item.node): return
	var glow: Node3D=item.node.get_node_or_null("TreatmentGlow")
	if is_instance_valid(glow): glow.visible=int(item.smelt_output)>0

func use_water_station(item: Dictionary,withdraw: bool=false) -> void:
	var w=survival.world
	var pack: Dictionary=w.rules.living("local")
	if withdraw:
		var key: String="clean_water" if int(item.stock.get("clean_water",0))>0 else "water"
		var amount: int=transfer(pack,item.stock,key,WATER_STATION.BATCH,false,WATER_STATION.CAPACITY)
		w.message("+%d %s" % [amount,LABELS[key]] if amount>0 else "Sem água ou espaço")
	else:
		w.message(WATER_STATION.start(pack,item))
	update_water_station(item)
	if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.refresh()

func update_rain_collector(item: Dictionary) -> void:
	var level: Node3D=item.node.get_node_or_null("RainLevel")
	if is_instance_valid(level):
		var fraction: float=clampf(float(item.stock.get("water",0))/(WATER_NETWORK.TANK_CAPACITY if item.kind=="water_tank" else RAIN_COLLECTOR_CAPACITY),0.0,1.0)
		level.visible=fraction>0.0
		level.scale.y=maxf(0.001,fraction)
		level.position.y=0.37+0.26*fraction

func use_rain_collector(item: Dictionary,deposit: bool=false) -> void:
	var w=survival.world
	var pack: Dictionary=w.rules.living("local")
	var moved: int=transfer(pack,item.stock,"water",1,deposit,WATER_NETWORK.TANK_CAPACITY if item.kind=="water_tank" else RAIN_COLLECTOR_CAPACITY)
	if moved<=0:
		w.message("Sem espaço ou água não tratada disponível")
		return
	update_rain_collector(item)
	if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.message("Água depositada" if deposit else "Água não tratada retirada")
	w.refresh()

func pipe_hint(item: Dictionary) -> String:
	if WATER_NETWORK.capacity(str(item.kind))<=0: return ""
	if not item.has("pipe_source"): return "\nSem tubulação | equipe um kit para conectar"
	return "\nVálvula "+("aberta" if item.get("pipe_open",true) else "fechada")+" | Ctrl + botão direito: alternar • Ctrl + Shift + botão direito: remover"

func water_piece_at(at: Vector3) -> Dictionary:
	for item in pieces:
		if item.at==at and is_instance_valid(item.get("node")) and not item.node.is_queued_for_deletion(): return item
	return {}

func interact_pipe_kit(item: Dictionary,cancel: bool=false) -> void:
	var w=survival.world
	if cancel:
		pipe_origin=null
		w.message("Conexão cancelada")
		return
	if not is_instance_valid(pipe_origin) or pipe_origin.is_queued_for_deletion():
		if not WATER_NETWORK.source_kind(str(item.kind)):
			w.message("Selecione uma bomba, coletor ou reservatório")
			return
		pipe_origin=item.node
		w.message("Origem selecionada. Mire no destino a até 6 m.")
		return
	var source: Dictionary=water_piece_at(pipe_origin.position)
	var result: String=WATER_NETWORK.connect_pipe(w.rules.living("local"),source,item,Callable(self,"water_pipe_clear"),w.creative_mode)
	w.message(result)
	if result.begins_with("Tubulação instalada"):
		pipe_origin=null
		update_water_pipe(item,source)
		if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.refresh()

# Pipes follow explicit, persisted endpoint connections.
func water_pipe_clear(source: Dictionary,target: Dictionary) -> bool:
	var w=survival.world
	if not is_instance_valid(source.get("body")) or not is_instance_valid(target.get("body")): return false
	var a: Vector3=source.at+Vector3.UP*0.38
	var z: Vector3=target.at+Vector3.UP*0.38
	var ray:=PhysicsRayQueryParameters3D.create(a,z,1,[source.body.get_rid(),target.body.get_rid()])
	return w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func update_water_pipe(target: Dictionary,source: Dictionary) -> void:
	var existing: Node3D=target.node.get_node_or_null("WaterPipe")
	if source.is_empty():
		if is_instance_valid(existing):
			target.node.remove_child(existing)
			existing.queue_free()
		return
	var from: Vector3=source.at+Vector3.UP*0.38
	var to: Vector3=target.at+Vector3.UP*0.38
	var valve_open: bool=bool(target.get("pipe_open",true))
	if is_instance_valid(existing) and existing.get_meta("source_at",Vector3.INF)==from and existing.get_meta("valve_open",true)==valve_open: return
	if is_instance_valid(existing):
		target.node.remove_child(existing)
		existing.queue_free()
	var pipe:=MeshInstance3D.new()
	pipe.name="WaterPipe"
	var mesh:=CylinderMesh.new()
	mesh.top_radius=0.035
	mesh.bottom_radius=0.035
	mesh.height=from.distance_to(to)
	pipe.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("64858e") if valve_open else Color("596166")
	pipe.material_override=material
	target.node.add_child(pipe)
	pipe.global_position=(from+to)*0.5
	pipe.global_basis=Basis(Quaternion(Vector3.UP,(to-from).normalized()))
	pipe.set_meta("source_at",from)
	pipe.set_meta("valve_open",valve_open)
	var handle:=MeshInstance3D.new()
	var handle_mesh:=BoxMesh.new()
	handle_mesh.size=Vector3(0.23,0.04,0.08)
	handle.mesh=handle_mesh
	var handle_material:=StandardMaterial3D.new()
	handle_material.albedo_color=Color("72ad72") if valve_open else Color("bd5547")
	handle.material_override=handle_material
	pipe.add_child(handle)
	handle.position=Vector3(0.0,mesh.height*0.22,0.075)
	handle.rotation.z=0.0 if valve_open else PI/2.0

func tick_water_network() -> void:
	var live: Array=[]
	for item in pieces:
		if is_instance_valid(item.get("node")) and not item.node.is_queued_for_deletion(): live.append(item)
	for pump in live:
		if pump.kind=="pump" and POWER.is_powered(pump,live) and near_water(pump.at):
			pump.stock.water=mini(12,int(pump.stock.get("water",0))+1)
	for target in live:
		if WATER_NETWORK.capacity(str(target.kind))<=0: continue
		if legacy_plumbing and not target.has("pipe_source"):
			var old_source: Dictionary=WATER_NETWORK.nearest_source(target,live,Callable(self,"water_pipe_clear"))
			if not old_source.is_empty():
				target.pipe_source=old_source.at
				target.pipe_open=true
				target.pipe_paid=false
		var source: Dictionary=water_piece_at(target.get("pipe_source",Vector3.INF))
		if not WATER_NETWORK.can_connect(source,target) or not water_pipe_clear(source,target):
			update_water_pipe(target,{})
			continue
		update_water_pipe(target,source)
		if target.kind=="sprinkler" and not target.enabled: continue
		if WATER_NETWORK.transfer_one(source,target):
			update_rain_collector(source)
			if target.kind=="trough_water": update_trough(target)
			if target.kind=="water_tank": update_rain_collector(target)
	legacy_plumbing=false

func tick_troughs(dt: float) -> void:
	trough_clock+=dt
	if trough_clock<1.0: return
	var elapsed: float=trough_clock
	trough_clock=0.0
	var w=survival.world
	var rain: float=float(w.weather_state.get("rain",0.0))
	tick_water_network()
	if rain<=0.0: return
	for item in pieces:
		if item.kind not in ["trough_water","rain_collector"] or not is_instance_valid(item.node) or item.node.is_queued_for_deletion(): continue
		var collector: bool=item.kind=="rain_collector"
		var origin: Vector3=item.at+Vector3.UP*(1.50 if collector else 0.75)
		var ray:=PhysicsRayQueryParameters3D.create(origin,origin+Vector3.UP*30.0,1|4|8,[item.body.get_rid()])
		var exposed: bool=w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		if collector:
			item.rain_fill=NEEDS.rain_fill(item.stock,float(item.get("rain_fill",0.0)),rain,elapsed,exposed,RAIN_COLLECTOR_CAPACITY,RAIN_COLLECTOR_RATE)
			update_rain_collector(item)
		else:
			item.rain_fill=NEEDS.rain_fill(item.stock,float(item.get("rain_fill",0.0)),rain,elapsed,exposed)
			update_trough(item)

func placement_error(kind: String,precrafted: bool) -> String:
	if not precrafted: return recipe_error(kind)
	if pieces.size()>=LIMIT: return "Limite de móveis instalados"
	var pack: Dictionary=survival.world.rules.living("local")
	return "" if not recipe_cost(kind).is_empty() and int(pack.get("furniture_"+kind,0))>0 else "Móvel indisponível"

static func craft_item(pack: Dictionary,kind: String,drop: Callable=Callable(),assembly: bool=false) -> String:
	if assembly and not TOOL_PARTS.FURNITURE_ASSEMBLY.has(kind): return "Montagem indisponível"
	var cost: Dictionary=TOOL_PARTS.FURNITURE_ASSEMBLY[kind] if assembly else recipe_cost(kind)
	if pack.is_empty() or cost.is_empty(): return "Receita indisponível"
	var changes: Dictionary={}
	for key in cost: changes[key]=-int(cost[key])
	var trial: Dictionary=pack.duplicate(true)
	if not CARRY.try_change(trial,changes): return "Materiais insuficientes"
	var output: String="furniture_"+kind
	if CARRY.space_for(trial,output)>0:
		changes[output]=1
		if not CARRY.try_change(pack,changes): return "Fabricação indisponível"
		return "Fabricado: "+str(LABELS[output])+" | inventário"
	if not drop.is_valid() or not bool(drop.call({output:1})): return "Sem espaço no inventário ou no chão"
	CARRY.try_change(pack,changes)
	return "Fabricado: "+str(LABELS[output])+" | no chão"

static func is_storage_kind(kind: String) -> bool:
	return kind in ["chest","shelf","table"]

static func storage_capacity(kind: String) -> int:
	if kind=="table": return TABLE_CAPACITY
	return SHELF_CAPACITY if kind=="shelf" else (CAPACITY if kind=="chest" else 0)

func power_status(item: Dictionary) -> String:
	if not item.enabled: return "Desligado"
	if item.get("wired",false) and not item.has("wire_source"): return "Sem fio • B → Fios"
	if not POWER.is_powered(item,pieces): return "Sem energia • Confira o gerador e o interruptor"
	if item.kind=="pump" and not near_water(item.at): return "Fora da margem"
	if item.kind in ["lamp","floodlight"]: return UTILITY.MODES[int(item.get("tone",0))]
	return "Ligado"

func near_water(at: Vector3) -> bool:
	var terrain=survival.world.terrain
	if at.y>terrain.WATER_Y+2.5: return false
	for radius in [6.0,3.0]:
		for i in 16:
			var point: Vector2=Vector2(at.x,at.z)+Vector2.from_angle(i*TAU/16.0)*radius
			if terrain.water_depth(point.x,point.y)>0.10: return true
	return false

func draw_water(item: Dictionary) -> void:
	var w=survival.world
	var moved:=transfer(w.rules.living("local"),item.stock,"water",12,false)
	w.message("Retirado • %d água" % moved if moved>0 else "Sem água na reserva ou sem espaço")
	if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.refresh()

func use_shower(item: Dictionary,deposit: bool) -> void:
	var w=survival.world
	var pack: Dictionary=w.rules.living("local")
	if deposit:
		if int(pack.get("water",0))==0 or int(item.stock.get("water",0))>=12:
			draw_water(item)
			return
		var moved:=transfer(pack,item.stock,"water",3,true,12)
		w.message("Abastecido • %d água" % moved if moved>0 else "Sem água bruta ou chuveiro cheio")
		if is_instance_valid(w.inventory): w.inventory.apply_selected()
	elif int(item.stock.get("water",0))<3:
		w.message("Precisa de 3 águas • B → Canos ou Shift + botão direito para abastecer")
	else:
		item.stock.water-=3
		HYGIENE.wash(pack)
		UTILITY.spray(item.node)
		w.message("Higiene 100% • O banho previne novas contaminações")
	w.refresh()

func utility_link(source: Dictionary,target: Dictionary,electric: bool,remove: bool) -> String:
	var w=survival.world
	var pack: Dictionary=w.rules.living("local")
	if pack.is_empty() or target.is_empty() or use_distance(target)>5.0: return "Aproxime-se do equipamento"
	if not remove and (source.is_empty() or not is_instance_valid(source.node) or source.node.is_queued_for_deletion()): return "Escolha a origem"
	var result: String
	if electric:
		if remove:
			result=POWER.disconnect_wire(pack,target,Callable(w,"drop_crafted_output"))
			if not target.has("wire_source"): UTILITY.cable(target,{})
		else:
			result=POWER.connect_wire(pack,source,target,w.creative_mode)
			if target.get("wire_source",Vector3.INF)==source.at: UTILITY.cable(target,source)
		tick_power(0.0)
	elif remove:
		if not WATER_NETWORK.disconnect_pipe(pack,target,Callable(w,"drop_crafted_output")): return "Sem cano de entrada ou sem espaço"
		update_water_pipe(target,{})
		result="Cano removido"
	else:
		result=WATER_NETWORK.connect_pipe(pack,source,target,Callable(self,"water_pipe_clear"),w.creative_mode)
		if target.get("pipe_source",Vector3.INF)==source.at: update_water_pipe(target,source)
	if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.refresh()
	return result
