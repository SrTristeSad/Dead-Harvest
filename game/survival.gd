extends Node
## Offline survival loop. Uses simulation time; nothing advances while closed.
const SAVE_STORE = preload("res://game/save_store.gd")
const SAVE := SAVE_STORE.SAVE
const BACKUP := SAVE_STORE.BACKUP
const TEMP := SAVE_STORE.TEMP
const RULES = preload("res://game/rules.gd")
const PORTABLE_LIGHT = preload("res://game/portable_light.gd")
const REST_RECOVERY = preload("res://game/rest_recovery.gd")
const MEDICAL = preload("res://game/medical.gd")
const WOUNDS = preload("res://game/wounds.gd")
const ILLNESS = preload("res://game/illness.gd")
var rest_session: Dictionary={}
const SLEEP_PANEL = preload("res://game/sleep_panel.gd")
const SLEEP_SPEED := 10.0
const WAKE_DISTANCE := 6.0
var sleep_overlay: SLEEP_PANEL
var sleep_target: Dictionary={}
var medical_session: Dictionary={}
const BLUEPRINTS = preload("res://game/blueprints.gd")
const OBJECTIVES = preload("res://game/objectives.gd")
const STARTER_GUIDE = preload("res://game/starter_guide.gd")
var starter_guide := STARTER_GUIDE.new()
var objectives = OBJECTIVES.new()
var objective_clock: float = 0.0
var objective_progress: Dictionary = {}
const GROW_SECONDS := 95.0
const CROPS := {
	"greens":{"name":"Hortalicas","grow":95.0,"yield":3,"color":Color("649946")},
	"carrot":{"name":"Cenouras","grow":65.0,"yield":2,"color":Color("df8739")},
	"tomato":{"name":"Tomates","grow":140.0,"yield":4,"color":Color("c84a3b")}
}
const CROP_ORDER := ["greens","carrot","tomato"]
const CROP_VISUALS = preload("res://game/crop_visuals.gd")
var crop_visuals := CROP_VISUALS.new()
var selected_crop := "greens"
var extra_seeds := {"carrot":0,"tomato":0}
var extra_crops := {"carrot":0,"tomato":0}
var traps: Array[Dictionary]=[]
var trap_clock := 0.0

# The player dictionary owns farm items after migration. Standalone legacy
# callers and old save records retain their original fields as a fallback.
func farming_state() -> Dictionary:
	if not is_instance_valid(world): return {}
	var p: Dictionary=world.rules.players.get("local",{})
	return p if p.get("farm_slots",false) else {}

func initialize_farm_inventory(p: Dictionary, fresh: bool) -> void:
	var totals: Dictionary={}
	if not fresh:
		for kind in CROP_ORDER:
			totals["seed_"+kind]=seeds if kind=="greens" else int(extra_seeds.get(kind,0))
			totals[kind]=crops if kind=="greens" else int(extra_crops.get(kind,0))
	RULES.CARRY.migrate_farming(p,totals)
	RULES.CARRY.migrate_homestead(p,{} if fresh else {"fish":homestead.fish,"eggs":homestead.eggs,"saplings":saplings})
	RULES.CARRY.migrate_rod(p,not fresh and homestead.rod)

func production_state() -> Dictionary:
	if not is_instance_valid(world): return {}
	var p: Dictionary=world.rules.players.get("local",{})
	return p if p.get("homestead_slots",false) else {}

func sapling_count() -> int:
	var p := production_state()
	return int(p.get("saplings",0)) if not p.is_empty() else saplings

func add_sapling(amount: int) -> bool:
	if sapling_count()+amount<0 or (amount>0 and sapling_count()+amount>REGROWTH.MAX_SAPLINGS): return false
	var p := production_state()
	if not p.is_empty(): return RULES.CARRY.try_change(p,{"saplings":amount})
	saplings+=amount
	return true

func seed_count(kind: String) -> int:
	var p := farming_state()
	if not p.is_empty(): return int(p.get("seed_"+kind,0))
	return seeds if kind=="greens" else int(extra_seeds.get(kind,0))

func crop_count(kind: String) -> int:
	var p := farming_state()
	if not p.is_empty(): return int(p.get(kind,0))
	return crops if kind=="greens" else int(extra_crops.get(kind,0))

func add_seed(kind: String, amount: int) -> bool:
	if not CROPS.has(kind): return false
	var p := farming_state()
	if not p.is_empty():
		var change: Dictionary={}
		change["seed_"+kind]=amount
		return RULES.CARRY.try_change(p,change)
	if seed_count(kind)+amount<0: return false
	if kind=="greens": seeds+=amount
	else: extra_seeds[kind]=seed_count(kind)+amount
	return true

func add_crop(kind: String, amount: int) -> bool:
	if not CROPS.has(kind): return false
	var p := farming_state()
	if not p.is_empty():
		var change: Dictionary={}
		change[kind]=amount
		return RULES.CARRY.try_change(p,change)
	if crop_count(kind)+amount<0: return false
	if kind=="greens": crops+=amount
	else: extra_crops[kind]=crop_count(kind)+amount
	return true

func cycle_crop() -> void:
	selected_crop=CROP_ORDER[(CROP_ORDER.find(selected_crop)+1)%CROP_ORDER.size()]
	world.message("Selecionado: %s (%d sementes)" % [CROPS[selected_crop].name,seed_count(selected_crop)])

const ASSETS := "res://assets/survival/"
const SETTLEMENT = preload("res://game/settlement.gd")
var settlement = SETTLEMENT.new()
const EVENTS = preload("res://game/exploration_events.gd")
var exploration_events := EVENTS.new()
const HOMESTEAD = preload("res://game/homestead.gd")
var homestead = HOMESTEAD.new()
const FURNITURE = preload("res://game/furniture.gd")
const UI = preload("res://game/ui_identity.gd")
const CRAFT_GRID = preload("res://game/craft_grid.gd")
var craft_panel: VBoxContainer
const POWER = preload("res://game/power.gd")
var shock_clock: float=0.0
var furniture = FURNITURE.new()

func _ready() -> void:
	homestead.survival=self
	furniture.survival=self
var forage_cells: Dictionary={}
var saplings: int=0
const REGROWTH = preload("res://game/resource_regrowth.gd")
var skill_buttons: Dictionary={}
var tool_quantity: SpinBox
var gear_buttons: Dictionary={}
var ammo_button: Button
var equipment_buttons: Dictionary={}
var magazine_buttons: Dictionary={}
var recovered_sites: Array[int]=[]
var exploration_layout: int=SETTLEMENT.COMMUNITY_LAYOUT
var active_shop := ""
var world
var plots: Array[Dictionary] = []
var camps: Array[Node3D] = []
var seeds := 2
var crops := 0
var hunger := 100.0
var thirst := 100.0
var harvested := 0
var pending := ""
var autosave := 0.0
var damage_clock := 0.0
var market_open := false
var market_layer: CanvasLayer
var market_status: Label
var trade_feedback: Label
var last_night := -1

func make_exploration() -> void:
	settlement.world=world
	settlement.plan_sites(world.map_seed,exploration_layout)
	exploration_events.configure(settlement.sites,world.map_seed)

func spawn_exploration_loot() -> void:
	settlement.spawn_site_loot()
	BLUEPRINTS.migrate(world.rules.players["local"],[],settlement.sites.size())

