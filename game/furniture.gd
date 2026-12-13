extends RefCounted
## Local furniture and durable storage. No world simulation while offline.
const CAPACITY := 240
const LIMIT := 24
const POWER = preload("res://game/power.gd")
const VEHICLES = preload("res://game/vehicle_survival.gd")
const CARRY = preload("res://game/carry_slots.gd")
const LOOT = preload("res://game/loot.gd")
const KEYS := ["wood","stone","iron","food","ammo","raw_iron","coal","steel","raw_copper","copper","fuel","seed_greens","seed_carrot","seed_tomato","greens","carrot","tomato","fish","eggs","saplings"]
const LABELS := {"wood":"Madeira","stone":"Pedra","iron":"Ferro","food":"Comida","ammo":"Municao","raw_iron":"Minerio bruto","coal":"Carvao","steel":"Aco","raw_copper":"Cobre bruto","copper":"Cobre","fuel":"Combustivel","seed_greens":"Sementes de hortalicas","seed_carrot":"Sementes de cenoura","seed_tomato":"Sementes de tomate","greens":"Hortalicas","carrot":"Cenouras","tomato":"Tomates","fish":"Peixes","eggs":"Ovos","saplings":"Mudas"}
var survival
var pieces: Array[Dictionary]=[]
var active_bed := -1
var selected_chest := -1
var selected_chest_node: Node3D
var deposit_picker: OptionButton
var withdraw_picker: OptionButton
var deposit_equipment_button: Button
var withdraw_equipment_button: Button
var storage_notice: Label
var storage_signature := ""
var selected_car: Node3D
var refuel_button: Button
var rows: Dictionary={}
var summary: Label
var furnace_panel_status: Label
var furnace_selected: int=-1
var furnace_buttons: Array[Button]=[]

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

func at_aim() -> Dictionary:
	var w=survival.world
	var origin: Vector3=w.player.camera.global_position
	var direction: Vector3=-w.player.camera.global_transform.basis.z
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+direction*5.0,1,[w.player.get_rid()])
	return w.get_world_3d().direct_space_state.intersect_ray(ray)

func aimed_index(hit: Dictionary) -> int:
	if hit.is_empty(): return -1
	return int(hit.collider.get_meta("furniture_index",-1))

func placement(hit: Dictionary, kind: String) -> Vector3:
	if hit.is_empty() or hit.normal.y<0.9: return Vector3.INF
	var w=survival.world
	var body: Node3D=hit.collider
	var floor: bool=body in w.build_pieces and body.get("kind")==2 and body.get("level")==0
	if not floor and body.name!="NaturalTerrain": return Vector3.INF
	var at: Vector3=hit.position
	at.x=snappedf(at.x,0.5)
	at.z=snappedf(at.z,0.5)
	var ground: Vector3=w.terrain.grounded(at)
	if not survival.free_spot(ground) or not w.spawn_is_clear(ground,0.3): return Vector3.INF
	if Vector2(at.x,at.z).distance_to(Vector2(w.spawn.x,w.spawn.z))<2.0: return Vector3.INF
	if floor:
		# Stay entirely on the foundation. Furniture is supported by ground if it is destroyed.
		if absf(at.x-body.position.x)>0.9 or absf(at.z-body.position.z)>0.9: return Vector3.INF
		at.y=body.position.y+0.18
	else: at.y=ground.y
	var size: Vector3=piece_size(kind)+Vector3(0.05,0.05,0.05) if kind!="bench" else piece_size(kind)
	if not w.terrain.flat_area(Rect2(Vector2(at.x-size.x/2,at.z-size.z/2),Vector2(size.x,size.z))): return Vector3.INF
	var shape := BoxShape3D.new()
	shape.size=size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(Basis.IDENTITY,at+Vector3(0,size.y/2+0.04,0))
	query.collision_mask=1|2|4|8
	if not w.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return Vector3.INF
	return at

