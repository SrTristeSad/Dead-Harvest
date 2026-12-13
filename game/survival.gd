extends Node
## Offline survival loop. Uses simulation time; nothing advances while closed.
const SAVE := "user://harvest.save"
const BACKUP := "user://harvest.backup"
const TEMP := "user://harvest.tmp"
const GROW_SECONDS := 95.0
const CROPS := {
	"greens":{"name":"Hortalicas","grow":95.0,"yield":3,"price":5,"seed_cost":6,"color":Color("649946")},
	"carrot":{"name":"Cenouras","grow":65.0,"yield":2,"price":6,"seed_cost":8,"color":Color("df8739")},
	"tomato":{"name":"Tomates","grow":140.0,"yield":4,"price":8,"seed_cost":12,"color":Color("c84a3b")}
}
const CROP_ORDER := ["greens","carrot","tomato"]
var selected_crop := "greens"
var extra_seeds := {"carrot":0,"tomato":0}
var extra_crops := {"carrot":0,"tomato":0}
var traps: Array[Dictionary]=[]
var trap_clock := 0.0

func seed_count(kind: String) -> int:
	return seeds if kind=="greens" else int(extra_seeds.get(kind,0))

func crop_count(kind: String) -> int:
	return crops if kind=="greens" else int(extra_crops.get(kind,0))

func add_seed(kind: String, amount: int) -> void:
	if kind=="greens": seeds+=amount
	else: extra_seeds[kind]=seed_count(kind)+amount

func add_crop(kind: String, amount: int) -> void:
	if kind=="greens": crops+=amount
	else: extra_crops[kind]=crop_count(kind)+amount

func cycle_crop() -> void:
	selected_crop=CROP_ORDER[(CROP_ORDER.find(selected_crop)+1)%CROP_ORDER.size()]
	world.message("Selecionado: %s (%d sementes)" % [CROPS[selected_crop].name,seed_count(selected_crop)])

const ASSETS := "res://assets/survival/"
const SETTLEMENT = preload("res://game/settlement.gd")
var settlement = SETTLEMENT.new()
const HOMESTEAD = preload("res://game/homestead.gd")
var homestead = HOMESTEAD.new()
const SOCIAL = preload("res://game/social.gd")
var social = SOCIAL.new()
var social_id := ""
const FURNITURE = preload("res://game/furniture.gd")
var furniture = FURNITURE.new()

func _ready() -> void:
	homestead.survival=self
	social.survival=self
	furniture.survival=self
var town_layout := true
var recovered_sites: Array[int]=[]
var farm_reward_claimed := false
var exploration_reward_claimed := false
var active_shop := "all"
var world
var market_pos := Vector3(0,0,-11)
var plots: Array[Dictionary] = []
var camps: Array[Node3D] = []
var money := 15
var seeds := 4
var crops := 0
var hunger := 100.0
var thirst := 100.0
var sold := 0
var harvested := 0
var pending := ""
var autosave := 0.0
var damage_clock := 0.0
var market_open := false
var market_layer: CanvasLayer
var market_status: Label
var trade_feedback: Label
var last_night := -1

func make_market() -> void:
	settlement.world=world
	if town_layout:
		market_pos=Vector3(0,0,-15)
		settlement.build_town()
		settlement.plan_sites(world.map_seed)
		return
	# The original terrain generator reserves a flat central clearing.
	market_pos=world.terrain.grounded(market_pos)
	world.spawn_exclusions.append(Rect2(Vector2(-6,-15),Vector2(12,7)))
	var stand := Node3D.new()
	world.add_child(stand)
	stand.position=market_pos
	for x in [-4.0,4.0]:
		world.model(stand,ASSETS+"Tent.fbx",Vector3(x,0,-1.5),2.0)
		world.collider(stand,Vector3(x,0.85,-1.5),Vector3(2.2,1.7,2.0))
		world.mark_solid(market_pos+Vector3(x,0.85,-1.5),Vector3(2.2,1.7,2.0))
	world.model(stand,"res://assets/characters/Characters_Sam.gltf",Vector3(0,0,-1.6),1.75)
	world.model(stand,ASSETS+"Backpack.fbx",Vector3(1.2,0,-0.8),0.55)
	world.model(stand,ASSETS+"Radio.fbx",Vector3(-1.2,0,-0.8),0.45)
	var label := Label3D.new()
	label.text="POSTO DE COMERCIO\nM: negociar"
	label.position=Vector3(0,2.6,0)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=40
	label.pixel_size=0.008
	stand.add_child(label)