func site_blueprints(id: int) -> Array[String]:
	return BLUEPRINTS.for_site(id,settlement.sites.size())

func on_site_recovered(id: int) -> String:
	if id<0 or id>=settlement.sites.size() or id in recovered_sites: return ""
	var state: Dictionary=world.rules.living("local")
	if state.is_empty(): return ""
	recovered_sites.append(id)
	var learned: Array[String]=BLUEPRINTS.learn(state,site_blueprints(id))
	var xp: int=SETTLEMENT.xp_for(id)
	world.rules.gain(state,xp,0)
	var feedback := " | %s: +%d XP" % [SETTLEMENT.SITE_NAMES[id],xp]
	if not learned.is_empty(): feedback+=" | Projetos: "+BLUEPRINTS.describe(learned)
	return feedback

func blueprint_status(state: Dictionary) -> String:
	var known: Array[String]=[]
	for key in BLUEPRINTS.ORDER:
		if BLUEPRINTS.known(state,key): known.append(str(key))
	return "Locais explorados %d/%d | Projetos %d/%d: %s" % [recovered_sites.size(),settlement.sites.size(),known.size(),BLUEPRINTS.ORDER.size(),BLUEPRINTS.describe(known) if not known.is_empty() else "Explore os locais laranja do mapa"]

func refresh_objectives() -> void:
	var state: Dictionary=world.rules.living("local")
	if state.is_empty(): return
	var facilities: Array[String]=[]
	var powered: bool=false
	for item in furniture.pieces:
		if not is_instance_valid(item.get("node")): continue
		facilities.append(str(item.kind))
		if item.kind in ["lamp","floodlight"] and POWER.is_powered(item,furniture.pieces): powered=true
	objective_progress=objectives.values(state,facilities,harvested,recovered_sites.size(),powered)
	var result: Dictionary=objectives.evaluate(objective_progress)
	var structure: Array=[]
	if "shelter" not in starter_guide.completed:
		for piece in world.build_pieces:
			if not is_instance_valid(piece) or piece.is_queued_for_deletion() or piece.builder_id!="local": continue
			structure.append({"cell":piece.cell,"kind":piece.kind,"turn":piece.turn,"level":piece.level})
	starter_guide.update(state,facilities,not camps.is_empty(),hunger,thirst,objectives.completed,structure)
	if int(result.xp)>0:
		world.rules.gain(state,int(result.xp),0)
		var titles: Array=result.labels
		world.message("Conquista: %s | +%d XP" % [str(titles[0]) if titles.size()==1 else "%d metas concluídas" % titles.size(),result.xp])

func objective_journal() -> String:
	return starter_guide.journal()+"\n\n"+objectives.journal(objective_progress)

func status_text() -> String:
	var p: Dictionary=world.rules.players.get("local",{})
	var goal: String=objectives.next_hint(objective_progress)
	return "Combustivel: %d galoes | F1 veiculo\nMudas: %d | Shift+M plantar\n" % [int(p.get("fuel",0)),sapling_count()] + "Fome %d%% | Sede %d%% | Pedra %d\nMadeira %d | Ferro %d | Minerio %d | Pontos %d (F7)\n%s: %d sementes (O troca) | I planta/colhe\nPeixes %d | Ovos %d | M procurar sementes\n%s\nMeta: %s | Tab: diário" % [roundi(hunger),roundi(thirst),int(p.get("stone",0)),int(p.get("wood",0)),int(p.get("iron",0)),int(p.get("raw_iron",0)),int(p.get("skill_points",0)),CROPS[selected_crop].name,seed_count(selected_crop),homestead.product_count("fish"),homestead.product_count("eggs"),blueprint_status(p),goal]

func forage() -> void:
	var at := ground_target()
	if at==Vector3.INF or world.terrain.water_depth(at.x,at.z)>0.0 or not world.is_open(at,0.45):
		world.message("Mire em solo natural livre para procurar sementes")
		return
	var cell := Vector2i(floori(at.x/4.0),floori(at.z/4.0))
	if float(forage_cells.get(cell,-1000.0))+180.0>world.rules.time:
		world.message("Esta area ja foi vasculhada. Procure em outro lugar.")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed=hash([world.map_seed,cell])
	var kind: String=CROP_ORDER[rng.randi_range(0,CROP_ORDER.size()-1)]
	if not add_seed(kind,1):
		world.message("Sem espaço para sementes. Libere um espaço ou equipe uma mochila.")
		return
	forage_cells[cell]=world.rules.time
	var state: Dictionary=world.rules.living("local")
	if not state.is_empty(): world.rules.gain(state,3,0)
	var found_sapling: bool=add_sapling(1)
	world.message("+1 semente de %s%s" % [CROPS[kind].name," | +1 muda" if found_sapling else " | Sem espaço ou limite de mudas"])
	if rng.randf()<0.08 and homestead.chickens+homestead.pens.size()<8:
		homestead.chickens+=1
		world.message("Encontrou uma galinha selvagem! Y para instalar.")

func replant_tree() -> void:
	if world.rules.living("local").is_empty(): return
	if sapling_count()<=0:
		world.message("Sem mudas. Procure sementes com M.")
		return
	var at := ground_target()
	if not world.plant_tree(at):
		world.message("Solo ocupado, muito perto ou limite de 64 arvores plantadas.")
		return
	add_sapling(-1)
	world.message("Muda plantada. Cresce em 6 minutos de jogo ativo, se houver espaco.")

func request(command: String) -> void:
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or world.player.build_mode or is_instance_valid(world.player.car):
		if command!="save": return
	pending=command

func hint() -> String:
	if homestead.bite>0.0: return homestead.bite_hint()
	if homestead.fishing>0.0: return homestead.waiting_hint()
	var plot := nearest_plot()
	if not plot.is_empty():
		var left := maxf(0.0,float(CROPS[plot.kind].grow)-(world.rules.time-float(plot.planted)))
		return "Botão direito: colher " + str(CROPS[plot.kind].name) if left<=0 else "%s | pronta em %d s" % [CROPS[plot.kind].name,ceili(left)]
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
	var q := PhysicsRayQueryParameters3D.create(origin,origin+forward*6.0,15,[world.player.get_rid()])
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
	var plants:=MeshInstance3D.new()
	plants.name="CropVisual"
	node.add_child(plants)
	plots.append({"pos":at,"planted":planted,"kind":kind,"node":node,"plants":plants,"visual_stage":-1})
	update_plot(plots.back())

func update_plot(plot: Dictionary) -> void:
	if not is_instance_valid(plot.plants): return
	var progress: float=clampf((world.rules.time-float(plot.planted))/float(CROPS[plot.kind].grow),0.0,1.0)
	var stage: int=CROP_VISUALS.stage_for(progress)
	if int(plot.get("visual_stage",-1))==stage: return
	plot.plants.mesh=crop_visuals.mesh_for(str(plot.kind),stage)
	plot.visual_stage=stage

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
	var amount: int=int(CROPS[kind]["yield"])+world.rules.skill_rank("local","farming")
	var state: Dictionary=world.rules.living("local")
	if state.is_empty(): return false
	var changes: Dictionary={}
	changes[kind]=amount
	changes["seed_"+kind]=1
	if not RULES.CARRY.try_change(state,changes): return false
	harvested+=amount
	plot.node.queue_free()
	plots.erase(plot)
	if not state.is_empty(): world.rules.gain(state,6,0)
	world.message((helper+": " if not helper.is_empty() else "")+"+%d %s e +1 semente. Cozinhe na fogueira!" % [amount,CROPS[kind].name])
	return true