func piece_size(kind: String) -> Vector3:
	match kind:
		"chest": return Vector3(1.1,0.65,0.8)
		"bench": return Vector3(1.4,1.0,0.8)
		"furnace": return Vector3(1.1,1.2,1.1)
		"generator": return Vector3(1.2,0.9,0.85)
		"lamp": return Vector3(0.38,2.2,0.38)
		"sprinkler": return Vector3(0.48,0.85,0.48)
	return Vector3(0.95,0.48,1.8)

func add_piece(kind: String, at: Vector3, stock: Dictionary={}) -> void:
	var w=survival.world
	var node := Node3D.new()
	w.add_child(node)
	node.position=at
	var size: Vector3=piece_size(kind)
	var body: StaticBody3D=w.collider(node,Vector3(0,size.y/2,0),size)
	body.set_meta("furniture_index",pieces.size())
	if kind=="chest":
		w.box(node,Vector3(0,0.29,0),Vector3(1.1,0.58,0.8),Color("795332"))
		w.box(node,Vector3(0,0.60,0),Vector3(1.15,0.12,0.84),Color("9c7547"))
		for x in [-0.38,0.38]:
			w.box(node,Vector3(x,0.32,0.415),Vector3(0.09,0.6,0.04),Color("505759"))
		w.box(node,Vector3(0,0.46,0.43),Vector3(0.14,0.15,0.07),Color("d0ae62"))
	elif kind=="bench":
		w.model(node,"res://assets/furniture/table.glb",Vector3.ZERO,0.95,1.4)
		w.model(node,"res://assets/survival/Axe.fbx",Vector3(0.3,0.97,0),0.28)
	elif kind=="furnace":
		w.box(node,Vector3(0,0.56,0),Vector3(1.1,1.12,1.1),Color("64605a"))
		w.box(node,Vector3(0,0.38,-0.56),Vector3(0.65,0.55,0.05),Color("22201e"))
		w.box(node,Vector3(0,1.13,0),Vector3(0.74,0.15,0.74),Color("414345"))
		var glow: Node3D=w.box(node,Vector3(0,0.3,-0.59),Vector3(0.42,0.12,0.03),Color("f39b35"))
		glow.name="FurnaceGlow"
		glow.hide()
	elif kind=="generator":
		w.box(node,Vector3(0,0.35,0),Vector3(1.15,0.7,0.8),Color("525b61"))
		w.model(node,"res://assets/survival/Battery_Big.fbx",Vector3(0,0.7,0),0.24,0.55)
	elif kind=="lamp":
		w.box(node,Vector3(0,0.08,0),Vector3(0.38,0.16,0.38),Color("66696c"))
		w.box(node,Vector3(0,1.08,0),Vector3(0.12,2.05,0.12),Color("555f64"))
		w.box(node,Vector3(0,2.05,0),Vector3(0.33,0.24,0.33),Color("e4d8a0"))
		var light := OmniLight3D.new()
		light.name="ElectricLight"
		light.light_color=Color("fff3c9")
		light.light_energy=1.8
		light.omni_range=9.0
		light.shadow_enabled=false
		light.visible=false
		node.add_child(light)
		light.position=Vector3(0,2.08,0)

	elif kind=="sprinkler":
		w.box(node,Vector3(0,0.08,0),Vector3(0.46,0.16,0.46),Color("66696c"))
		w.box(node,Vector3(0,0.40,0),Vector3(0.12,0.65,0.12),Color("637c85"))
		var head := Node3D.new()
		head.name="SprinklerHead"
		node.add_child(head)
		head.position.y=0.76
		w.box(head,Vector3.ZERO,Vector3(0.48,0.12,0.12),Color("4b99a8"))
	else:
		w.box(node,Vector3(0,0.14,0),Vector3(0.95,0.28,1.8),Color("795332"))
		w.box(node,Vector3(0,0.33,0),Vector3(0.91,0.18,1.72),Color("c8bfaa"))
		w.box(node,Vector3(0,0.43,0.25),Vector3(0.91,0.1,1.15),Color("596e6b"))
		w.box(node,Vector3(0,0.46,-0.61),Vector3(0.75,0.15,0.42),Color("e7dfcf"))
	var label := Label3D.new()
	label.position.y=size.y+0.35
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.004
	label.font_size=32
	label.text="BAU | F2" if kind=="chest" else ("BANCADA | F8" if kind=="bench" else ("FORNALHA | F9" if kind=="furnace" else "CAMA | F3"))
	if kind=="generator": label.text="GERADOR | F11"
	if kind=="lamp": label.text="LUMINARIA | F12"
	if kind=="sprinkler": label.text="IRRIGADOR | SHIFT+F12"
	node.add_child(label)
	var clean := clean_stock(stock)
	pieces.append({"kind":kind,"at":at,"node":node,"stock":clean,"smelt_left":0.0,"smelt_output":0,"smelt_kind":"iron","fuel_left":0.0,"enabled":true,"label":label,"body":body,"bounds":Rect2(Vector2(at.x-size.x/2,at.z-size.z/2),Vector2(size.x,size.z))})
	w.navigation_dirty=true