func spawn_exploration_loot() -> void:
	if town_layout: settlement.spawn_site_loot()

func on_site_recovered(id: int) -> void:
	if id>=0 and id<settlement.sites.size() and id not in recovered_sites:
		recovered_sites.append(id)
		world.message("Local explorado! Entregue o contrato no armazem.")

func nearby_shop() -> String:
	if not town_layout:
		return "all" if world.player.global_position.distance_to(market_pos)<5.0 else ""
	var best := 5.0
	var selected := ""
	for shop in settlement.SHOPS:
		var dist: float=world.player.global_position.distance_to(shop.at)
		if dist<best:
			best=dist
			selected=shop.id
	return selected

func status_text() -> String:
	var goal := "I: mire no solo e plante uma semente"
	if harvested>0: goal="M: venda colheita na cidade (amarelo)"
	if sold>=6 and not farm_reward_claimed: goal="M: receba o contrato de colheita"
	if farm_reward_claimed: goal="Explore locais laranja e fortifique sua base" if town_layout else "Fortifique sua base"
	return "F2: bau | F3: cama | F4: desmontar\nFome %d%% | Sede %d%%\n$ %d | %s: %d sementes (O troca) | Colheita %d\nPeixes %d | Ovos %d | N: fabricar | P: pescar | Y: galinhas\n%s" % [roundi(hunger),roundi(thirst),money,CROPS[selected_crop].name,seed_count(selected_crop),crops+crop_count("carrot")+crop_count("tomato"),homestead.fish,homestead.eggs,goal]

func request(command: String) -> void:
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or world.player.build_mode or is_instance_valid(world.player.car):
		if command!="save": return
	pending=command

func hint() -> String:
	if homestead.bite>0.0: return "FISGADA! P para recolher (%d s)" % ceili(homestead.bite)
	if homestead.fishing>0.0: return "Pescando... aguarde a fisgada | P cancela"
	var person: String=social.nearby() if town_layout else ""
	if not person.is_empty(): return "F7: conversar com %s | M: comercio" % social.residents[person].name
	if town_layout and not nearby_shop().is_empty() and not social.available(nearby_shop()): return "Estabelecimento fechado: comerciante ausente ou falecido"
	if not nearby_shop().is_empty(): return "M: negociar | " + {"farm":"Sementes e colheita","supply":"Suprimentos e contratos","clinic":"Tratamento e agua","all":"Mercado"}[nearby_shop()]
	var plot := nearest_plot()
	if not plot.is_empty():
		var left := maxf(0.0,float(CROPS[plot.kind].grow)-(world.rules.time-float(plot.planted)))
		return "I: colher " + str(CROPS[plot.kind].name) if left<=0 else "%s | pronta em %d s" % [CROPS[plot.kind].name,ceili(left)]
	return ""

func nearest_plot() -> Dictionary:
	var closest: Dictionary={}
	var at := ground_target()
	if at==Vector3.INF: return closest
	var best := 0.9
	for plot in plots:
		var dist: float=at.distance_to(plot.pos)
		if dist<best:
			best=dist
			closest=plot
	return closest

func ground_target() -> Vector3:
	var origin: Vector3=world.player.camera.global_position
	var forward: Vector3=-world.player.camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origin,origin+forward*6.0,1,[world.player.get_rid()])
	var hit: Dictionary=world.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider.name!="NaturalTerrain": return Vector3.INF
	var at: Vector3=hit.position
	at.x=snappedf(at.x,1.0)
	at.z=snappedf(at.z,1.0)
	return world.terrain.grounded(at)