func farm() -> void:
	var plot := nearest_plot()
	if not plot.is_empty():
		if not harvest_plot(plot):
			world.message("Ainda crescendo" if world.rules.time-float(plot.planted)<float(CROPS[plot.kind].grow) else "Sem espaço para a colheita e a semente. A plantação foi preservada.")
		return
	if seed_count(selected_crop)<=0 or plots.size()>=64:
		world.message("Sem sementes ou limite de 64 plantacoes")
		return
	var at := ground_target()
	if not free_spot(at):
		world.message("Mire em solo plano e livre para plantar")
		return
	if not add_seed(selected_crop,-1): return
	add_plot(at,world.rules.time,selected_crop)
	world.message("%s plantadas! Colheita em %d segundos" % [CROPS[selected_crop].name,int(CROPS[selected_crop].grow)])

func add_camp(at: Vector3) -> void:
	var node := Node3D.new()
	world.add_child(node)
	node.position=at
	world.model(node,ASSETS+"Bonfire_Fire.fbx",Vector3.ZERO,0.65)
	# Keep the cooking props inside the camp footprint, including on reload.
	for prop in [["Pot_Small",0.32,Vector3(-0.44,0,0.22)],["Pan_Small",0.39,Vector3(-0.445,0,-0.22)],["Matchbox",0.12,Vector3(-0.32,0,0.43)]]:
		var offset: Vector3=world.terrain.grounded(at+prop[2])-at
		world.PACK_ART.on_surface(node,prop[0],prop[1],offset,prop[0]=="Matchbox")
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
	world.message("Fogueira instalada. Equipe comida e use o botão direito para comer. Descanso recupera vida perto dela.")

func drink(aimed: bool=false) -> void:
	var pos: Vector3=world.player.global_position
	if world.player.swimming or world.player.aquatic.underwater:
		world.message("Volte à margem para beber")
		return
	if aimed or world.terrain.water_depth(pos.x,pos.z)>0.01:
		thirst=minf(100.0,thirst+35.0)
		var sick: bool=ILLNESS.expose(world.rules.living("local"),"water",randf())
		world.message("Água imprópria | mal-estar" if sick else "Água não tratada bebida")
	else: world.message("Mire na água perto da margem e use o botão direito")

func drink_stored_water(kind: String="water") -> void:
	var p: Dictionary=world.rules.living("local")
	if kind not in ["water","clean_water"] or thirst>=100.0 or not RULES.CARRY.try_change(p,{kind:-1}):
		world.message("Sede satisfeita ou sem água")
		return
	thirst=minf(100.0,thirst+35.0)
	var boiled: bool=kind=="clean_water"
	var sick: bool=false
	if not boiled: sick=ILLNESS.expose(p,"water",randf())
	world.message("Água potável bebida" if boiled else ("Água imprópria | mal-estar" if sick else "Água não tratada bebida"))
	if is_instance_valid(world.inventory): world.inventory.apply_selected()

func eat_raw(kind: String) -> void:
	var p: Dictionary=world.rules.living("local")
	if not ILLNESS.RAW_FOOD.has(kind) or hunger>=100.0 or not RULES.CARRY.try_change(p,{kind:-1}):
		world.message("Fome satisfeita ou alimento indisponível")
		return
	hunger=minf(100.0,hunger+12.0)
	var sick: bool=ILLNESS.expose(p,"food",randf())
	world.message("Intoxicação alimentar | cozinhe os alimentos" if sick else "Alimento cru consumido")
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	if is_instance_valid(world.player) and not world.network.dedicated:
		world.player.play_consumption(kind)

func near_bench() -> bool:
	for item in furniture.pieces:
		if item.kind=="bench" and is_instance_valid(item.node) and not item.node.is_queued_for_deletion() and furniture.use_distance(item)<3.5: return true
	return false

func workbench_sound(event: String) -> void:
	if not bench_access(): return
	var best: float=3.5
	var at: Vector3=Vector3.INF
	for item in furniture.pieces:
		if item.kind!="bench" or not is_instance_valid(item.node) or item.node.is_queued_for_deletion(): continue
		var distance: float=furniture.use_distance(item)
		if distance<best:
			best=distance
			at=item.at+Vector3.UP*0.95
	if at.is_finite(): world.structure_sound(event,at)

func bench_access() -> bool:
	return market_open and active_shop=="bench" and near_bench() and not is_instance_valid(world.player.car) and not world.rules.living("local").is_empty()

func open_market(crafting: bool=true, at_bench: bool=false) -> void:
	if market_open: return
	if at_bench and not near_bench(): return
	active_shop=("bench" if at_bench else "craft") if crafting else "skills"
	market_open=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	market_layer=CanvasLayer.new()
	market_layer.layer=30
	add_child(market_layer)
	var bg := ColorRect.new()
	bg.color=UI.OVERLAY
	UI.apply(bg)
	market_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(940,590) if crafting else Vector2(650,590)
	center.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var title := Label.new()
	title.text=("BANCADA DE TRABALHO" if at_bench else "FABRICACAO BASICA E COZINHA") if crafting else "HABILIDADES DE SOBREVIVENCIA"
	title.add_theme_font_size_override("font_size",25)
	title.add_theme_color_override("font_color",UI.ACCENT)
	column.add_child(title)
	if crafting and not at_bench:
		var backpack := Button.new()
		backpack.text="Mochila"
		backpack.pressed.connect(return_to_backpack)
		column.add_child(backpack)
	market_status=Label.new()
	column.add_child(market_status)
	skill_buttons.clear()
	gear_buttons.clear()
	tool_quantity=null
	ammo_button=null
	equipment_buttons.clear()
	magazine_buttons.clear()
	if crafting:
		craft_panel=CRAFT_GRID.new()
		column.add_child(craft_panel)
		craft_panel.setup(self)
		if at_bench: craft_panel.free_grid.switch(true)
		tool_quantity=craft_panel.quantity
	else:
		for key in RULES.SKILLS:
			var button := Button.new()
			button.pressed.connect(trade.bind("skill_"+str(key)))
			column.add_child(button)
			skill_buttons[key]=button
	trade_feedback=Label.new()
	trade_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	trade_feedback.custom_minimum_size=Vector2(620,45)
	column.add_child(trade_feedback)
	var close := Button.new()
	close.text="Voltar [E / Esc]"
	close.pressed.connect(close_market)
	column.add_child(close)
	update_market()

