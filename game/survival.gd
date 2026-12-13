extends Node
## Offline survival loop. Uses simulation time; nothing advances while closed.
const SAVE := "user://harvest_survival.save"
const BACKUP := "user://harvest_survival.backup"
const TEMP := "user://harvest_survival.tmp"
const RULES = preload("res://game/rules.gd")
const BLUEPRINTS = preload("res://game/blueprints.gd")
const OBJECTIVES = preload("res://game/objectives.gd")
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
var exploration_layout: int=SETTLEMENT.RESIDENTIAL_LAYOUT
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
		if item.kind=="lamp" and POWER.is_powered(item,furniture.pieces): powered=true
	objective_progress=objectives.values(state,facilities,harvested,recovered_sites.size(),powered)
	var result: Dictionary=objectives.evaluate(objective_progress)
	if int(result.xp)>0:
		world.rules.gain(state,int(result.xp),0)
		var titles: Array=result.labels
		world.message("Conquista: %s | +%d XP" % [str(titles[0]) if titles.size()==1 else "%d metas concluídas" % titles.size(),result.xp])

func objective_journal() -> String:
	return objectives.journal(objective_progress)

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
	if homestead.bite>0.0: return "FISGADA! P para recolher (%d s)" % ceili(homestead.bite)
	if homestead.fishing>0.0: return "Pescando... aguarde a fisgada | P cancela"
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
	else: world.message("Entre na margem do rio e pressione U")

func near_bench() -> bool:
	for item in furniture.pieces:
		if item.kind=="bench" and is_instance_valid(item.node) and not item.node.is_queued_for_deletion() and world.player.global_position.distance_to(item.at)<3.5: return true
	return false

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
	bg.color=Color(0.03,0.06,0.07,0.95)
	market_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(650,590)
	center.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var title := Label.new()
	title.text=("BANCADA DE TRABALHO" if at_bench else "FABRICACAO BASICA E COZINHA") if crafting else "HABILIDADES DE SOBREVIVENCIA"
	title.add_theme_font_size_override("font_size",25)
	column.add_child(title)
	market_status=Label.new()
	column.add_child(market_status)
	skill_buttons.clear()
	gear_buttons.clear()
	tool_quantity=null
	ammo_button=null
	equipment_buttons.clear()
	magazine_buttons.clear()
	if crafting:
		var quantity_row:=HBoxContainer.new()
		column.add_child(quantity_row)
		var quantity_label:=Label.new()
		quantity_label.text="Quantidade de ferramentas (limitada por materiais e espaços)"
		quantity_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		quantity_row.add_child(quantity_label)
		tool_quantity=SpinBox.new()
		tool_quantity.min_value=1
		tool_quantity.max_value=100
		tool_quantity.step=1
		tool_quantity.value=1
		quantity_row.add_child(tool_quantity)
		for key in RULES.GEAR:
			var button := Button.new()
			button.pressed.connect(trade.bind("gear_"+str(key)))
			column.add_child(button)
			gear_buttons[key]=button
		if at_bench:
			ammo_button=Button.new()
			ammo_button.text="Municao: +%d balas / %d ferro" % [RULES.SURVIVAL_AMMO_BATCH,RULES.SURVIVAL_AMMO_COST]
			ammo_button.pressed.connect(trade.bind("ammo"))
			column.add_child(ammo_button)
			for key in RULES.MAG_UPGRADES:
				var mod_button := Button.new()
				mod_button.pressed.connect(trade.bind("mag_"+str(key)))
				column.add_child(mod_button)
				magazine_buttons[key]=mod_button
			for row in [["iron_armor","Colete improvisado | 18 ferro + 4 madeira | Nv 3"],["steel_armor","Armadura balística | 12 aco + 6 madeira | Nv 6"],["repair_tool","Reparar ferramenta (custo conforme desgaste)"],["repair_armor","Reparar proteção do torso (custo conforme desgaste)"]]:
				var equip_button := Button.new()
				equip_button.text=str(row[1])
				equip_button.pressed.connect(trade.bind(str(row[0])))
				column.add_child(equip_button)
				equipment_buttons[str(row[0])]=equip_button
		for row in [["Vara de pesca - 6 madeira + 2 ferro","rod"],["Cozinhar 2 hortalicas (fogueira)","cook_greens"],["Cozinhar 2 cenouras (fogueira)","cook_carrot"],["Cozinhar 2 tomates (fogueira)","cook_tomato"],["Cozinhar 1 peixe (fogueira)","cook_fish"],["Cozinhar 1 ovo (fogueira)","cook_egg"]]:
			var button := Button.new()
			button.text=row[0]
			button.pressed.connect(trade.bind(str(row[1])))
			column.add_child(button)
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
	close.text="Voltar [Esc]"
	close.pressed.connect(close_market)
	column.add_child(close)
	update_market()

