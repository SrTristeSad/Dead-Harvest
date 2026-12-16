extends VBoxContainer
## Visual catalogue, selected recipe details, one authoritative craft callback.
const FREE_GRID=preload("res://game/free_craft.gd")
var free_grid: FREE_GRID
const RULES = preload("res://game/rules.gd")
const FURNITURE = preload("res://game/furniture.gd")
const CARRY = preload("res://game/carry_slots.gd")
const RECIPE_PARTS = preload("res://game/recipe_parts.gd")
const TOOL_PARTS = preload("res://game/tool_parts.gd")
const WORKBENCH_TIMING = preload("res://game/workbench_timing.gd")
const PORTABLE_LIGHT = preload("res://game/portable_light.gd")
const MEDICAL = preload("res://game/medical.gd")
const WATER_NETWORK = preload("res://game/water_network.gd")
const LABELS := {"gear":"Engrenagem","plate":"Placa de ferro","wire":"Fio elétrico","furniture_pump":"Bomba de água","furniture_shower":"Chuveiro","furniture_switch":"Interruptor","furniture_floodlight":"Refletor","water":"Água não tratada","clean_water":"Água potável","wood":"Madeira","stone":"Pedra","iron":"Ferro","steel":"Aço","copper":"Cobre","greens":"Hortaliças","carrot":"Cenoura","tomato":"Tomate","fish":"Peixe","eggs":"Ovos","raw_meat":"Carne crua","hide":"Couro cru","milk":"Leite cru","part_handle":"Cabo simples","part_handle_reinforced":"Cabo reforçado","part_axe_wood":"Lâmina de madeira","part_pick_wood":"Cabeça de madeira","part_axe_stone":"Lâmina de pedra","part_pick_stone":"Cabeça de pedra","part_handle_heavy":"Cabo robusto","part_axe_iron":"Lâmina de ferro","part_pick_iron":"Cabeça de ferro","part_axe_steel":"Lâmina de aço","part_pick_steel":"Cabeça de aço","part_plank":"Tábua","cloth":"Tecido","bandage":"Curativo","medkit":"Kit médico"}
const CATEGORIES := [["base","Base e mochila"],["tools","Ferramentas"],["weapons","Armas"],["armor","Proteção"],["food","Alimentação e saúde"],["parts","Componentes"]]
var survival
var recipes: Array[Dictionary]=[]
var category: String="base"
var selected: String=""
var tabs: HBoxContainer
var grid: GridContainer
var cards: Dictionary={}
var title_label: Label
var detail: Label
var status: Label
var component_grid: GridContainer
var component_labels: Array[Label]=[]
var component_icons: Array[TextureRect]=[]
var component_tiles: Array[PanelContainer]=[]
var picture: TextureRect
const ITEM_PREVIEW = preload("res://game/craft_item_preview.gd")
var item_preview: ITEM_PREVIEW
var quantity: SpinBox
var quantity_row: HBoxContainer
var action: Button
var assembly_progress: ProgressBar
var pending_recipe: String=""
var pending_units: int=1
var assembly_elapsed: float=0.0
var assembly_duration: float=1.0

static func row(id: String,title: String,icon: String,group: String,cost: Dictionary={},bench: bool=false) -> Dictionary:
	return {"id":id,"title":title,"icon":icon,"group":group,"cost":cost,"bench":bench}