func update_market() -> void:
	if not is_instance_valid(market_status): return
	var p: Dictionary=world.rules.living("local")
	if p.is_empty(): return
	if active_shop in ["craft","bench"]:
		market_status.text="Madeira %d  |  Pedra %d  |  Ferro %d  |  Aço %d  |  Nível %d  |  %s" % [int(p.wood),int(p.stone),int(p.iron),int(p.get("steel",0)),int(p.level),"Bancada em uso" if bench_access() else "Fabricação básica"]
		if is_instance_valid(craft_panel): craft_panel.refresh()
	else:
		market_status.text="Nivel %d | XP %d | Pontos disponiveis: %d\nGanhe XP coletando, fabricando, plantando e combatendo." % [int(p.level),int(p.xp),int(p.skill_points)]
		for key in skill_buttons:
			var rank: int=world.rules.skill_rank("local",key)
			var r: Dictionary=RULES.SKILLS[key]
			skill_buttons[key].text="%s [%d/3] | %s" % [r.name,rank,r.desc]
			skill_buttons[key].disabled=rank>=3 or int(p.skill_points)<=0

# Shared authorisation and fabrication for inventory and workbench.
func fabricate(kind: String, at_bench: bool=false, quantity: int=1) -> String:
	var p: Dictionary=world.rules.living("local")
	if p.is_empty() or is_instance_valid(world.player.car): return "Jogador indisponível"
	at_bench=at_bench and bench_access()
	var stock_before: Dictionary={}
	if at_bench:
		for key in RULES.CARRY.LIMITS: stock_before[key]=int(p.get(key,0))
	var drop := Callable(world,"drop_crafted_output")
	var before_drops: int=world.loot_crates.size()
	var result: String=""
	if kind=="bandage":
		result=MEDICAL.craft_bandage(p,drop)
	elif kind=="medkit":
		result=MEDICAL.craft_medkit(p,at_bench,drop)
	elif kind=="cook_water":
		result=ILLNESS.purify_water(p,homestead.near_camp(),drop)
	elif kind=="pipe_kit":
		result=furniture.WATER_NETWORK.craft_kit(p,drop)
	elif kind==PORTABLE_LIGHT.ID:
		result=PORTABLE_LIGHT.craft(p,at_bench,drop)
	elif RULES.TOOL_PARTS.PARTS.has(kind):
		var made: int=0
		var grounded: int=0
		quantity=clampi(quantity,1,100)
		for i in range(quantity):
			result=world.rules.craft_component("local",kind,drop,at_bench)
			if not result.contains(" fabricado | "): break
			made+=1
			if result.contains("no chão"): grounded+=1
		if quantity>1 and made>0:
			var reason: String=result if made<quantity else ""
			result="Componentes: %d/%d | %d no inventário | %d no chão" % [made,quantity,made-grounded,grounded]
			if not reason.is_empty(): result+=" | "+reason
	elif kind.begins_with("assemble_furniture_"):
		result=furniture.craft_item(p,kind.trim_prefix("assemble_furniture_"),drop,true)
	elif kind.begins_with("assemble_"):
		result=world.rules.craft_gear("local",kind.trim_prefix("assemble_"),at_bench,drop,true)
	elif kind.begins_with("place_"):
		result=furniture.craft_item(p,kind.trim_prefix("place_"),drop)
	elif kind in ["backpack","backpack_hide"]:
		result="Mochila equipada: %d espaços" % RULES.CARRY.pack_size(p) if RULES.CARRY.upgrade_pack(p,kind=="backpack_hide") else "Materiais insuficientes ou mochila no nível máximo"
	elif kind.begins_with("gear_"):
		var key: String=kind.trim_prefix("gear_")
		if RULES.GEAR.has(key) and RULES.GEAR[key].has("kind"):
			var crafted: int=0
			quantity=clampi(quantity,1,100)
			for i in range(quantity):
				var before_tools: int=world.rules.tool_items("local").size()
				var drops: int=world.loot_crates.size()
				result=world.rules.craft_gear("local",key,at_bench,drop)
				if world.rules.tool_items("local").size()==before_tools and world.loot_crates.size()==drops: break
				crafted+=1
			if crafted>0: result="Fabricadas: %d/%d" % [crafted,quantity]
		else:
			result=world.rules.craft_gear("local",key,at_bench,drop)
	elif kind.begins_with("mag_") and at_bench:
		result=world.rules.upgrade_magazine("local",kind.trim_prefix("mag_"),true)
	elif kind in RULES.ARMOR_RECIPES and at_bench:
		result=world.rules.craft_armor("local",kind,true,drop)
	elif kind=="repair_tool" and at_bench:
		result=world.rules.repair_tool("local",true)
	elif kind=="repair_armor" and at_bench:
		result=world.rules.repair_armor("local",true)
	else:
		result=homestead.craft(kind,drop,at_bench)
	if at_bench:
		# A completion sound follows a real paid transaction, never a cancelled
		# animation, a failed recipe or merely equipping an existing item.
		for key in stock_before:
			if int(p.get(key,0))<int(stock_before[key]):
				workbench_sound("craft_finish")
				break
	if world.loot_crates.size()>before_drops and not result.contains("chão"):
		result+=" | Excedente no chão."
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	world.refresh()
	return result

func craft_from_inventory(kind: String) -> String:
	if not is_instance_valid(world.inventory) or not world.inventory.opened or market_open: return "Abra o inventário"
	if world.rules.living("local").is_empty() or is_instance_valid(world.player.car): return "Jogador indisponível"
	# Only catalogue recipes available without a bench are accepted here.
	var allowed: bool=false
	for item in CRAFT_GRID.catalogue():
		if item.id==kind and not bool(item.bench):
			allowed=true
			break
	if not allowed: return "Requer bancada de trabalho"
	return fabricate(kind,false,1)

func trade(kind: String, requested_quantity: int=-1) -> void:
	if not market_open: return
	if active_shop=="skills" and kind.begins_with("skill_"):
		trade_feedback.text="Habilidade melhorada" if world.rules.spend_skill("local",kind.trim_prefix("skill_")) else "Sem ponto ou grau maximo"
	elif active_shop in ["craft","bench"]:
		var quantity: int=clampi(requested_quantity,1,100) if requested_quantity>0 else (int(tool_quantity.value) if is_instance_valid(tool_quantity) else 1)
		trade_feedback.text=fabricate(kind,bench_access(),quantity)
	else: return
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	update_market()
	world.refresh()

func return_to_backpack() -> void:
	if not market_open or active_shop!="craft": return
	close_market()
	if is_instance_valid(world.inventory): world.inventory.open()

func close_market() -> void:
	if active_shop=="sleep": sleep_target={}
	if active_shop in ["storage","vehicle_storage"]:
		furniture.clear_storage_feedback()
		furniture.cabin_storage=false
	if is_instance_valid(craft_panel): craft_panel.cancel_assembly()
	market_open=false
	active_shop=""
	craft_panel=null
	if is_instance_valid(market_layer): market_layer.queue_free()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func on_death() -> void:
	cancel_medical("",false)
	stop_rest("",false)
	furniture.cancel_placement()
	furniture.pipe_origin=null
	objectives.death()
	homestead.cancel_fishing()
	if market_open: close_market()
	hunger=80.0
	thirst=80.0
	world.rules.players.get("local",{}).erase(ILLNESS.KEY)
	for key in ["hygiene","dirty_time","contaminated"]: world.rules.players.get("local",{}).erase(key)