func update_market() -> void:
	if not is_instance_valid(market_status): return
	var p: Dictionary=world.rules.living("local")
	if p.is_empty(): return
	if active_shop in ["craft","bench"]:
		if is_instance_valid(ammo_button):
			var reason: String=world.rules.survival_ammo_error("local",bench_access())
			ammo_button.disabled=not reason.is_empty()
			ammo_button.tooltip_text=reason
		market_status.text="Madeira %d | Pedra %d | Ferro %d | Minerio %d | Nivel %d\n%s | Bancada: %s | Comida %d | Balas %d\nHortalicas %d | Cenouras %d | Tomates %d | Peixes %d | Ovos %d" % [int(p.wood),int(p.stone),int(p.iron),int(p.get("raw_iron",0)),int(p.level),RULES.TOOL_NAMES[world.rules.tool_tier("local")],"em uso" if bench_access() else ("proxima: mire e use F8" if near_bench() else "distante (F8)"),int(p.food),int(p.ammo),crop_count("greens"),crop_count("carrot"),crop_count("tomato"),homestead.product_count("fish"),homestead.product_count("eggs")]
		market_status.text+="\nCarvao %d | Aco %d | Cobre bruto %d | Cobre %d" % [int(p.get("coal",0)),int(p.get("steel",0)),int(p.get("raw_copper",0)),int(p.get("copper",0))]
		market_status.text+="\n"+world.rules.equipment_status("local")
		market_status.text+="\n"+blueprint_status(p)
		for key in magazine_buttons:
			var recipe: Dictionary=RULES.MAG_UPGRADES[key]
			var installed: bool=world.rules.magazine_upgraded("local",str(key))
			var owned: bool=key in p.get("owned_weapons",[])
			magazine_buttons[key].text="%s | Carregador +%d | %d ferro | Nv %d%s" % [RULES.GEAR[key].name,recipe.bonus,recipe.iron,recipe.level," | Instalado" if installed else ("" if owned else " | Arma necessaria")]
			magazine_buttons[key].disabled=installed or not owned or not bench_access() or int(p.level)<int(recipe.level) or int(p.iron)<int(recipe.iron)
		for key in equipment_buttons:
			var disabled: bool=not bench_access()
			if key in RULES.ARMOR_RECIPES:
				var recipe: Dictionary=RULES.ARMOR_RECIPES[key]
				disabled=disabled or world.rules.owns_armor("local",int(recipe.tier)) or int(p.level)<int(recipe.level) or world.rules.tool_tier("local")<int(recipe.tool) or int(p.wood)<int(recipe.wood) or int(p.iron)<int(recipe.iron) or int(p.steel)<int(recipe.steel)
			elif key=="repair_tool": disabled=disabled or int(p.get("tool_wear",0))<=0
			elif key=="repair_armor": disabled=disabled or int(p.get("armor_wear",0))<=0
			if key=="steel_armor":
				var known: bool=BLUEPRINTS.known(p,key)
				equipment_buttons[key].text="Armadura balística | 12 aco + 6 madeira | Nv 6"+("" if known else " | Projeto desconhecido")
				disabled=disabled or not known
			equipment_buttons[key].disabled=disabled
		for key in gear_buttons:
			var r: Dictionary=RULES.GEAR[key]
			var owned: bool=key in p.owned_weapons
			gear_buttons[key].text=(str(r.name)+" | "+("Equipar" if key in p.owned_weapons else "Fabricada")) if owned else "%s | %d madeira / %d pedra / %d ferro | Nv %d%s" % [r.name,r.wood,r.stone,r.iron,r.level," + bancada" if r.bench else ""]
			if not owned and int(r.get("steel",0))>0: gear_buttons[key].text+=" | %d aco" % int(r.steel)
			if r.has("kind"):
				var count: int=0
				for item in world.rules.tool_items("local"):
					if item.kind==r.kind and int(item.tier)==int(r.grade): count+=1
				gear_buttons[key].text+=" | Possui: %d" % count
			var locked: bool=not owned and not BLUEPRINTS.known(p,str(key))
			if locked: gear_buttons[key].text+=" | Projeto desconhecido"
			var affordable: bool=true
			for material in ["wood","stone","iron","steel"]:
				if int(p.get(material,0))<int(r.get(material,0)): affordable=false
			gear_buttons[key].disabled=locked or (not owned and (not affordable or int(p.level)<int(r.level) or world.rules.tool_tier("local")<int(r.tier) or (bool(r.bench) and not bench_access())))
	else:
		market_status.text="Nivel %d | XP %d | Pontos disponiveis: %d\nGanhe XP coletando, fabricando, plantando e combatendo." % [int(p.level),int(p.xp),int(p.skill_points)]
		for key in skill_buttons:
			var rank: int=world.rules.skill_rank("local",key)
			var r: Dictionary=RULES.SKILLS[key]
			skill_buttons[key].text="%s [%d/3] | %s" % [r.name,rank,r.desc]
			skill_buttons[key].disabled=rank>=3 or int(p.skill_points)<=0