static func catalogue() -> Array[Dictionary]:
	var result: Array[Dictionary]=[
		row("place_recycler","Recicladora","bench","base",FURNITURE.recipe_cost("recycler")),
		row("place_bench","Bancada","bench","base",FURNITURE.recipe_cost("bench")),
		row("place_chest","Baú","chest","base",FURNITURE.recipe_cost("chest")),
		row("backpack","Mochila","backpack","base"),
		row("backpack_hide","Mochila de couro","backpack","base"),
		row("place_bed","Cama","bed","base",FURNITURE.recipe_cost("bed")),
		row("place_furnace","Fornalha","furnace","base",FURNITURE.recipe_cost("furnace")),
		row("place_generator","Gerador","fuel","base",FURNITURE.recipe_cost("generator")),
		row("place_lamp","Luminária","light","base",FURNITURE.recipe_cost("lamp")),
		row("place_torch","Tocha de chão","light","base",FURNITURE.recipe_cost("torch")),
		row(PORTABLE_LIGHT.ID,"Lanterna de mão","light","tools",PORTABLE_LIGHT.COST,true),
		row("bandage","Curativo","bandage","food",MEDICAL.BANDAGE_COST),
		row("cook_water","Ferver água","water","food",{"water":1}),
		row("medkit","Kit médico","medkit","food",MEDICAL.MEDKIT_COST,true),
		row("place_sprinkler","Irrigador","water","base",FURNITURE.recipe_cost("sprinkler")),
		row("place_trough_feed","Cocho","farm","base",FURNITURE.recipe_cost("trough_feed")),
		row("place_trough_water","Bebedouro","water","base",FURNITURE.recipe_cost("trough_water")),
		row("place_rain_collector","Coletor de chuva","rain_collector","base",FURNITURE.recipe_cost("rain_collector")),
		row("place_water_station","Estação de tratamento","water_station","base",FURNITURE.recipe_cost("water_station")),
		row("place_water_tank","Reservatório de água","water_tank","base",FURNITURE.recipe_cost("water_tank")),
		row("pipe_kit","Kit de tubulação","pipe_kit","base",WATER_NETWORK.KIT_COST)
	]
	for kind in FURNITURE.UTILITY_COSTS:
		var icon: String="water" if kind in ["pump","shower"] else "light"
		result.append(row("place_"+kind,FURNITURE.LABELS["furniture_"+kind],icon,"base",FURNITURE.recipe_cost(kind)))
	for kind in FURNITURE.DECOR_COSTS:
		result.append(row("place_"+str(kind),str(FURNITURE.LABELS["furniture_"+kind]),"furniture_"+str(kind),"base",FURNITURE.recipe_cost(kind)))
	for key in RULES.GEAR:
		var r: Dictionary=RULES.GEAR[key]
		var costs: Dictionary={}
		for material in ["wood","stone","iron","steel"]:
			if int(r.get(material,0))>0: costs[material]=int(r[material])
		var tool: bool=r.has("kind")
		result.append(row("gear_"+str(key),str(r.name),("axe" if r.get("kind","")=="axe" else "tool") if tool else "weapon","tools" if tool else "weapons",costs,bool(r.bench)))
	for key in TOOL_PARTS.PARTS:
		var info: Dictionary=TOOL_PARTS.PARTS[key]
		result.append(row(str(key),str(info.name),str(info.icon),"parts",info.cost,bool(info.get("bench",false))))
	for key in TOOL_PARTS.ASSEMBLY:
		var info: Dictionary=RULES.GEAR[key]
		result.append(row("assemble_"+str(key),"Montar "+str(info.name).to_lower(),"axe" if info.kind=="axe" else "tool","parts",TOOL_PARTS.ASSEMBLY[key],bool(info.bench)))
	for kind in TOOL_PARTS.FURNITURE_ASSEMBLY:
		var title: String=str(FURNITURE.LABELS["furniture_"+kind]).to_lower()
		var icon: String=str({"bench":"bench","chest":"chest","bed":"bed","trough_feed":"farm","trough_water":"water"}.get(kind,"furniture_"+str(kind)))
		result.append(row("assemble_furniture_"+str(kind),"Montar "+title,icon,"parts",TOOL_PARTS.FURNITURE_ASSEMBLY[kind]))
	for tier in range(CARRY.RODS.PROFILES.size()):
		var rod: Dictionary=CARRY.RODS.profile(tier)
		result.append(row(str(rod.id),str(rod.name),"rod","tools",rod.cost,bool(rod.bench)))
	result.append(row("ammo","Munição +%d" % RULES.SURVIVAL_AMMO_BATCH,"ammo","weapons",{"iron":RULES.SURVIVAL_AMMO_COST},true))
	for key in RULES.MAG_UPGRADES:
		result.append(row("mag_"+str(key),"Carregador: "+str(RULES.GEAR[key].name),"ammo","weapons",{"iron":RULES.MAG_UPGRADES[key].iron},true))
	for key in RULES.ARMOR_RECIPES:
		var r: Dictionary=RULES.ARMOR_RECIPES[key]
		var cost: Dictionary={}
		for k in ["wood","iron","steel"]:
			if int(r.get(k,0))>0: cost[k]=int(r[k])
		result.append(row(str(key),"Colete improvisado" if key=="iron_armor" else "Colete balístico","vest_improvised" if key=="iron_armor" else "vest_ballistic","armor",cost,true))
	result.append(row("repair_tool","Reparar ferramenta","tool","tools",{},true))
	result.append(row("repair_armor","Reparar colete","armor","armor",{},true))
	for item in [["greens","Hortaliças",2],["carrot","Cenoura",2],["tomato","Tomate",2],["fish","Peixe",1],["eggs","Ovo",1],["raw_meat","carne",1],["milk","leite",1]]:
		var id: String="cook_egg" if item[0]=="eggs" else "cook_"+str(item[0])
		var cost: Dictionary={}
		cost[item[0]]=item[2]
		result.append(row(id,"Cozinhar "+str(item[1]),"fish" if item[0]=="fish" else "eat","food",cost))
	return result