func free_spot(at: Vector3) -> bool:
	if at==Vector3.INF or not world.is_open(at,0.9): return false
	if not homestead.near_pen(at,1.65).is_empty(): return false
	if not world.terrain.flat_area(Rect2(Vector2(at.x-0.5,at.z-0.5),Vector2.ONE)): return false
	for plot in plots:
		if at.distance_to(plot.pos)<1.65: return false
	for camp in camps:
		if is_instance_valid(camp) and at.distance_to(camp.position)<2.0: return false
	for trap in traps:
		if at.distance_to(trap.pos)<1.5: return false
	return true

func add_plot(at: Vector3, planted: float, kind: String="greens") -> void:
	if not CROPS.has(kind): kind="greens"
	var node := Node3D.new()
	world.add_child(node)
	node.position=at
	world.box(node,Vector3(0,0.04,0),Vector3(1.35,0.08,1.35),Color("594030"))
	var plants := Node3D.new()
	node.add_child(plants)
	for x in [-0.35,0.35]:
		for z in [-0.35,0.35]:
			var leaf := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius=0.23
			mesh.height=0.42
			leaf.mesh=mesh
			leaf.material_override=world.color_mat(CROPS[kind].color)
			plants.add_child(leaf)
			leaf.position=Vector3(x,0.23,z)
	plots.append({"pos":at,"planted":planted,"kind":kind,"node":node,"plants":plants})
	update_plot(plots.back())

func update_plot(plot: Dictionary) -> void:
	var growth := clampf((world.rules.time-float(plot.planted))/float(CROPS[plot.kind].grow),0.15,1.0)
	plot.plants.scale=Vector3(1,growth,1)

func resident_harvest_target(home: Vector3, at: Vector3) -> Dictionary:
	var result: Dictionary={}
	var best := INF
	for plot in plots:
		if home.distance_to(plot.pos)>12.0 or world.rules.time-float(plot.planted)<float(CROPS[plot.kind].grow): continue
		var distance: float=at.distance_to(plot.pos)
		if distance<best:
			best=distance
			result=plot
	return result

func harvest_plot(plot: Dictionary, helper: String="") -> bool:
	if not plots.has(plot) or world.rules.time-float(plot.planted)<float(CROPS[plot.kind].grow): return false
	var kind: String=plot.kind
	var amount: int=CROPS[kind]["yield"]
	add_crop(kind,amount)
	harvested+=amount
	add_seed(kind,1)
	plot.node.queue_free()
	plots.erase(plot)
	world.message((helper+": " if not helper.is_empty() else "")+"+%d %s e +1 semente. Venda na cidade!" % [amount,CROPS[kind].name])
	return true

func farm() -> void:
	var plot := nearest_plot()
	if not plot.is_empty():
		if not harvest_plot(plot): world.message("Ainda crescendo")
		return
	if seed_count(selected_crop)<=0 or plots.size()>=64:
		world.message("Sem sementes ou limite de 64 plantacoes")
		return
	var at := ground_target()
	if not free_spot(at):
		world.message("Mire em solo plano e livre para plantar")
		return
	add_seed(selected_crop,-1)
	add_plot(at,world.rules.time,selected_crop)
	world.message("%s plantadas! Colheita em %d segundos" % [CROPS[selected_crop].name,int(CROPS[selected_crop].grow)])

func add_camp(at: Vector3) -> void:
	var node := Node3D.new()
	world.add_child(node)
	node.position=at
	world.model(node,ASSETS+"Bonfire_Fire.fbx",Vector3.ZERO,0.65)
	var light := OmniLight3D.new()
	light.light_color=Color("ff9b48")
	light.light_energy=1.2
	light.omni_range=8.0
	light.position.y=0.65
	node.add_child(light)
	camps.append(node)

func camp() -> void:
	var at := ground_target()
	if camps.size()>=12 or not free_spot(at):
		world.message("Mire em solo livre para montar fogueira (limite 12)")
		return
	if not world.rules.pay_wood("local",8):
		world.message("Fogueira: precisa de 8 madeira")
		return
	add_camp(at)
	world.message("Fogueira instalada. F: comer. Descanso recupera vida perto dela.")