func trade(kind: String) -> void:
	if not market_open: return
	if active_shop=="skills" and kind.begins_with("skill_"):
		trade_feedback.text="Habilidade melhorada" if world.rules.spend_skill("local",kind.trim_prefix("skill_")) else "Sem ponto ou grau maximo"
	elif active_shop in ["craft","bench"] and kind.begins_with("gear_"):
		var key := kind.trim_prefix("gear_")
		if RULES.GEAR.has(key) and RULES.GEAR[key].has("kind"):
			var crafted: int=0
			var result: String=""
			var quantity: int=int(tool_quantity.value) if is_instance_valid(tool_quantity) else 1
			for i in range(quantity):
				var before: int=world.rules.tool_items("local").size()
				result=world.rules.craft_gear("local",key,bench_access())
				if world.rules.tool_items("local").size()==before: break
				crafted+=1
			trade_feedback.text="Fabricadas: %d/%d | Tab: organize os espaços" % [crafted,quantity] if crafted>0 else result
			if crafted>0:
				world.player.tool_mode=true
				world.player.build_mode=false
		else:
			trade_feedback.text=world.rules.craft_gear("local",key,bench_access())
			if key in world.rules.players["local"].owned_weapons: world.player.tool_mode=false
	elif active_shop=="bench" and kind.begins_with("mag_"):
		trade_feedback.text=world.rules.upgrade_magazine("local",kind.trim_prefix("mag_"),bench_access())
	elif active_shop=="bench" and kind in RULES.ARMOR_RECIPES:
		trade_feedback.text=world.rules.craft_armor("local",kind,bench_access())
	elif active_shop=="bench" and kind=="repair_tool":
		trade_feedback.text=world.rules.repair_tool("local",bench_access())
	elif active_shop=="bench" and kind=="repair_armor":
		trade_feedback.text=world.rules.repair_armor("local",bench_access())
	elif active_shop in ["craft","bench"]:
		trade_feedback.text=homestead.craft(kind)
	else: return
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	update_market()
	world.refresh()