func recipe(id: String) -> Dictionary:
	for item in recipes:
		if item.id==id: return item
	return {}

func texture_for(key: String) -> Texture2D:
	return load("res://assets/ui/%s.svg" % key) as Texture2D

func label_for(parent: Control,value: String,size: int=16) -> Label:
	var label := Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",size)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func setup(controller) -> void:
	survival=controller
	recipes=catalogue()
	add_theme_constant_override("separation",10)
	tabs=HBoxContainer.new()
	add_child(tabs)
	for item in CATEGORIES:
		var tab := Button.new()
		tab.text=item[1]
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.toggle_mode=true
		tab.pressed.connect(select_category.bind(str(item[0])))
		tabs.add_child(tab)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",18)
	add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(480,330)
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	grid=GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	scroll.add_child(grid)
	var panel := VBoxContainer.new()
	panel.custom_minimum_size=Vector2(340,330)
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation",9)
	columns.add_child(panel)
	picture=TextureRect.new()
	picture.custom_minimum_size=Vector2(48,48)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(picture)
	item_preview=ITEM_PREVIEW.new()
	panel.add_child(item_preview)
	item_preview.setup()
	title_label=label_for(panel,"",21)
	component_grid=GridContainer.new()
	component_grid.columns=2
	component_grid.add_theme_constant_override("h_separation",4)
	component_grid.add_theme_constant_override("v_separation",4)
	panel.add_child(component_grid)
	for i in range(4):
		var tile := PanelContainer.new()
		tile.custom_minimum_size=Vector2(154,66)
		tile.add_theme_stylebox_override("panel",preload("res://game/ui_identity.gd").panel_style(Color("202a24"),Color("515d4f"),4.0))
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		component_grid.add_child(tile)
		component_tiles.append(tile)
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation",2)
		row_box.alignment=BoxContainer.ALIGNMENT_CENTER
		tile.add_child(row_box)
		var icon := TextureRect.new()
		icon.custom_minimum_size=Vector2(20,20)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row_box.add_child(icon)
		component_icons.append(icon)
		var component_label: Label=label_for(row_box,"",13)
		component_label.autowrap_mode=TextServer.AUTOWRAP_OFF
		component_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		component_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		component_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		component_labels.append(component_label)
	detail=label_for(panel,"",14)
	status=label_for(panel,"",16)
	status.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	quantity_row=HBoxContainer.new()
	panel.add_child(quantity_row)
	label_for(quantity_row,"Quantidade")
	quantity=SpinBox.new()
	quantity.min_value=1
	quantity.max_value=100
	quantity.step=1
	quantity.value=1
	quantity.value_changed.connect(func(_value: float): refresh())
	quantity_row.add_child(quantity)
	action=Button.new()
	action.custom_minimum_size=Vector2(0,43)
	action.pressed.connect(execute_selected)
	panel.add_child(action)
	assembly_progress=ProgressBar.new()
	assembly_progress.min_value=0.0
	assembly_progress.max_value=1.0
	assembly_progress.step=0.001
	assembly_progress.custom_minimum_size.y=14
	assembly_progress.show_percentage=false
	panel.add_child(assembly_progress)
	assembly_progress.hide()
	set_process(false)
	select_category("base")
	free_grid=FREE_GRID.new()
	add_child(free_grid)
	free_grid.setup(self,false)