func drink() -> void:
	var pos: Vector3=world.player.global_position
	if world.terrain.water_depth(pos.x,pos.z)>0.01:
		thirst=minf(100.0,thirst+35.0)
		world.message("Agua coletada do rio")
	else: world.message("Entre na margem do rio e pressione U ou compre agua no posto")

func open_market(crafting: bool=false) -> void:
	var shop := "craft" if crafting else nearby_shop()
	if shop.is_empty():
		world.message("Cidade: ponto amarelo no minimapa")
		return
	if market_open: return
	if town_layout and shop!="craft" and not social.available(shop):
		world.message("Estabelecimento fechado: comerciante ausente ou falecido")
		return
	active_shop=shop
	market_open=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	market_layer=CanvasLayer.new()
	market_layer.layer=30
	add_child(market_layer)
	var bg := ColorRect.new()
	bg.color=Color(0.03,0.06,0.07,0.95)
	market_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(560,560)
	center.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var title := Label.new()
	title.text={"farm":"SEMENTES E COLHEITAS","supply":"ARMAZEM","clinic":"POSTO MEDICO","all":"POSTO DOS SOBREVIVENTES","craft":"FABRICACAO E COZINHA"}[active_shop]
	title.add_theme_font_size_override("font_size",27)
	column.add_child(title)
	market_status=Label.new()
	column.add_child(market_status)
	var rows: Array=[]
	if active_shop=="craft":
		rows.append_array([["Cozinhar 2 hortaliças (fogueira)","cook_greens"],["Cozinhar 2 tomates (fogueira)","cook_tomato"],["Vara de pesca - 6 madeira + 2 ferro","rod"],["Cozinhar 1 peixe (fogueira)","cook_fish"],["Cozinhar 1 ovo (fogueira)","cook_egg"],["Fabricar municao (ferro)","ammo"]])
	if active_shop in ["farm","all"]:
		rows.append_array([["Comprar galinha - $22 (Y instala)","chicken"],["Vender ovos - $7 cada","eggs"],["Vender peixes - $6 cada","fish"]])
		for kind in CROP_ORDER:
			rows.append(["Comprar 3 sementes de %s - $%d" % [CROPS[kind].name,CROPS[kind].seed_cost],"seed_"+kind])
		rows.append_array([["Vender toda a colheita (precos por cultura)","crop_all"],["Contrato: vender 6 produtos (+$25)","farm_reward"]])
	if active_shop in ["supply","all"]:
		rows.append_array([["Comprar comida - $5","food"],["Comprar 12 balas - $12","ammo"],["Comprar 12 madeira - $10","wood"],["Comprar 8 ferro - $12","iron"]])
		if town_layout and not settlement.sites.is_empty(): rows.append(["Contrato: explorar 1 local (+$30)","explore_reward"])
	if active_shop in ["clinic","all"]:
		rows.append_array([["Beber agua - $2","water"],["Tratamento +40 vida - $10","heal"]])
	for row in rows:
		var button := Button.new()
		button.text=row[0]
		button.pressed.connect(trade.bind(str(row[1])))
		column.add_child(button)
	trade_feedback=Label.new()
	column.add_child(trade_feedback)
	var close := Button.new()
	close.text="Voltar"
	close.pressed.connect(close_market)
	column.add_child(close)
	update_market()

func update_market() -> void:
	if is_instance_valid(market_status):
		market_status.text=status_text()+"\nVara: %s | Galinhas para instalar: %d" % ["sim" if homestead.rod else "nao",homestead.chickens]+"\nEstoque: %d hortalicas ($5), %d cenouras ($6), %d tomates ($8)" % [crops,crop_count("carrot"),crop_count("tomato")]+"\nContrato de colheita: %s | Exploracao: %s" % ["recebido" if farm_reward_claimed else "%d/6" % mini(sold,6),"recebido" if exploration_reward_claimed else "%d/1" % mini(recovered_sites.size(),1)]