func use(kind: String) -> void:
	var w=survival.world
	if survival.market_open or w.rules.living("local").is_empty(): return
	var hit := at_aim()
	var index := aimed_index(hit)
	if index>=0 and index<pieces.size():
		if pieces[index].kind!=kind:
			w.message("F2 bau | F3 cama | F8 bancada | F9 fornalha | F11 gerador | F12 luz | Shift+F12 irrigador")
			return
		if kind=="chest": open(index)
		elif kind in ["generator","lamp","sprinkler"]:
			use_power(index)
		elif kind=="bench":
			if w.player.global_position.distance_to(pieces[index].at)>=3.5 or not survival.near_bench():
				w.message("Aproxime-se da bancada para usar F8.")
				return
			survival.open_market(true,true)
		elif kind=="furnace":
			open_furnace(index)
		else:
			active_bed=index
			update_beds()
			w.message("Ponto de renascimento definido. F5 salva o mundo.")
		return
	if pieces.size()>=LIMIT:
		w.message("Limite de %d moveis" % LIMIT)
		return
	var at := placement(hit,kind)
	if at==Vector3.INF:
		w.message("Mire em solo plano ou centro de piso livre, a distancia")
		return
	if kind in ["generator","lamp","sprinkler"]:
		var pack: Dictionary=w.rules.living("local")
		if not POWER.pay_device(pack,kind):
			w.message(POWER.cost_text(kind))
			return
		add_piece(kind,at)
		w.rules.gain(pack,8,0)
		match kind:
			"generator": w.message("Gerador: F11 para abastecer com carvao")
			"lamp": w.message("Luminaria: F12 liga/desliga | alcance 15 m")
			"sprinkler": w.message("Irrigador: Shift+F12 liga/desliga | plantacoes ate 5 m")
		return
	if kind=="furnace":
		var pack: Dictionary=w.rules.living("local")
		if int(pack.get("stone",0))<20:
			w.message("Fornalha: 20 pedra")
			return
		pack.stone-=20
		add_piece(kind,at)
		w.message("Fornalha construida. Mire e use F9 para abrir.")
		return
	var cost := 12 if kind=="chest" else (12 if kind=="bench" else 16)
	if not w.rules.pay_wood("local",cost):
		w.message("Precisa de %d madeira" % cost)
		return
	add_piece(kind,at)
	if kind=="bed":
		active_bed=pieces.size()-1
		update_beds()
	w.message("Bau construido. Mire e use F2." if kind=="chest" else ("Bancada construida. Aproxime-se, mire nela e use F8." if kind=="bench" else "Cama instalada. Renascimento definido."))