func select_category(value: String) -> void:
	cancel_assembly()
	category=value
	for i in range(CATEGORIES.size()): tabs.get_child(i).set_pressed_no_signal(CATEGORIES[i][0]==category)
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	cards.clear()
	selected=""
	for item in recipes:
		if item.group!=category: continue
		var button := Button.new()
		button.custom_minimum_size=Vector2(112,82)
		button.text=item.title
		button.icon=texture_for(str(item.icon))
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",32)
		button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		button.toggle_mode=true
		button.pressed.connect(select_recipe.bind(str(item.id)))
		grid.add_child(button)
		cards[item.id]=button
		if selected.is_empty(): selected=item.id
	select_recipe(selected)

func select_recipe(id: String) -> void:
	if not cards.has(id): return
	if not pending_recipe.is_empty():
		if id==selected: return
		cancel_assembly()
	selected=id
	quantity.set_value_no_signal(1)
	for key in cards: cards[key].set_pressed_no_signal(key==selected)
	refresh()

func costs_for(item: Dictionary,p: Dictionary) -> Dictionary:
	var id: String=item.id
	if id in ["backpack","backpack_hide"]: return CARRY.next_pack_recipe(p,id=="backpack_hide")
	if id=="repair_tool":
		var tool: Dictionary=survival.world.rules.active_tool("local")
		var tier: int=int(tool.get("tier",0))
		if tier>0 and int(tool.get("wear",0))>0:
			var cost: int=maxi(1,ceili(float(tool.wear)*float([0,4,6,4][tier])/float(RULES.TOOL_LIFE[tier])))
			var result: Dictionary={}
			result[["wood","stone","iron","steel"][tier]]=survival.world.rules.repair_discount("local",cost)
			return result
	if id=="repair_armor":
		var tier: int=survival.world.rules.armor_tier("local")
		if tier>0 and int(p.get("armor_wear",0))>0:
			var cost: int=maxi(1,ceili(float(p.armor_wear)*float(8 if tier==1 else 6)/float(RULES.ARMOR_LIFE[tier])))
			var result: Dictionary={}
			result["iron" if tier==1 else "steel"]=survival.world.rules.repair_discount("local",cost)
			return result
	return item.cost