func tick(dt: float) -> void:
	if market_open and active_shop=="sleep":
		if not valid_sleep_target(sleep_target) or sleep_danger():
			close_market()
			world.message("Não é seguro dormir aqui agora.")
		else:
			market_layer.update_choice(world.rules.time)
	if market_open and active_shop=="vehicle_storage" and not furniture.vehicle_access():
		close_market()
		world.message("Veiculo fora de alcance.")
	if market_open and active_shop=="storage" and not furniture.chest_access():
		close_market()
		world.message("Bau fora de alcance.")
	if market_open and active_shop=="bench" and not bench_access():
		close_market()
		world.message("Bancada fora de alcance.")
	if not pending.is_empty():
		var cmd := pending
		pending=""
		match cmd:
			"farm": farm()
			"cycle_crop": cycle_crop()
			"trap": place_or_reset_trap()
			"camp": camp()
			"drink": drink()
			"forage": forage()
			"replant": replant_tree()
			"craft_menu": open_market(true)
			"skills": open_market(false)
			"bench": furniture.use("bench")
			"furnace": furniture.use("furnace")
			"generator": furniture.use("generator")
			"lamp": furniture.use("lamp")
			"sprinkler": furniture.use("sprinkler")
			"fish": homestead.start_fishing()
			"cycle_bait": homestead.cycle_bait()
			"chicken": homestead.tend()
			"chest": furniture.use("chest")
			"vehicle_storage": furniture.open_vehicle()
			"bed": furniture.use("bed")
			"dismantle": furniture.dismantle()
			"save": save_world()
	homestead.tick(dt)
	furniture.tick_furnaces(dt)
	furniture.tick_troughs(dt)
	# Charge water once per sprinkler, not once per nearby plant.
	furniture.WATER_NETWORK.advance_sprinklers(furniture.pieces,dt)
	for plot in plots:
		var bonus: float=furniture.WATER_NETWORK.irrigation_bonus(plot.pos,furniture.pieces)
		var remaining: float=maxf(0.0,float(CROPS[plot.kind].grow)-(world.rules.time-float(plot.planted)))
		plot.planted=float(plot.planted)-minf(bonus,remaining)
	furniture.tick_power(dt)
	tick_electric_fences(dt)
	trap_clock+=dt
	if trap_clock>=0.15:
		trap_clock=0.0
		check_traps()
	if world.creative_mode:
		hunger=100.0
		thirst=100.0
	else:
		var consumption: float=1.0-0.1*world.rules.skill_rank("local","survival")
		hunger=maxf(0.0,hunger-dt*0.045*consumption)
		thirst=maxf(0.0,thirst-dt*0.075*consumption)
		var body: Dictionary=world.rules.living("local")
		if preload("res://game/hygiene.gd").advance(body,dt): world.message("Contaminação • Sede e fome aumentam por 90 s")
		if body.get("contaminated",0)>0:
			hunger=maxf(0.0,hunger-dt*0.08)
			thirst=maxf(0.0,thirst-dt*0.14)
		var illness_drain: Vector2=ILLNESS.advance(world.rules.living("local"),dt)
		hunger=maxf(0.0,hunger-illness_drain.x)
		thirst=maxf(0.0,thirst-illness_drain.y)
		tick_wounds(dt)
	tick_medical(dt)
	tick_rest(dt)
	damage_clock+=dt
	if damage_clock>=3.0:
		damage_clock=0.0
		for plot in plots: update_plot(plot)
		if hunger<=0.0 or thirst<=0.0: world.hurt_player(3,"",false)
		else:
			for node in camps:
				if is_instance_valid(node) and node.position.distance_to(world.player.position)<3.0:
					var p: Dictionary=world.rules.living("local")
					if not p.is_empty() and WOUNDS.severity(p)==0: p.hp=mini(world.rules.max_health("local"),int(p.hp)+1)
					break
		# One warning and a nearby group per night, only if the player has built a base.
		var night := floori((world.rules.time+240.0)/720.0)
		var hour: float=world.DAY_CYCLE.hour_at(world.rules.time)
		if hour>=19.0 and night!=last_night and world.mobs.size()<18 and not world.build_pieces.is_empty():
			var target: Node3D
			var best := 35.0
			for piece in world.build_pieces:
				if not is_instance_valid(piece) or piece.is_queued_for_deletion() or piece.level>0 or piece.kind in [1,2,3,4,world.BUILD.TRIANGLE] or ((piece.kind==6 or world.BUILD.is_door(piece.kind)) and piece.gate_open and not piece.door_moving): continue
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
					world.spawn_mob(world.terrain.grounded(at),false,world.choose_zombie_type(count))
					var raider=world.mobs.back()
					raider.set_meta("raid",true)
					raider.raid_target=target
					count+=1
					if count>=3 or world.mobs.size()>=18: break
				if count>0:
					last_night=night
					world.message("Zumbis se aproximam da propriedade!")
	if not world.rules.living("local").is_empty():
		objectives.advance(dt)
	objective_clock+=dt
	if objective_clock>=0.5:
		objective_clock=0.0
		refresh_objectives()
	exploration_events.tick(world,dt)
	autosave+=dt
	if autosave>=90.0:
		autosave=0.0
		save_world(false)

func tick_electric_fences(dt: float) -> void:
	shock_clock+=dt
	var can_shock: bool=shock_clock>=1.0
	if can_shock: shock_clock=fmod(shock_clock,1.0)
	var active: Array[Node3D]=[]
	for piece in world.build_pieces:
		if not is_instance_valid(piece) or piece.is_queued_for_deletion() or piece.kind!=8: continue
		var powered: bool=POWER.available_time(piece.global_position,furniture.pieces)>0.0
		piece.set_powered(powered)
		if powered and can_shock: active.append(piece)
	if active.is_empty(): return
	# At most one hit per zombie per pulse, even at adjoining fences.
	for mob in world.mobs.duplicate():
		if not is_instance_valid(mob) or mob.dead: continue
		for piece in active:
			if POWER.fence_contact(piece.to_local(mob.global_position)):
				mob.hit(POWER.SHOCK_DAMAGE,"local")
				break

func read_save() -> Dictionary:
	var best: Dictionary=SAVE_STORE.inspect(SAVE_STORE.paths(world.creative_mode,world.slot_id)).best
	return best.get("record",{})