func use_power(index: int) -> void:
	var w=survival.world
	var item: Dictionary=pieces[index]
	if w.player.global_position.distance_to(item.at)>=3.5:
		w.message("Aproxime-se do equipamento")
		return
	if item.kind=="generator":
		if POWER.refuel(w.rules.living("local"),item): w.message("+120 s de energia")
		else: w.message("Precisa de 1 carvao ou tanque ja cheio")
	else:
		item.enabled=not bool(item.enabled)
		w.message(("Irrigador" if item.kind=="sprinkler" else "Luminaria")+(": ligado" if item.enabled else ": desligado"))
	tick_power(0.0)
	w.refresh()

func tick_power(dt: float) -> void:
	POWER.advance(pieces,dt)
	for item in pieces:
		if item.kind=="generator":
			item.label.text="GERADOR | %ds | F11" % ceili(float(item.fuel_left))
		elif item.kind=="lamp":
			var powered: bool=POWER.is_powered(item,pieces)
			var light: OmniLight3D=item.node.get_node_or_null("ElectricLight")
			if is_instance_valid(light): light.visible=powered
			item.label.text="LUZ | F12" if powered else ("SEM ENERGIA | F12" if item.enabled else "DESLIGADA | F12")
		elif item.kind=="sprinkler":
			var powered: bool=POWER.is_powered(item,pieces)
			var head: Node3D=item.node.get_node_or_null("SprinklerHead")
			if powered and is_instance_valid(head): head.rotate_y(dt*3.0)
			item.label.text=("IRRIGANDO" if powered else ("SEM ENERGIA" if item.enabled else "DESLIGADO"))+" | SHIFT+F12"

func open_furnace(index: int) -> void:
	var w=survival.world
	if survival.market_open or w.player.global_position.distance_to(pieces[index].at)>=3.5: return
	furnace_selected=index
	survival.market_open=true
	survival.active_shop="furnace"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer=30
	survival.add_child(layer)
	survival.market_layer=layer
	var bg := ColorRect.new()
	bg.color=Color(0.03,0.06,0.07,0.95)
	layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.custom_minimum_size=Vector2(540,0)
	col.add_theme_constant_override("separation",12)
	center.add_child(col)
	var title := Label.new()
	title.text="FORNALHA"
	title.add_theme_font_size_override("font_size",26)
	col.add_child(title)
	furnace_panel_status=Label.new()
	col.add_child(furnace_panel_status)
	furnace_buttons.clear()
	for row in [["Ferro: 5 minerios + 2 madeira","iron","wood"],["Ferro: 5 minerios + 1 carvao","iron","coal"],["Aco: 5 ferro + 2 carvao (Nv 4, ferramenta de ferro)","steel","coal"],["Cobre: 5 cobre bruto + 1 carvao","copper","coal"],["Recolher produto","collect",""]]:
		var button := Button.new()
		button.text=str(row[0])
		button.pressed.connect(furnace_action.bind(str(row[1]),str(row[2])))
		col.add_child(button)
		furnace_buttons.append(button)
	var close := Button.new()
	close.text="Fechar [Esc]"
	close.pressed.connect(survival.close_market)
	col.add_child(close)
	refresh_furnace_panel()

func furnace_access() -> bool:
	return survival.market_open and survival.active_shop=="furnace" and furnace_selected>=0 and furnace_selected<pieces.size() and pieces[furnace_selected].kind=="furnace" and survival.world.player.global_position.distance_to(pieces[furnace_selected].at)<3.5 and not survival.world.rules.living("local").is_empty() and not is_instance_valid(survival.world.player.car)

func furnace_action(recipe: String, fuel: String) -> void:
	if not furnace_access(): return
	var item: Dictionary=pieces[furnace_selected]
	var w=survival.world
	var ok: bool=false
	if recipe=="collect": ok=w.rules.collect_smelting("local",item)
	else: ok=w.rules.start_smelting("local",item,recipe,fuel)
	if not ok: w.message("Materiais insuficientes, requisito ausente ou fornalha ocupada.")
	update_furnace(item)
	refresh_furnace_panel()
	w.refresh()