func trade(kind: String) -> void:
	if not market_open: return
	if active_shop=="craft":
		trade_feedback.text=homestead.craft(kind)
		update_market()
		world.refresh()
		return
	if nearby_shop()!=active_shop: return
	if town_layout and not social.available(active_shop):
		trade_feedback.text="Comerciante indisponivel"
		return
	var state: Dictionary=world.rules.living("local")
	if state.is_empty(): return
	if kind=="chicken" and money>=22 and homestead.chickens+homestead.pens.size()<8:
		money-=22
		homestead.chickens+=1
	elif kind=="eggs" and homestead.eggs>0:
		money+=homestead.eggs*7
		homestead.eggs=0
	elif kind=="fish" and homestead.fish>0:
		money+=homestead.fish*6
		homestead.fish=0
	elif kind=="crop_all" and crops+crop_count("carrot")+crop_count("tomato")>0:
		for crop_kind in CROP_ORDER:
			var amount := crop_count(crop_kind)
			money+=amount*int(CROPS[crop_kind].price)
			sold+=amount
			add_crop(crop_kind,-amount)
	elif kind.begins_with("seed_"):
		var crop_kind := kind.trim_prefix("seed_")
		if not CROPS.has(crop_kind) or money<int(CROPS[crop_kind].seed_cost):
			trade_feedback.text="Sem dinheiro"
			return
		money-=int(CROPS[crop_kind].seed_cost)
		add_seed(crop_kind,3)
	elif kind=="farm_reward" and sold>=6 and not farm_reward_claimed:
		farm_reward_claimed=true
		money+=25
		seeds+=3
	elif kind=="explore_reward" and not recovered_sites.is_empty() and not exploration_reward_claimed:
		exploration_reward_claimed=true
		money+=30
	elif kind=="wood" and money>=10:
		money-=10
		state.wood+=12
	elif kind=="iron" and money>=12:
		money-=12
		state.iron+=8
	elif kind=="heal" and money>=10 and int(state.hp)<world.rules.max_health("local"):
		money-=10
		state.hp=mini(int(state.hp)+40,world.rules.max_health("local"))
	elif kind=="crop" and crops>0:
		crops-=1
		money+=5
		sold+=1
	elif kind=="seed" and money>=6:
		money-=6
		seeds+=3
	elif kind=="food" and money>=5:
		money-=5
		state.food+=1
	elif kind=="water" and money>=2 and thirst<100.0:
		money-=2
		thirst=minf(100.0,thirst+60.0)
	elif kind=="ammo" and money>=12:
		money-=12
		state.ammo+=12
	else:
		if is_instance_valid(trade_feedback): trade_feedback.text="Sem recursos ou contrato indisponivel"
		return
	if is_instance_valid(trade_feedback): trade_feedback.text="Negociacao concluida"
	update_market()
	world.refresh()

func close_market() -> void:
	market_open=false
	social_id=""
	if is_instance_valid(market_layer): market_layer.queue_free()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func on_death() -> void:
	homestead.fishing=0.0
	homestead.bite=0.0
	if market_open: close_market()
	hunger=80.0
	thirst=80.0