func save_world(notify: bool=true) -> bool:
	if not is_instance_valid(world.player): return false
	RULES.CARRY.sync(world.rules.players["local"])
	refresh_objectives()
	var pieces: Array=[]
	for piece in world.build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion():
			pieces.append(piece.save_record())
	var crop_records: Array=[]
	for plot in plots: crop_records.append([plot.pos,plot.planted,plot.kind])
	var camp_records: Array=[]
	for node in camps:
		if is_instance_valid(node): camp_records.append(node.position)
	var cars: Array=[]
	for car in world.cars:
		if is_instance_valid(car): cars.append([car.position,car.rotation.y,car.get_meta("car_index",0),car.get_meta("fuel",40.0),car.get_meta("cargo",{}).duplicate(true),int(car.get_meta("salvage_left",world.VEHICLE_SURVIVAL.salvage_hits(int(car.get_meta("car_index",0))))),int(car.get_meta("paint_index",-1)),world.VEHICLE_SURVIVAL.clean_components(car.get_meta("components",{})),car.get_meta("modules",{}).duplicate(true),int(car.get_meta("rolled",0)),int(car.get_meta("integrity",100)),bool(car.get_meta("burned",false))])
	# The v21 schema still requires this field. Old deposits are retired.
	var ores: Array=[]
	var loot: Array=[]
	for crate in world.loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion(): loot.append([crate.position,crate.get_meta("loot"),crate.get_meta("expiry"),crate.get_meta("supply"),crate.get_meta("site_id",-1),crate.get_meta(EVENTS.META,-1),crate.get_meta(SETTLEMENT.SITE_SUPPLIES.META,""),int(crate.get_meta(SETTLEMENT.SITE_SUPPLIES.FIXTURE_META,-1))])
	var at: Vector3=world.player.position
	if is_instance_valid(world.player.car):
		# Restore on foot at a safe clearing instead of inside the parked car.
		at=world.spawn
	var trap_records: Array=[]
	for trap in traps: trap_records.append([trap.pos,trap.armed])
	var record := {"version":21,"resource_layout":world.resource_layout,"exploration_events":exploration_events.record(world),"objectives":objectives.record(),"starter_guide":starter_guide.record(),"vehicles_019":true,"minerals_011":true,"minerals_013":true,"resource_remaining":world.resource_remaining.duplicate(true),"dormant_resources":world.dormant_resources.duplicate(true),"planted_trees":world.planted_trees.duplicate(true),"saplings":sapling_count(),"forage_cells":forage_cells,"furniture":furniture.record(),"site_doors":settlement.door_record(),"homestead":homestead.record(),"selected_crop":selected_crop,"extra_seeds":{"carrot":seed_count("carrot"),"tomato":seed_count("tomato")},"extra_crops":{"carrot":crop_count("carrot"),"tomato":crop_count("tomato")},"traps":trap_records,"recovered_sites":recovered_sites,"exploration_layout":exploration_layout,"seed":world.map_seed,"time":world.rules.time,"player":world.rules.players["local"].duplicate(true),"at":at,"yaw":world.player.rotation.y,"pieces":pieces,"plots":crop_records,"camps":camp_records,"cars":cars,"ores":ores,"loot":loot,"seeds":seed_count("greens"),"crops":crop_count("greens"),"hunger":hunger,"thirst":thirst,"air":world.player.aquatic.air,"harvested":harvested,"last_night":last_night}
	record.creative=world.creative_mode
	record.slot_title=world.slot_title
	record.house_salvage=settlement.salvage.removed.duplicate()
	record.site_notes=settlement.read_notes.duplicate()
	record.posture=world.player.posture() if not is_instance_valid(world.player.car) else "stand"
	record.zombie_corpses=world.zombie_corpse_records()
	if is_instance_valid(world.wildlife):
		record.wildlife=world.wildlife.call("record")
	if is_instance_valid(world.fish_population):
		record.aquatic_fauna=world.fish_population.call("record")
	var result: Dictionary=SAVE_STORE.save(record,SAVE_STORE.paths(world.creative_mode,world.slot_id))
	if not bool(result.ok):
		world.message(str(result.message))
		return false
	if notify: world.message("Mundo criativo salvo" if world.creative_mode else "Mundo salvo")
	return true

func restore(record: Dictionary) -> void:
	cancel_medical("",false)
	stop_rest("",false)
	objectives.restore(record.get("objectives",{}))
	starter_guide.restore(record.get("starter_guide",{}))
	world.rules.time=float(record.time)
	exploration_events.restore_state(record.get("exploration_events",{}),world.rules.time)
	world.rules.players["local"]=record.player
	var restored_player: Dictionary=world.rules.players["local"]
	if restored_player.has(WOUNDS.KEY) and WOUNDS.state(restored_player).is_empty(): restored_player.erase(WOUNDS.KEY)
	if not restored_player.get("mag_upgrades",[]) is Array: restored_player.mag_upgrades=[]
	else: restored_player.mag_upgrades=restored_player.get("mag_upgrades",[])
	world.rules.ensure_tools("local")
	world.rules.gain(restored_player,0,0)
	for key in ["raw_iron","coal","steel","raw_copper","copper","glass","fuel","tool_wear","armor_tier","armor_wear"]: world.rules.players["local"][key]=int(record.player.get(key,0))
	world.player.position=record.at
	world.player.rotation.y=float(record.yaw)
	world.player.restore_posture(str(record.get("posture","stand")))
	world.player.aquatic.restore(float(record.get("air",world.player.AQUATIC.MAX_AIR)))
	seeds=int(record.seeds)
	crops=int(record.crops)
	hunger=float(record.hunger)
	thirst=float(record.thirst)
	harvested=int(record.harvested)
	last_night=int(record.get("last_night",-1))
	recovered_sites.assign(record.get("recovered_sites",[]))
	settlement.salvage.restore(world,record.get("house_salvage",[]))
	settlement.restore_notes(record.get("site_notes",[]))
	BLUEPRINTS.migrate(world.rules.players["local"],recovered_sites,settlement.sites.size())
	selected_crop=str(record.get("selected_crop","greens"))
	if not CROPS.has(selected_crop): selected_crop="greens"
	for kind in ["carrot","tomato"]:
		extra_seeds[kind]=int(record.get("extra_seeds",{}).get(kind,0))
		extra_crops[kind]=int(record.get("extra_crops",{}).get(kind,0))
	for item in record.get("traps",[]): add_trap(item[0],bool(item[1]))
	for item in record.pieces:
		var piece = world.spawn_build_piece(item[0],int(item[1]),int(item[2]),"local",int(item[3]),int(item[8]) if item.size()>8 else 0,float(item[9]) if item.size()>9 else 0.0)
		if is_instance_valid(piece):
			piece.set_health(int(item[4]))
			if item.size()>5:
				if piece.kind==6: piece.set_gate_open(bool(item[5]))
				elif world.BUILD.is_door(piece.kind):
					piece.set_door_open(bool(item[5]))
					if item.size()>6 and item[6] is Array: piece.restore_door_motion(item[6])
			piece.restore_lock(item)
	for item in record.plots: add_plot(item[0],float(item[1]),str(item[2]) if item.size()>2 else "greens")
	for at in record.camps: add_camp(at)
	homestead.restore(record.get("homestead",{}))
	furniture.restore(record.get("furniture",{}))
	settlement.restore_doors(record.get("site_doors",{}))
	forage_cells=record.get("forage_cells",{})
	saplings=clampi(int(record.get("saplings",0)),0,REGROWTH.MAX_SAPLINGS)
	world.restore_resources(record.get("resource_remaining",{}),record.get("dormant_resources",{}),record.get("planted_trees",{}))
	for item in record.cars:
		var car: Node3D=world.spawn_car(item[0],int(item[2]),int(item[6]) if item.size()>6 else -1)
		if item.size()>5: car.set_meta("salvage_left",clampi(int(item[5]),1,world.VEHICLE_SURVIVAL.salvage_hits(int(item[2]))))
		car.rotation.y=float(item[1])
		if item.size()>3: car.set_meta("fuel",clampf(float(item[3]),0.0,100.0))
		if item.size()>4 and item[4] is Dictionary: car.set_meta("cargo",FURNITURE.clean_stock(item[4]))
		if item.size()>7: car.set_meta("components",world.VEHICLE_SURVIVAL.clean_components(item[7]))
		if item.size()>8 and world.VEHICLE_SURVIVAL.valid_modules(int(item[2]),item[8]):
			car.set_meta("modules",item[8].duplicate(true))
			world.refresh_vehicle_modules(car)
		if item.size()>10:
			car.set_meta("integrity",item[10])
			if item.size()>11 and item[11]: world.VEHICLE_CONTACT.char_wreck(car)
		if item.size()>9 and item[9]!=0: world.VEHICLE_CONTACT.roll(world,car,item[9],true)
		world.update_vehicle_suspension(car,0.0,true)
	for item in record.loot:
		var items: Dictionary=item[1].duplicate(true)
		if not record.get("vehicles_019",false) and bool(item[3]): items.fuel=2
		var cache_kind: String=str(item[6]) if item.size()>6 else ""
		var site_id: int=int(item[4]) if item.size()>4 else -1
		var slot: int=int(item[7]) if item.size()>7 else -1
		var fixture: StaticBody3D=settlement.fixture_body(site_id,slot)
		var at: Vector3=item[0]
		if slot>=0 and not is_instance_valid(fixture) and site_id>=0 and site_id<settlement.sites.size():
			at=settlement.sites[site_id].at+SETTLEMENT.SITE_SUPPLIES.fallback_offset(site_id,slot)
		var crate: Node3D=world.spawn_loot_crate(at,items,float(item[2]),bool(item[3]),cache_kind,fixture)
		if site_id>=0: crate.set_meta("site_id",site_id)
		if item.size()>5 and int(item[5]) in exploration_events.activated: exploration_events.mark_crate(crate,int(item[5]))
	world.restore_zombie_corpses(record.get("zombie_corpses",[]))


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