func refresh_furnace_panel() -> void:
	if not survival.market_open or survival.active_shop!="furnace": return
	if not furnace_access():
		survival.close_market()
		return
	if not is_instance_valid(furnace_panel_status): return
	var item: Dictionary=pieces[furnace_selected]
	var pack: Dictionary=survival.world.rules.living("local")
	var left: float=float(item.smelt_left)
	var output: int=int(item.smelt_output)
	var product: String={"iron":"ferro","steel":"aco","copper":"cobre"}.get(item.get("smelt_kind","iron"),"ferro")
	var status: String="Disponivel" if output==0 else ("Processando: %ds" % ceili(left) if left>0 else "%d %s pronto(s)" % [output,product])
	furnace_panel_status.text="%s\nMinerio %d | Madeira %d | Carvao %d | Ferro %d | Aco %d" % [status,int(pack.get("raw_iron",0)),int(pack.wood),int(pack.get("coal",0)),int(pack.iron),int(pack.get("steel",0))]
	var busy: bool=left>0 or output>0
	furnace_buttons[0].disabled=busy or int(pack.get("raw_iron",0))<5 or int(pack.wood)<2
	furnace_buttons[1].disabled=busy or int(pack.get("raw_iron",0))<5 or int(pack.get("coal",0))<1
	furnace_buttons[2].disabled=busy or int(pack.iron)<5 or int(pack.get("coal",0))<2 or int(pack.level)<4 or int(pack.get("tool_tier",0))<2
	furnace_panel_status.text+="\nCobre bruto %d | Cobre %d" % [int(pack.get("raw_copper",0)),int(pack.get("copper",0))]
	furnace_buttons[3].disabled=busy or int(pack.get("raw_copper",0))<5 or int(pack.get("coal",0))<1
	furnace_buttons[4].disabled=left>0 or output<=0

func update_furnace(item: Dictionary) -> void:
	var left := float(item.smelt_left)
	var output := int(item.smelt_output)
	item.label.text="FORNALHA | %ds" % ceili(left) if left>0 else (str({"steel":"ACO PRONTO | F9","copper":"COBRE PRONTO | F9","iron":"FERRO PRONTO | F9"}.get(item.get("smelt_kind","iron"),"FERRO PRONTO | F9")) if output>0 else "FORNALHA | F9")
	var glow: Node3D=item.node.get_node_or_null("FurnaceGlow")
	if is_instance_valid(glow): glow.visible=left>0

func tick_furnaces(dt: float) -> void:
	for item in pieces:
		if item.kind!="furnace" or float(item.smelt_left)<=0: continue
		item.smelt_left=maxf(0.0,float(item.smelt_left)-dt)
		update_furnace(item)
	refresh_furnace_panel()

func bounds() -> Array:
	var result: Array=[]
	for item in pieces: result.append(item.bounds)
	return result

func dismantle() -> void:
	var w=survival.world
	var index := aimed_index(at_aim())
	if index<0 or index>=pieces.size():
		w.message("Mire no movel a desmontar")
		return
	var item: Dictionary=pieces[index]
	if total(item.stock)>0 or int(item.get("smelt_output",0))>0 or float(item.get("fuel_left",0.0))>0:
		w.message("Retire os itens, produto ou aguarde o combustivel acabar")
		return
	var pack: Dictionary=w.rules.living("local")
	if pack.is_empty(): return
	if item.kind=="furnace": pack.stone=int(pack.get("stone",0))+10
	elif item.kind in ["generator","lamp","sprinkler"]:
		for key in POWER.COSTS[item.kind]: pack[key]=int(pack.get(key,0))+floori(float(POWER.COSTS[item.kind][key])/2.0)
	else: pack.wood+=6 if item.kind in ["chest","bench"] else 8
	item.body.collision_layer=0
	item.node.queue_free()
	pieces.remove_at(index)
	for i in range(pieces.size()): pieces[i].body.set_meta("furniture_index",i)
	if active_bed==index: active_bed=-1
	elif active_bed>index: active_bed-=1
	update_beds()
	w.navigation_dirty=true
	w.message("Movel desmontado. Parte dos materiais recuperada.")