func tick(dt: float) -> void:
	if not pending.is_empty():
		var cmd := pending
		pending=""
		match cmd:
			"farm": farm()
			"cycle_crop": cycle_crop()
			"trap": place_or_reset_trap()
			"camp": camp()
			"drink": drink()
			"market": open_market()
			"craft_menu": open_market(true)
			"fish": homestead.start_fishing()
			"chicken": homestead.tend()
			"social": open_social()
			"home": social.set_home()
			"chest": furniture.use("chest")
			"bed": furniture.use("bed")
			"dismantle": furniture.dismantle()
			"save": save_world()
	homestead.tick(dt)
	if town_layout: social.tick(dt)
	trap_clock+=dt
	if trap_clock>=0.15:
		trap_clock=0.0
		check_traps()
	hunger=maxf(0.0,hunger-dt*0.045)
	thirst=maxf(0.0,thirst-dt*0.075)
	damage_clock+=dt
	if damage_clock>=3.0:
		damage_clock=0.0
		for plot in plots: update_plot(plot)
		if hunger<=0.0 or thirst<=0.0: world.hurt_player(3)
		else:
			for node in camps:
				if is_instance_valid(node) and node.position.distance_to(world.player.position)<3.0:
					var p: Dictionary=world.rules.living("local")
					if not p.is_empty(): p.hp=mini(world.rules.max_health("local"),int(p.hp)+1)
					break
		# One warning and a nearby group per night, only if the player has built a base.
		var night := floori((world.rules.time+240.0)/720.0)
		var hour: float=world.DAY_CYCLE.hour_at(world.rules.time)
		if hour>=19.0 and night!=last_night and world.mobs.size()<18 and not world.build_pieces.is_empty() and world.player.position.distance_to(market_pos)>12.0:
			var target: Node3D
			var best := 35.0
			for piece in world.build_pieces:
				if not is_instance_valid(piece) or piece.is_queued_for_deletion() or piece.level>0 or piece.kind in [1,2,3,4] or (piece.kind==6 and piece.gate_open): continue
				var distance: float=piece.position.distance_to(world.player.position)
				if distance<best:
					best=distance
					target=piece
			if is_instance_valid(target):
				var anchor: Vector3=target.position
				var count := 0
				for i in range(16):
					var angle := float(i)*TAU/16.0
					var at: Vector3=anchor+Vector3(cos(angle)*13,0,sin(angle)*13)
					if at.distance_to(world.player.position)<7.0 or not world.is_open(at,1.2) or not world.spawn_is_clear(at,1.2): continue
					world.spawn_mob(world.terrain.grounded(at),false)
					var raider=world.mobs.back()
					raider.set_meta("raid",true)
					raider.raid_target=target
					count+=1
					if count>=3 or world.mobs.size()>=18: break
				if count>0:
					last_night=night
					world.message("Zumbis se aproximam da propriedade!")
	autosave+=dt
	if autosave>=90.0:
		autosave=0.0
		save_world(false)

func read_save() -> Dictionary:
	for path in [SAVE,BACKUP]:
		var f := FileAccess.open(path,FileAccess.READ)
		if f==null: continue
		var raw: Variant=f.get_var(false)
		if raw is Dictionary and raw.get("version",0) in [2,3,4,5,6,7,8] and raw.has("seed") and raw.has("player"): return raw
	return {}

func save_world(notify: bool=true) -> bool:
	if not is_instance_valid(world.player): return false
	var pieces: Array=[]
	for piece in world.build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion(): pieces.append([piece.cell,piece.kind,piece.turn,piece.level,piece.hp,piece.gate_open])
	var crop_records: Array=[]
	for plot in plots: crop_records.append([plot.pos,plot.planted,plot.kind])
	var camp_records: Array=[]
	for node in camps:
		if is_instance_valid(node): camp_records.append(node.position)
	var cars: Array=[]
	for car in world.cars:
		if is_instance_valid(car): cars.append([car.position,car.rotation.y,car.get_meta("car_index",0)])
	var ores: Array=[]
	for ore in world.deposits:
		if is_instance_valid(ore): ores.append(ore.position)
	var loot: Array=[]
	for crate in world.loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion(): loot.append([crate.position,crate.get_meta("loot"),crate.get_meta("expiry"),crate.get_meta("supply"),crate.get_meta("site_id",-1)])
	var at: Vector3=world.player.position
	if is_instance_valid(world.player.car):
		# Restore on foot at a safe clearing instead of inside the parked car.
		at=world.spawn
	var trap_records: Array=[]
	for trap in traps: trap_records.append([trap.pos,trap.armed])
	var record := {"version":8,"furniture":furniture.record(),"social":social.record(),"homestead":homestead.record(),"selected_crop":selected_crop,"extra_seeds":extra_seeds,"extra_crops":extra_crops,"traps":trap_records,"town_layout":town_layout,"recovered_sites":recovered_sites,"farm_reward_claimed":farm_reward_claimed,"exploration_reward_claimed":exploration_reward_claimed,"seed":world.map_seed,"time":world.rules.time,"player":world.rules.players["local"].duplicate(true),"at":at,"yaw":world.player.rotation.y,"pieces":pieces,"plots":crop_records,"camps":camp_records,"cars":cars,"ores":ores,"loot":loot,"money":money,"seeds":seeds,"crops":crops,"hunger":hunger,"thirst":thirst,"sold":sold,"harvested":harvested,"last_night":last_night}
	var f := FileAccess.open(TEMP,FileAccess.WRITE)
	if f==null:
		world.message("Falha ao salvar")
		return false
	f.store_var(record,false)
	f.flush()
	f.close()
	if FileAccess.file_exists(SAVE):
		if FileAccess.file_exists(BACKUP): DirAccess.remove_absolute(BACKUP)
		if DirAccess.rename_absolute(SAVE,BACKUP)!=OK:
			world.message("Falha ao preparar backup")
			return false
	if DirAccess.rename_absolute(TEMP,SAVE)!=OK:
		world.message("Falha ao salvar; backup preservado")
		return false
	if notify: world.message("Mundo salvo")
	return true