func close_market() -> void:
	market_open=false
	active_shop=""
	if is_instance_valid(market_layer): market_layer.queue_free()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func on_death() -> void:
	objectives.death()
	homestead.cancel_fishing()
	if market_open: close_market()
	hunger=80.0
	thirst=80.0

func tick(dt: float) -> void:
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
			"chicken": homestead.tend()
			"chest": furniture.use("chest")
			"vehicle_storage": furniture.open_vehicle()
			"bed": furniture.use("bed")
			"dismantle": furniture.dismantle()
			"save": save_world()
	homestead.tick(dt)
	furniture.tick_furnaces(dt)
	# Apply crop bonus before fuel is consumed, including partial final seconds.
	for plot in plots:
		var bonus: float=POWER.irrigation_bonus(plot.pos,furniture.pieces,dt)
		var remaining: float=maxf(0.0,float(CROPS[plot.kind].grow)-(world.rules.time-float(plot.planted)))
		plot.planted=float(plot.planted)-minf(bonus,remaining)
	furniture.tick_power(dt)
	tick_electric_fences(dt)
	trap_clock+=dt
	if trap_clock>=0.15:
		trap_clock=0.0
		check_traps()
	var consumption: float=1.0-0.1*world.rules.skill_rank("local","survival")
	hunger=maxf(0.0,hunger-dt*0.045*consumption)
	thirst=maxf(0.0,thirst-dt*0.075*consumption)
	damage_clock+=dt
	if damage_clock>=3.0:
		damage_clock=0.0
		for plot in plots: update_plot(plot)
		if hunger<=0.0 or thirst<=0.0: world.hurt_player(3,"",false)
		else:
			for node in camps:
				if is_instance_valid(node) and node.position.distance_to(world.player.position)<3.0:
					var p: Dictionary=world.rules.living("local")
					if not p.is_empty(): p.hp=mini(world.rules.max_health("local"),int(p.hp)+1)
					break
		# One warning and a nearby group per night, only if the player has built a base.
		var night := floori((world.rules.time+240.0)/720.0)
		var hour: float=world.DAY_CYCLE.hour_at(world.rules.time)
		if hour>=19.0 and night!=last_night and world.mobs.size()<18 and not world.build_pieces.is_empty():
			var target: Node3D
			var best := 35.0
			for piece in world.build_pieces:
				if not is_instance_valid(piece) or piece.is_queued_for_deletion() or piece.level>0 or piece.kind in [1,2,3,4] or ((piece.kind==6 or world.BUILD.is_door(piece.kind)) and piece.gate_open and not piece.door_moving): continue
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
	for path in [SAVE,BACKUP]:
		var f := FileAccess.open(path,FileAccess.READ)
		if f==null: continue
		var raw: Variant=f.get_var(false)
		if raw is Dictionary and int(raw.get("version",0)) in [9,10,11,12,13,14,15,16,17,18,19,20,21] and raw.has("seed") and raw.has("player"): return raw
	return {}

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
		if is_instance_valid(car): cars.append([car.position,car.rotation.y,car.get_meta("car_index",0),car.get_meta("fuel",40.0),car.get_meta("cargo",{}).duplicate(true)])
	var ores: Array=[]
	for ore in world.deposits:
		if is_instance_valid(ore): ores.append([ore.position,str(ore.get_meta("mineral_kind","ore"))])
	var loot: Array=[]
	for crate in world.loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion(): loot.append([crate.position,crate.get_meta("loot"),crate.get_meta("expiry"),crate.get_meta("supply"),crate.get_meta("site_id",-1),crate.get_meta(EVENTS.META,-1)])
	var at: Vector3=world.player.position
	if is_instance_valid(world.player.car):
		# Restore on foot at a safe clearing instead of inside the parked car.
		at=world.spawn
	var trap_records: Array=[]
	for trap in traps: trap_records.append([trap.pos,trap.armed])
	var record := {"version":21,"resource_layout":world.resource_layout,"exploration_events":exploration_events.record(world),"objectives":objectives.record(),"vehicles_019":true,"minerals_011":true,"minerals_013":true,"resource_remaining":world.resource_remaining.duplicate(true),"dormant_resources":world.dormant_resources.duplicate(true),"planted_trees":world.planted_trees.duplicate(true),"saplings":sapling_count(),"forage_cells":forage_cells,"furniture":furniture.record(),"homestead":homestead.record(),"selected_crop":selected_crop,"extra_seeds":{"carrot":seed_count("carrot"),"tomato":seed_count("tomato")},"extra_crops":{"carrot":crop_count("carrot"),"tomato":crop_count("tomato")},"traps":trap_records,"recovered_sites":recovered_sites,"exploration_layout":exploration_layout,"seed":world.map_seed,"time":world.rules.time,"player":world.rules.players["local"].duplicate(true),"at":at,"yaw":world.player.rotation.y,"pieces":pieces,"plots":crop_records,"camps":camp_records,"cars":cars,"ores":ores,"loot":loot,"seeds":seed_count("greens"),"crops":crop_count("greens"),"hunger":hunger,"thirst":thirst,"harvested":harvested,"last_night":last_night}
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
	objectives.restore(record.get("objectives",{}))
	world.rules.time=float(record.time)
	exploration_events.restore_state(record.get("exploration_events",{}),world.rules.time)
	world.rules.players["local"]=record.player
	var restored_player: Dictionary=world.rules.players["local"]
	if not restored_player.get("mag_upgrades",[]) is Array: restored_player.mag_upgrades=[]
	else: restored_player.mag_upgrades=restored_player.get("mag_upgrades",[])
	world.rules.ensure_tools("local")
	world.rules.gain(restored_player,0,0)
	for key in ["raw_iron","coal","steel","raw_copper","copper","fuel","tool_wear","armor_tier","armor_wear"]: world.rules.players["local"][key]=int(record.player.get(key,0))
	world.player.position=record.at
	world.player.rotation.y=float(record.yaw)
	seeds=int(record.seeds)
	crops=int(record.crops)
	hunger=float(record.hunger)
	thirst=float(record.thirst)
	harvested=int(record.harvested)
	last_night=int(record.get("last_night",-1))
	recovered_sites.assign(record.get("recovered_sites",[]))
	BLUEPRINTS.migrate(world.rules.players["local"],recovered_sites,settlement.sites.size())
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
	forage_cells=record.get("forage_cells",{})
	for at in record.ores:
		if at is Vector3: world.spawn_iron(at)
		elif at is Array and at.size()==2: world.spawn_iron(at[0],str(at[1]))
	saplings=clampi(int(record.get("saplings",0)),0,REGROWTH.MAX_SAPLINGS)
	world.restore_resources(record.get("resource_remaining",{}),record.get("dormant_resources",{}),record.get("planted_trees",{}))
	for item in record.cars:
		var car: Node3D=world.spawn_car(item[0],int(item[2]))
		car.rotation.y=float(item[1])
		if item.size()>3: car.set_meta("fuel",clampf(float(item[3]),0.0,100.0))
		if item.size()>4 and item[4] is Dictionary: car.set_meta("cargo",FURNITURE.clean_stock(item[4]))
		world.update_vehicle_suspension(car,0.0,true)
	for item in record.loot:
		var items: Dictionary=item[1].duplicate(true)
		if not record.get("vehicles_019",false) and bool(item[3]): items.fuel=2
		var crate: Node3D=world.spawn_loot_crate(item[0],items,float(item[2]),bool(item[3]))
		if item.size()>4 and int(item[4])>=0: crate.set_meta("site_id",int(item[4]))
		if item.size()>5 and int(item[5]) in exploration_events.activated: exploration_events.mark_crate(crate,int(item[5]))
	if not record.get("minerals_011",false): world.spawn_coal_deposits()
	if not record.get("minerals_013",false): world.spawn_copper_deposits()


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