func update_beds() -> void:
	for i in range(pieces.size()):
		if pieces[i].kind=="bed": pieces[i].label.text="CAMA ATIVA | F3" if i==active_bed else "CAMA | F3"

func respawn(fallback: Vector3) -> Vector3:
	if active_bed<0 or active_bed>=pieces.size() or pieces[active_bed].kind!="bed": return fallback
	var w=survival.world
	var bed: Vector3=pieces[active_bed].at
	var space: PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
	for offset in [Vector3(1.25,0,0),Vector3(-1.25,0,0),Vector3(0,0,1.65),Vector3(0,0,-1.65)]:
		var pos: Vector3=w.terrain.grounded(bed+offset)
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
	var w=survival.world
	if not is_instance_valid(w.player) or is_instance_valid(w.player.car): return null
	var best: float=4.5
	var chosen: Node3D
	for car in w.cars:
		if not is_instance_valid(car) or not str(car.get_meta("driver","")).is_empty(): continue
		var dist: float=w.player.global_position.distance_to(car.global_position)
		if dist<best:
			best=dist
			chosen=car
	return chosen

func vehicle_access() -> bool:
	var w=survival.world
	return is_instance_valid(selected_car) and is_instance_valid(w.player) and not is_instance_valid(w.player.car) and str(selected_car.get_meta("driver","")).is_empty() and w.player.global_position.distance_to(selected_car.global_position)<4.5 and not w.rules.living("local").is_empty()

func open_vehicle() -> void:
	if survival.market_open: return
	selected_car=nearby_car()
	if not vehicle_access():
		survival.world.message("Aproxime-se de um veiculo estacionado.")
		return
	selected_chest=-1
	selected_chest_node=null
	open_storage(true)

func open(index: int) -> void:
	if survival.market_open or index<0 or index>=pieces.size() or pieces[index].kind!="chest": return
	selected_car=null
	selected_chest=index
	selected_chest_node=pieces[index].node
	if chest_access(): open_storage(false)

func chest_access() -> bool:
	var w=survival.world
	if not is_instance_valid(selected_chest_node) or not is_instance_valid(w.player) or is_instance_valid(w.player.car) or w.rules.living("local").is_empty(): return false
	# Resolve by node, not array position: dismantling another piece can shift indices.
	for i in range(pieces.size()):
		if pieces[i].node==selected_chest_node and pieces[i].kind=="chest":
			selected_chest=i
			return w.player.global_position.distance_to(pieces[i].at)<=5.5
	return false

func open_storage(vehicle: bool) -> void:
	survival.market_open=true
	survival.active_shop="vehicle_storage" if vehicle else "storage"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer=30
	survival.add_child(layer)
	survival.market_layer=layer
	var bg := ColorRect.new()
	bg.color=Color(0.03,0.06,0.07,0.95)
	layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size=Vector2(640,0)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",6)
	panel.add_child(col)
	var title := Label.new()
	title.text="PORTA-MALAS DO VEICULO" if vehicle else "BAU DE ARMAZENAMENTO"
	title.add_theme_font_size_override("font_size",26)
	col.add_child(title)
	summary=Label.new()
	col.add_child(summary)
	if vehicle:
		refuel_button=Button.new()
		refuel_button.text="Abastecer (+25% por galao da mochila)"
		refuel_button.pressed.connect(refuel_vehicle)
		col.add_child(refuel_button)
	else: refuel_button=null
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(0,300)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var items := VBoxContainer.new()
	items.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(items)
	rows.clear()
	for key in KEYS:
		var row := HBoxContainer.new()
		items.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(label)
		rows[key]=label
		for option in [["Guardar 5",5,true],["Guardar tudo",999999,true],["Retirar 5",5,false],["Retirar tudo",999999,false]]:
			var button := Button.new()
			button.text=option[0]
			button.pressed.connect(move_items.bind(key,int(option[1]),bool(option[2])))
			row.add_child(button)
	var gear_title := Label.new()
	gear_title.text="EQUIPAMENTOS (1 unidade por ferramenta/arma)"
	col.add_child(gear_title)
	var gear_in := HBoxContainer.new()
	col.add_child(gear_in)
	deposit_picker=OptionButton.new()
	deposit_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	gear_in.add_child(deposit_picker)
	deposit_equipment_button=Button.new()
	deposit_equipment_button.text="Guardar equipamento"
	deposit_equipment_button.pressed.connect(move_equipment.bind(true))
	gear_in.add_child(deposit_equipment_button)
	var gear_out := HBoxContainer.new()
	col.add_child(gear_out)
	withdraw_picker=OptionButton.new()
	withdraw_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	gear_out.add_child(withdraw_picker)
	withdraw_equipment_button=Button.new()
	withdraw_equipment_button.text="Retirar equipamento"
	withdraw_equipment_button.pressed.connect(move_equipment.bind(false))
	gear_out.add_child(withdraw_equipment_button)
	storage_notice=Label.new()
	col.add_child(storage_notice)
	storage_signature=""
	var close := Button.new()
	close.text="Fechar [Esc]"
	close.pressed.connect(survival.close_market)
	col.add_child(close)
	update_ui()