func restore(record: Dictionary) -> void:
	world.rules.time=float(record.time)
	world.rules.players["local"]=record.player
	world.player.position=record.at
	world.player.rotation.y=float(record.yaw)
	money=int(record.money)
	seeds=int(record.seeds)
	crops=int(record.crops)
	hunger=float(record.hunger)
	thirst=float(record.thirst)
	sold=int(record.sold)
	harvested=int(record.harvested)
	last_night=int(record.get("last_night",-1))
	recovered_sites.assign(record.get("recovered_sites",[]))
	farm_reward_claimed=bool(record.get("farm_reward_claimed",false))
	exploration_reward_claimed=bool(record.get("exploration_reward_claimed",false))
	selected_crop=str(record.get("selected_crop","greens"))
	if not CROPS.has(selected_crop): selected_crop="greens"
	for kind in ["carrot","tomato"]:
		extra_seeds[kind]=int(record.get("extra_seeds",{}).get(kind,0))
		extra_crops[kind]=int(record.get("extra_crops",{}).get(kind,0))
	for item in record.get("traps",[]): add_trap(item[0],bool(item[1]))
	for item in record.pieces:
		var piece = world.spawn_build_piece(item[0],int(item[1]),int(item[2]),"local",int(item[3]))
		if is_instance_valid(piece):
			piece.set_health(int(item[4]))
			if item.size()>5 and piece.kind==6: piece.set_gate_open(bool(item[5]))
	for item in record.plots: add_plot(item[0],float(item[1]),str(item[2]) if item.size()>2 else "greens")
	for at in record.camps: add_camp(at)
	homestead.restore(record.get("homestead",{}))
	furniture.restore(record.get("furniture",{}))
	social.restore(record.get("social",{}))
	for at in record.ores: world.spawn_iron(at)
	for item in record.cars:
		var car: Node3D=world.spawn_car(item[0],int(item[2]))
		car.rotation.y=float(item[1])
	for item in record.loot:
		var crate: Node3D=world.spawn_loot_crate(item[0],item[1],float(item[2]),bool(item[3]))
		if item.size()>4 and int(item[4])>=0: crate.set_meta("site_id",int(item[4]))


func add_trap(at: Vector3, armed: bool=true) -> void:
	var node := Node3D.new()
	world.add_child(node)
	node.position=at
	var open_model: Node3D=world.model(node,ASSETS+"BearTrap_Open.fbx",Vector3.ZERO,0.2,0.85)
	var closed_model: Node3D=world.model(node,ASSETS+"BearTrap_Closed.fbx",Vector3.ZERO,0.25,0.85)
	var trap := {"pos":at,"node":node,"open":open_model,"closed":closed_model,"armed":armed}
	traps.append(trap)
	set_trap_armed(trap,armed)

func set_trap_armed(trap: Dictionary, armed: bool) -> void:
	trap.armed=armed
	if is_instance_valid(trap.open): trap.open.visible=armed
	if is_instance_valid(trap.closed): trap.closed.visible=not armed