func recipe_error(item: Dictionary,p: Dictionary) -> String:
	var id: String=item.id
	var rules=survival.world.rules
	if p.is_empty(): return "Jogador indisponível."
	if id=="ammo": return rules.survival_ammo_error("local",survival.bench_access(),true)
	if TOOL_PARTS.PARTS.has(id): return rules.component_error("local",id,survival.bench_access())
	if id.begins_with("place_"):
		for key in item.cost:
			if int(p.get(key,0))<int(item.cost[key]): return "Materiais insuficientes."
		return ""
	if id in ["backpack","backpack_hide"] and CARRY.next_pack_recipe(p,id=="backpack_hide").is_empty(): return "Mochila no nível máximo."
	var owned: bool=id.begins_with("gear_") and id.trim_prefix("gear_") in p.get("owned_weapons",[])
	if owned: return ""
	if bool(item.bench) and not survival.bench_access(): return "Requer bancada de trabalho."
	if id.begins_with("gear_") or (id.begins_with("assemble_") and not id.begins_with("assemble_furniture_")):
		var key: String=id.trim_prefix("gear_").trim_prefix("assemble_")
		var r: Dictionary=RULES.GEAR[key]
		if not RULES.BLUEPRINTS.known(p,key): return "Projeto desconhecido: explore o mundo."
		if rules.tool_tier("local")<int(r.tier): return "Requer ferramenta de grau %d." % (int(r.tier)+1)
	if id.begins_with("mag_"):
		var key: String=id.trim_prefix("mag_")
		if key not in p.get("owned_weapons",[]): return "Fabrique a arma primeiro."
		if rules.magazine_upgraded("local",key): return "Melhoria já instalada."
	if RULES.ARMOR_RECIPES.has(id):
		var r: Dictionary=RULES.ARMOR_RECIPES[id]
		if rules.owns_armor("local",int(r.tier)): return "Colete já fabricado."
		if not RULES.BLUEPRINTS.known(p,id): return "Projeto desconhecido: explore o mundo."
		if rules.tool_tier("local")<int(r.tool): return "Requer ferramenta de grau %d." % (int(r.tool)+1)
	var cost: Dictionary=costs_for(item,p)
	if id.begins_with("repair_") and cost.is_empty(): return "Não precisa de reparo."
	if id.begins_with("cook_") and not survival.homestead.near_camp(): return "Cozinhe perto de uma fogueira."
	for key in cost:
		if int(p.get(key,0))<int(cost[key]): return "Materiais insuficientes."
	return ""