func update_ui() -> void:
	if not is_instance_valid(summary): return
	var vehicle: bool=survival.active_shop=="vehicle_storage"
	if vehicle and not vehicle_access(): return
	if not vehicle and not chest_access(): return
	var stock: Dictionary=selected_car.get_meta("cargo") if vehicle else pieces[selected_chest].stock
	var capacity: int=VEHICLES.capacity(int(selected_car.get_meta("car_index",0))) if vehicle else CAPACITY
	var pack: Dictionary=survival.world.rules.living("local")
	CARRY.sync(pack)
	var occupied: int=pack.carry_slots.size()-pack.carry_slots.count("")
	summary.text="Armazenamento: %d / %d unidades | Mochila/maos: %d / %d espacos" % [total(stock),capacity,occupied,pack.carry_slots.size()]
	if vehicle:
		var fuel: float=float(selected_car.get_meta("fuel",0.0))
		summary.text+="\nTanque: %d%%" % ceili(fuel)
		refuel_button.disabled=int(pack.get("fuel",0))<=0 or fuel>VEHICLES.TANK-VEHICLES.CAN_VALUE
	for key in KEYS:
		rows[key].text="%s: mochila %d | guardado %d" % [LABELS[key],int(pack.get(key,0)),int(stock.get(key,0))]
	refresh_equipment_pickers(pack,stock)

func refresh_equipment_pickers(pack: Dictionary,stock: Dictionary) -> void:
	var signature: String=str(pack.carry_slots)+str(pack.get("tools",[]))+str(equipment(stock))
	if signature==storage_signature: return
	storage_signature=signature
	deposit_picker.clear()
	withdraw_picker.clear()
	for i in range(pack.carry_slots.size()):
		var key: String=pack.carry_slots[i]
		var item: Dictionary={}
		if key.begins_with("item:"):
			for tool in pack.get("tools",[]):
				if int(tool.id)==int(key.trim_prefix("item:")):
					item=tool
					break
		elif key.begins_with("gun:"): item={"kind":"gun","model":key.trim_prefix("gun:")}
		if not item.is_empty():
			deposit_picker.add_item(LOOT.describe({"equipment":item}),i)
			deposit_picker.set_item_metadata(deposit_picker.item_count-1,key)
	var entries: Array=equipment(stock)
	for i in range(entries.size()):
		withdraw_picker.add_item(LOOT.describe({"equipment":entries[i]}),i)
	deposit_equipment_button.disabled=deposit_picker.item_count==0
	withdraw_equipment_button.disabled=withdraw_picker.item_count==0
	if deposit_picker.item_count>0: deposit_picker.select(0)
	if withdraw_picker.item_count>0: withdraw_picker.select(0)