func sleeping() -> bool:
	return rest_session.has("wake_at")

func sleep_danger() -> bool:
	for mob in world.mobs:
		if not is_instance_valid(mob) or mob.dead or mob.is_queued_for_deletion(): continue
		if mob.global_position.distance_squared_to(world.player.global_position)<=WAKE_DISTANCE*WAKE_DISTANCE: return true
	return false

func valid_sleep_target(item: Dictionary) -> bool:
	var bed: Variant=item.get("node")
	if item.get("kind")!="bed" or not is_instance_valid(bed) or not bed is Node3D or not bed.is_inside_tree() or bed.is_queued_for_deletion(): return false
	if not is_instance_valid(world.player) or world.player.global_position.distance_to(bed.global_position)>REST_RECOVERY.REACH: return false
	if item.has("vehicle"):
		return is_instance_valid(item.vehicle) and world.vehicle_rest_bed(item.vehicle)==bed
	for piece in furniture.pieces:
		if piece.kind=="bed" and piece.node==bed: return true
	return false

func open_sleep(item: Dictionary) -> void:
	if rest_active() or rest_blocked() or medical_active() or world.client_mode or world.network.dedicated: return
	if not valid_sleep_target(item):
		world.message("Aproxime-se de uma cama disponível.")
		return
	if sleep_danger():
		world.message("Há zumbis perto demais para dormir.")
		return
	sleep_target=item
	active_shop="sleep"
	market_open=true
	var panel:=SLEEP_PANEL.new()
	market_layer=panel
	add_child(panel)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.cancelled.connect(close_market)
	panel.chosen.connect(confirm_sleep.bind(panel))
	panel.choose(world.rules.time,item.has("vehicle"))

func confirm_sleep(hours: int, panel: SLEEP_PANEL) -> void:
	if not market_open or active_shop!="sleep" or market_layer!=panel: return
	var item:=sleep_target
	close_market()
	if valid_sleep_target(item): begin_rest(item,hours)

# Advance the existing offline simulation. Never assign to the world clock:
# crops, generator fuel, thirst, encounters and saves keep their usual ordering.
func start_sleep(hours: int) -> void:
	var now: float=world.rules.time+world.tick_acc
	rest_session.wake_at=now+hours*SLEEP_PANEL.HOUR
	rest_session.previous_speed=Engine.time_scale
	sleep_overlay=SLEEP_PANEL.new()
	add_child(sleep_overlay)
	sleep_overlay.sleeping(now,rest_session.wake_at)
	Engine.time_scale=SLEEP_SPEED

func end_sleep() -> void:
	if not sleeping(): return
	Engine.time_scale=float(rest_session.previous_speed)
	if is_instance_valid(sleep_overlay):
		sleep_overlay.hide()
		sleep_overlay.queue_free()
	sleep_overlay=null

func _exit_tree() -> void:
	end_sleep()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and sleeping():
		stop_rest("Sono interrompido.",false)

func rest_active() -> bool:
	return not rest_session.is_empty()

func rest_blocked() -> bool:
	var player=world.player
	return not is_instance_valid(player) or is_instance_valid(player.car) or player.swimming or player.aquatic.underwater or player.build_mode or world.furniture_placement_active() or world.gameplay_ui_open() or homestead.fishing>0.0 or homestead.bite>0.0

func begin_vehicle_rest(car: Node3D) -> bool:
	var bed: Node3D=world.vehicle_rest_bed(car)
	if not is_instance_valid(bed):
		world.message("A cama precisa estar instalada em uma caminhonete estacionada e desocupada.")
		return false
	return begin_rest({"kind":"bed","node":bed,"vehicle":car})

func mobile_rest_valid() -> bool:
	if not rest_session.has("vehicle"): return true
	var car: Variant=rest_session.vehicle
	if not is_instance_valid(car) or not car is Node3D or car.is_queued_for_deletion(): return false
	if world.vehicle_rest_bed(car)!=rest_session.get("node"): return false
	var parked_at: Vector3=rest_session.get("vehicle_origin",Vector3.INF)
	var parked_yaw: float=float(rest_session.get("vehicle_yaw",0.0))
	return car.global_position.distance_to(parked_at)<=0.05 and absf(angle_difference(car.global_rotation.y,parked_yaw))<=0.025

func begin_rest(item: Dictionary, hours: int=0) -> bool:
	if hours<0 or hours>SLEEP_PANEL.MAX_HOURS: return false
	if hours>0 and (world.client_mode or world.network.dedicated or not valid_sleep_target(item)): return false
	var p: Dictionary=world.rules.living("local")
	var kind: String=str(item.get("kind",""))
	var node: Variant=item.get("node")
	if not REST_RECOVERY.INTERVALS.has(kind) or not is_instance_valid(node) or not node is Node3D or node.is_queued_for_deletion(): return false
	if rest_active():
		stop_rest("Descanso encerrado.")
		return false
	if p.is_empty() or rest_blocked() or medical_active(): return false
	var car: Variant=item.get("vehicle")
	if item.has("vehicle"):
		if kind!="bed" or not is_instance_valid(car) or not car is Node3D or world.vehicle_rest_bed(car)!=node: return false
	if WOUNDS.severity(p)>0:
		world.message("Controle o sangramento antes de descansar.")
		return false
	if world.player.global_position.distance_to(node.global_position)>REST_RECOVERY.REACH:
		world.message("Aproxime-se para descansar.")
		return false
	var max_hp: int=world.rules.max_health("local")
	if hours>0 and sleep_danger():
		world.message("Há zumbis perto demais para dormir.")
		return false
	if hours==0 and int(p.hp)>=max_hp:
		world.message("Sua vida já está completa.")
		return false
	if not REST_RECOVERY.enough_supplies(Vector2(hunger,thirst)):
		world.message("Coma e beba antes de descansar.")
		return false
	rest_session={"kind":kind,"node":node,"origin":world.player.global_position,"credit":0.0}
	if item.has("vehicle"):
		rest_session.vehicle=car
		rest_session.vehicle_origin=car.global_position
		rest_session.vehicle_yaw=car.global_rotation.y
	world.player.velocity.x=0.0
	world.player.velocity.z=0.0
	world.player.cancel_consumption()
	world.player.suppress_attack_until_release=true
	world.player.suppress_support_until_release=true
	world.player.viewmodel.hide()
	world.structure_sound("rest_sit",node.global_position+Vector3.UP*0.4)
	if hours>0: start_sleep(hours)
	else: world.message("Descansando. Mova-se ou use o botão direito para levantar.")
	world.refresh()
	return true