func place_or_reset_trap() -> void:
	var at := ground_target()
	if at==Vector3.INF:
		world.message("Mire no solo para colocar ou rearmar armadilha")
		return
	for trap in traps:
		if at.distance_to(trap.pos)<1.0:
			if trap.armed: world.message("Armadilha ja armada")
			else:
				set_trap_armed(trap,true)
				world.message("Armadilha rearmada")
			return
	var state: Dictionary=world.rules.living("local")
	if state.is_empty(): return
	if traps.size()>=24 or not free_spot(at):
		world.message("Solo ocupado ou limite de 24 armadilhas")
		return
	if int(state.iron)<4 or int(state.wood)<2:
		world.message("Armadilha: 4 ferro e 2 madeira")
		return
	state.iron-=4
	state.wood-=2
	add_trap(at)
	world.message("Armadilha instalada. J para rearmar apos disparo")

func check_traps() -> void:
	for trap in traps:
		if not trap.armed: continue
		for mob in world.mobs.duplicate():
			if not is_instance_valid(mob) or mob.dead: continue
			var delta: Vector3=mob.global_position-trap.pos
			if absf(delta.y)>2.0 or Vector2(delta.x,delta.z).length()>0.65: continue
			set_trap_armed(trap,false)
			mob.hit(45,"local")
			world.message("Armadilha disparada!")
			break


func open_social() -> void:
	if market_open or not town_layout: return
	var id: String=social.nearby()
	if id.is_empty():
		world.message("Aproxime-se de um sobrevivente para conversar")
		return
	social_id=id
	active_shop="social"
	market_open=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	market_layer=CanvasLayer.new()
	market_layer.layer=30
	add_child(market_layer)
	var bg := ColorRect.new()
	bg.color=Color(0.03,0.06,0.07,0.92)
	market_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size=Vector2(560,0)
	center.add_child(column)
	market_status=Label.new()
	market_status.add_theme_font_size_override("font_size",22)
	column.add_child(market_status)
	var gift_name: String={"farm":"tomate","supply":"peixe","clinic":"cenoura"}[id]
	for row in [["Conversar","talk"],["Dar presente: 1 "+gift_name,"gift"],["Pedir em namoro","date"],["Pedir em casamento","marry"],["Cuidar (+20 vida, 1 comida)","care"],["Alternar ajuda na colheita","help"]]:
		var button := Button.new()
		button.text=row[0]
		button.pressed.connect(social_action.bind(str(row[1])))
		column.add_child(button)
	trade_feedback=Label.new()
	trade_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	trade_feedback.custom_minimum_size=Vector2(560,80)
	column.add_child(trade_feedback)
	var close := Button.new()
	close.text="Voltar"
	close.pressed.connect(close_market)
	column.add_child(close)
	update_social()

func update_social() -> void:
	if not social.alive(social_id): return
	var r: Dictionary=social.residents[social_id]
	market_status.text="%s - %s\nAfinidade: %d/100 | %s | Vida: %d/100" % [r.name,social.PEOPLE[social_id].role,int(r.bond),r.relation,int(r.hp)]
	if r.relation=="casamento": market_status.text+="\nAjuda na colheita: "+("ativa" if r.help_farm else "desativada")
	if not social.memorial.is_empty():
		var lost: Dictionary=social.memorial.back()
		market_status.text+="\nEm memoria: %s (%s)" % [lost.name,lost.role]

func social_action(action: String) -> void:
	if not market_open or active_shop!="social" or not social.alive(social_id): return
	if social.nearby()!=social_id: return
	var reply := ""
	match action:
		"talk": reply=social.talk(social_id,world.rules.time)
		"gift": reply=social.gift(social_id,world.rules.time)
		"date": reply=social.date_person(social_id)
		"marry": reply=social.marry(social_id)
		"care": reply=social.care(social_id)
		"help": reply=social.toggle_help(social_id)
	trade_feedback.text=reply
	update_social()
	world.refresh()