func move_equipment(deposit: bool) -> void:
	if not survival.market_open: return
	var vehicle: bool=survival.active_shop=="vehicle_storage"
	if vehicle and not vehicle_access(): return
	if not vehicle and (survival.active_shop!="storage" or not chest_access()): return
	var pack: Dictionary=survival.world.rules.living("local")
	var stock: Dictionary=selected_car.get_meta("cargo") if vehicle else pieces[selected_chest].stock
	var capacity: int=VEHICLES.capacity(int(selected_car.get_meta("car_index",0))) if vehicle else CAPACITY
	var picker: OptionButton=deposit_picker if deposit else withdraw_picker
	if picker.selected<0: return
	var index: int=picker.get_selected_id()
	CARRY.sync(pack)
	if deposit and (index<0 or index>=pack.carry_slots.size() or pack.carry_slots[index]!=picker.get_item_metadata(picker.selected)):
		storage_notice.text="Inventario alterado. Selecione o equipamento novamente."
		update_ui()
		return
	var moved: bool=store_equipment(pack,stock,index,capacity) if deposit else take_equipment(pack,stock,index)
	storage_notice.text="Equipamento transferido." if moved else "Sem espaco ou equipamento indisponivel."
	if moved and is_instance_valid(survival.world.inventory): survival.world.inventory.apply_selected()
	update_ui()
	survival.world.refresh()

func refuel_vehicle() -> void:
	if not survival.market_open or survival.active_shop!="vehicle_storage" or not vehicle_access(): return
	var pack: Dictionary=survival.world.rules.living("local")
	selected_car.set_meta("fuel",VEHICLES.refuel(pack,float(selected_car.get_meta("fuel",0.0))))
	CARRY.sync(pack)
	update_ui()
	survival.world.refresh()

func move_items(key: String, amount: int, deposit: bool) -> void:
	if not survival.market_open: return
	var pack: Dictionary=survival.world.rules.living("local")
	var moved: int=0
	if survival.active_shop=="vehicle_storage":
		if not vehicle_access(): return
		var stock: Dictionary=selected_car.get_meta("cargo")
		moved=transfer(pack,stock,key,amount,deposit,VEHICLES.capacity(int(selected_car.get_meta("car_index",0))))
	elif survival.active_shop=="storage":
		if not chest_access(): return
		moved=transfer(pack,pieces[selected_chest].stock,key,amount,deposit)
	else: return
	storage_notice.text="%d unidade(s) transferida(s)." % moved if moved>0 else "Sem espaco ou nenhum item disponivel."
	if is_instance_valid(survival.world.inventory): survival.world.inventory.apply_selected()
	update_ui()
	survival.world.refresh()

func record() -> Dictionary:
	var saved: Array=[]
	for item in pieces: saved.append([item.kind,item.at,item.stock.duplicate(true),item.smelt_left,item.smelt_output,item.get("smelt_kind","iron"),item.get("fuel_left",0.0),item.get("enabled",true)])
	return {"pieces":saved,"bed":active_bed}

func restore(data: Dictionary) -> void:
	for item in data.get("pieces",[]):
		if item.size()>=3 and item[0] in ["chest","bed","bench","furnace","generator","lamp","sprinkler"] and pieces.size()<LIMIT:
			add_piece(item[0],item[1],item[2])
			if item[0]=="furnace" and item.size()>=5:
				pieces.back().smelt_left=clampf(float(item[3]),0.0,18.0)
				pieces.back().smelt_output=clampi(int(item[4]),0,5)
				pieces.back().smelt_kind=str(item[5]) if item.size()>=6 and item[5] in ["iron","steel","copper"] else "iron"
				update_furnace(pieces.back())
			if item.size()>=8:
				pieces.back().fuel_left=clampf(float(item[6]),0.0,POWER.MAX_FUEL)
				pieces.back().enabled=bool(item[7])
	tick_power(0.0)
	active_bed=int(data.get("bed",-1))
	if active_bed<0 or active_bed>=pieces.size() or pieces[active_bed].kind!="bed": active_bed=-1
	update_beds()