func stop_rest(reason: String="",refresh_view: bool=true) -> void:
	if not rest_active(): return
	var node: Variant=rest_session.get("node")
	if refresh_view and not reason.is_empty() and is_instance_valid(node) and node is Node3D and node.is_inside_tree() and not node.is_queued_for_deletion():
		world.structure_sound("rest_stand",node.global_position+Vector3.UP*0.4)
	end_sleep()
	rest_session.clear()
	if not reason.is_empty(): world.message(reason)
	if refresh_view: world.refresh()

func rest_detail() -> String:
	if not rest_active(): return ""
	if sleeping(): return "Dormindo • Esc ou clique para acordar"
	var interval: float=float(REST_RECOVERY.INTERVALS[rest_session.kind])
	var label: String="Cama da caminhonete" if rest_session.has("vehicle") else str(furniture.LABELS["furniture_"+str(rest_session.kind)])
	return "%s • +1 vida em %ds | Mova-se ou botão direito para parar" % [label,maxi(1,ceili(interval-float(rest_session.credit)))]

func tick_rest(dt: float) -> void:
	if not rest_active(): return
	var p: Dictionary=world.rules.living("local")
	var node: Variant=rest_session.get("node")
	if p.is_empty() or WOUNDS.severity(p)>0 or rest_blocked() or not is_instance_valid(node) or not node is Node3D or not node.is_inside_tree() or node.is_queued_for_deletion():
		stop_rest("Descanso interrompido.")
		return
	if not mobile_rest_valid():
		stop_rest("Descanso interrompido: caminhonete ou cama indisponível.")
		return
	var player=world.player
	var moving: bool=false
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		for key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]:
			if Input.is_physical_key_pressed(key): moving=true
	if moving or not REST_RECOVERY.staying(rest_session.origin,player.global_position,node.global_position):
		stop_rest("Descanso encerrado.")
		return
	if sleeping():
		if sleep_danger():
			stop_rest("Você acordou com um zumbi por perto.")
			return
		if not REST_RECOVERY.enough_supplies(Vector2(hunger,thirst)):
			stop_rest("Você acordou com fome ou sede.")
			return
	var result: Dictionary=REST_RECOVERY.step(rest_session.kind,int(p.hp),world.rules.max_health("local"),Vector2(hunger,thirst),float(rest_session.credit),dt)
	rest_session.credit=result.credit
	var needs: Vector2=result.needs
	hunger=100.0 if world.creative_mode else needs.x
	thirst=100.0 if world.creative_mode else needs.y
	p.hp=result.hp
	if sleeping():
		var now: float=world.rules.time+world.tick_acc+dt
		sleep_overlay.update_sleep(now)
		if now+0.00001>=float(rest_session.wake_at):
			stop_rest("Você acordou às "+world.DAY_CYCLE.clock_text(now+0.00001).left(5)+".")
		elif not REST_RECOVERY.enough_supplies(needs):
			stop_rest("Você acordou com fome ou sede.")
	elif result.done:
		stop_rest("Vida recuperada." if int(p.hp)>=world.rules.max_health("local") else "Descanso encerrado: coma e beba.")
	elif int(result.healed)>0:
		world.refresh()

func medical_active() -> bool:
	return not medical_session.is_empty()

func medical_detail() -> String:
	if not medical_active(): return ""
	var info: Dictionary=MEDICAL.ITEMS[medical_session.kind]
	return "%s • %d%% | Clique esquerdo para cancelar" % [info.name,clampi(floori(100.0*float(medical_session.elapsed)/float(info.duration)),0,100)]

func begin_medical(kind: String) -> bool:
	if medical_active(): return false
	var p: Dictionary=world.rules.living("local")
	if p.is_empty() or not MEDICAL.ITEMS.has(kind) or rest_active() or rest_blocked() or is_instance_valid(world.player.consumption_node): return false
	var max_hp: int=world.rules.max_health("local")
	var key: String=MEDICAL.selected_key(p)
	if not MEDICAL.can_use(p,key,kind,max_hp):
		world.message("Sem necessidade de tratamento ou suprimento não equipado.")
		return false
	var player=world.player
	medical_session={"kind":kind,"key":key,"elapsed":0.0,"epoch":player.pose_epoch}
	player.play_consumption(kind)
	player.suppress_attack_until_release=true
	player.suppress_support_until_release=true
	world.message("Aplicando "+str(MEDICAL.ITEMS[kind].name).to_lower()+"...")
	world.refresh()
	return true

func cancel_medical(reason: String="",refresh_view: bool=true) -> void:
	if not medical_active(): return
	medical_session.clear()
	if is_instance_valid(world.player): world.player.cancel_consumption()
	if not reason.is_empty(): world.message(reason)
	if refresh_view: world.refresh()

func tick_medical(dt: float) -> void:
	if not medical_active(): return
	var p: Dictionary=world.rules.living("local")
	var player=world.player
	var kind: String=medical_session.kind
	var key: String=medical_session.key
	var max_hp: int=world.rules.max_health("local")
	if rest_active() or rest_blocked() or not is_instance_valid(player) or player.pose_epoch!=int(medical_session.epoch) or player.sprinting or not is_instance_valid(player.consumption_node) or not MEDICAL.can_use(p,key,kind,max_hp):
		cancel_medical("Tratamento interrompido.")
		return
	medical_session.elapsed=float(medical_session.elapsed)+maxf(0.0,dt)
	if float(medical_session.elapsed)<float(MEDICAL.ITEMS[kind].duration): return
	var old_level: int=WOUNDS.severity(p)
	var restored: int=MEDICAL.complete(p,key,kind,max_hp)
	var level: int=WOUNDS.severity(p)
	cancel_medical("",false)
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	var feedback: String="+%d de vida" % restored if restored>0 else ""
	if level<old_level:
		if not feedback.is_empty(): feedback+=" | "
		feedback+="Sangramento controlado." if level==0 else WOUNDS.description(p)+"; trate novamente."
	world.message(feedback if not feedback.is_empty() else "Tratamento interrompido.")
	world.refresh()

func tick_wounds(dt: float) -> void:
	var p: Dictionary=world.rules.living("local")
	if p.is_empty() or WOUNDS.severity(p)==0 or world.safe>0.0: return
	var damage: int=WOUNDS.advance(p,dt)
	# Internal bleeding is not a new attack: do not create another wound or
	# restart/cancel an ongoing medical application.
	if damage>0: world.hurt_player(damage,"",false,"bleeding")