func refresh() -> void:
	if is_instance_valid(free_grid) and free_grid.visible:
		free_grid.refresh()
		return
	if not is_instance_valid(action) or not pending_recipe.is_empty(): return
	var item: Dictionary=recipe(selected)
	var p: Dictionary=survival.world.rules.living("local")
	if item.is_empty() or p.is_empty():
		action.disabled=true
		return
	for key in cards:
		var error: String=recipe_error(recipe(key),p)
		cards[key].modulate=Color.WHITE if error.is_empty() else Color(0.68,0.71,0.74)
		cards[key].tooltip_text=error
	title_label.text=item.title
	picture.texture=texture_for(str(item.icon))
	item_preview.show_recipe(survival.world,item,p)
	picture.visible=not item_preview.visible
	var lines := PackedStringArray()
	var cost: Dictionary=costs_for(item,p)
	var gear_key: String=selected.trim_prefix("gear_")
	var is_tool: bool=selected.begins_with("gear_") and RULES.GEAR.has(gear_key) and RULES.GEAR[gear_key].has("kind")
	var batchable: bool=is_tool or TOOL_PARTS.PARTS.has(selected)
	var units: int=int(quantity.value) if batchable else 1
	var total: Dictionary={}
	for key in cost:
		total[key]=int(cost[key])*units
		lines.append("%s: %d / %d" % [LABELS.get(key,key),int(p.get(key,0)),int(total[key])])
	refresh_components(item,cost,p,units)
	if cost.is_empty(): lines.append("Sem materiais adicionais.")
	if item.bench: lines.append("Estação: bancada")
	if selected.begins_with("place_") or selected.begins_with("assemble_furniture_"): lines.append("Fabrica um móvel transportável. Selecione e use botão direito para instalar.")
	if selected=="place_torch": lines.append("Luz sem gerador. Cada madeira abastece por 120 segundos de jogo.")
	if selected==PORTABLE_LIGHT.ID: lines.append("Equipe na mão e pressione L. Feixe concentrado de 36 m.")
	if selected=="place_sprinkler": lines.append("Exige energia e água. Uma porção irriga por 20 s. Conecte um kit de tubulação.")
	if selected=="pipe_kit": lines.append("Equipe. Clique na origem e depois no destino, até 6 m. Ctrl + botão direito no destino controla a válvula.")
	if selected=="place_furnace": lines.append("Funde até 12 sucatas de um metal com 2 madeiras. Separe vidro, tecido e peças no mesmo painel.")
	if selected=="place_pump": lines.append("Instale na margem a até 6 m da água. Conecte energia e canos no menu B.")
	if selected=="place_shower": lines.append("Um banho consome 3 águas e restaura a higiene. Abasteça à mão ou por tubulação.")
	if selected in ["place_switch","place_floodlight","place_lamp"]: lines.append("B → Fios liga o gerador aos aparelhos, diretamente ou por interruptor.")
	if selected=="place_recycler": lines.append("Molda barras, engrenagens, placas e fios. Instale a até 5 m de uma fornalha.")
	if selected=="place_water_tank": lines.append("Armazena 72 porções de água bruta. Recebe do coletor e abastece outras máquinas.")
	if selected=="place_water_station": lines.append("Filtra e ferve 4 porções em 16 s. Usa 1 carvão, 1 tecido e 1 madeira por lote. Reserva: 24 porções.")
	if selected=="place_rain_collector": lines.append("Armazena 36 porções de água não tratada. Instale ao ar livre para captar chuva.")
	if selected=="cook_water": lines.append("Transforma 1 porção de água não tratada em água potável para transportar.")
	if selected=="medkit": lines.append("Recupera até 45 de vida e interrompe o sangramento em 3 s. Equipe e use botão direito.")
	if selected=="bandage": lines.append("Recupera até 18 de vida e reduz 1 grau de sangramento em 1,8 s. Equipe e use botão direito.")
	if selected in ["backpack","backpack_hide"]: lines.append("Amplia o inventário físico.")
	if selected.begins_with("cook_"): lines.append("Estação: fogueira")
	if TOOL_PARTS.PARTS.has(selected): lines.append("Componente físico: pode ser guardado, largado e usado na montagem.")
	if selected.begins_with("assemble_"): lines.append("Montagem por peças prontas; não consome matéria-prima novamente.")
	quantity_row.visible=batchable
	if quantity_row.visible: lines.append("Total de %d unidade(s). Excedente no chão." % units)
	detail.text="MATERIAIS (possui / precisa)\n"+"\n".join(lines)
	var error: String=recipe_error(item,p)
	var shortfall: Dictionary=RECIPE_PARTS.missing(total,p)
	status.text="Disponível" if error.is_empty() else error
	if not shortfall.is_empty():
		var missing_lines := PackedStringArray()
		for key in shortfall: missing_lines.append("%d %s" % [shortfall[key],LABELS.get(key,key)])
		status.text+="\nFalta para o total: "+" + ".join(missing_lines)
		if error.is_empty() and units>1: status.text+="\nSerá fabricado apenas o que os materiais permitirem."
	status.modulate=Color("9fd6a6") if error.is_empty() else Color("e4a18c")
	action.disabled=not error.is_empty()
	action.text="Montar" if selected.begins_with("assemble_") else ("Fabricar móvel" if selected.begins_with("place_") else ("Equipar" if selected.begins_with("gear_") and gear_key in p.get("owned_weapons",[]) else ("Melhorar mochila" if selected in ["backpack","backpack_hide"] else ("Reparar" if selected.begins_with("repair_") else "Fabricar"))))

func refresh_components(item: Dictionary,cost: Dictionary,p: Dictionary,units: int) -> void:
	var cells: Array[Dictionary]=RECIPE_PARTS.layout(str(item.id),cost)
	var available: Dictionary=p.duplicate()
	for i in range(cells.size()):
		var cell: Dictionary=cells[i]
		component_tiles[i].modulate=Color(0.55,0.59,0.56) if cell.is_empty() else Color.WHITE
		if cell.is_empty():
			component_icons[i].texture=null
			component_labels[i].text="—"
			continue
		var kind: String=cell.kind
		var need: int=int(cell.amount)*units
		var have: int=mini(need,maxi(0,int(available.get(kind,0))))
		available[kind]=int(available.get(kind,0))-have
		var icon_key: String=kind if ResourceLoader.exists("res://assets/ui/%s.svg" % kind) else "tool"
		component_icons[i].texture=texture_for(icon_key)
		component_labels[i].text="%s\n%s %d/%d" % [cell.purpose,LABELS.get(kind,kind),have,need]
		component_labels[i].modulate=Color("b9dfa9") if have>=need else Color("e5a592")

func execute_selected() -> void:
	if not pending_recipe.is_empty():
		cancel_assembly()
		refresh()
		return
	if selected.is_empty(): return
	refresh()
	if action.disabled: return
	var item: Dictionary=recipe(selected)
	var p: Dictionary=survival.world.rules.living("local")
	var cost: Dictionary=costs_for(item,p)
	# No artificial wait for equipping, basic inventory crafting, or recipes
	# without an item model. Only the physical workbench uses the animation.
	var gear_key: String=selected.trim_prefix("gear_")
	var owned: bool=selected.begins_with("gear_") and gear_key in p.get("owned_weapons",[])
	if not owned and survival.bench_access() and item_preview.begin_assembly(selected,cost):
		pending_recipe=selected
		pending_units=int(quantity.value) if quantity_row.visible else 1
		assembly_elapsed=0.0
		assembly_duration=WORKBENCH_TIMING.duration(cost,pending_units)
		quantity.editable=false
		assembly_progress.value=0.0
		assembly_progress.show()
		status.text="Preparando componentes..."
		survival.workbench_sound("craft_prepare")
		action.text="Cancelar montagem"
		action.disabled=false
		set_process(true)
		return
	survival.trade(selected)

func cancel_assembly() -> void:
	if pending_recipe.is_empty(): return
	pending_recipe=""
	pending_units=1
	assembly_elapsed=0.0
	set_process(false)
	if is_instance_valid(item_preview): item_preview.end_assembly()
	if is_instance_valid(assembly_progress): assembly_progress.hide()
	if is_instance_valid(quantity): quantity.editable=true

func _process(delta: float) -> void:
	if pending_recipe.is_empty(): return
	# Closing the menu, leaving range, or dying cancels before any payment.
	if not is_instance_valid(survival) or survival.craft_panel!=self or not survival.bench_access():
		cancel_assembly()
		refresh()
		return
	var before: float=assembly_elapsed/assembly_duration
	assembly_elapsed=minf(assembly_duration,assembly_elapsed+maxf(0.0,delta))
	var progress: float=assembly_elapsed/assembly_duration
	if progress<1.0 and WORKBENCH_TIMING.contact_crossed(before,progress):
		var cost: Dictionary=costs_for(recipe(pending_recipe),survival.world.rules.living("local"))
		survival.workbench_sound(preload("res://game/structure_audio.gd").craft_contact(cost))
	assembly_progress.value=progress
	item_preview.update_assembly(progress)
	status.text="Preparando componentes..." if progress<0.25 else ("Montando..." if progress<WORKBENCH_TIMING.RESULT_AT else "Finalizando...")
	if progress<1.0: return
	var id: String=pending_recipe
	var units: int=pending_units
	# Revalidate current resources and station at completion. The existing
	# transaction handles full inventory and rollback if dropping is blocked.
	var item: Dictionary=recipe(id)
	var p: Dictionary=survival.world.rules.living("local")
	var error: String=recipe_error(item,p)
	cancel_assembly()
	if not error.is_empty():
		refresh()
		if is_instance_valid(survival.trade_feedback): survival.trade_feedback.text=error
		return
	survival.trade(id,units)
