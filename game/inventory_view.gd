extends CanvasLayer
## Local presentation only. All amounts come from the match snapshot.
const UI = preload("res://game/ui_identity.gd")
const SURVIVAL_STATUS = preload("res://game/survival_hud.gd")
const RULES = preload("res://game/rules.gd")
const BUILD = preload("res://game/build_layout.gd")
const BUILD_PLACEMENT = preload("res://game/build_placement.gd")
const HOTBAR = preload("res://game/hotbar.gd")
const CARRY = preload("res://game/carry_slots.gd")
const SYNC_CACHE = preload("res://game/carry_sync_cache.gd")
var sync_cache := SYNC_CACHE.new()
var normal_style: StyleBoxFlat
var selected_style: StyleBoxFlat
var compact_normal: StyleBoxFlat
var compact_selected: StyleBoxFlat
var compact_quick: bool=false
const LOOT = preload("res://game/loot.gd")
const SLOT_BUTTON = preload("res://game/carry_slot_button.gd")
const INVENTORY_CRAFT = preload("res://game/inventory_craft.gd")
var craft_host: VBoxContainer
var inventory_craft: INVENTORY_CRAFT
var inventory_scroll: ScrollContainer
const PROTECTION_TEXTURES = [preload("res://assets/ui/armor.svg"),preload("res://assets/ui/vest_improvised.svg"),preload("res://assets/ui/vest_ballistic.svg")]
const VEST_MODEL = preload("res://game/vest_model.gd")
const VISUAL_UPGRADE = preload("res://game/visual_upgrade.gd")
var survivor_parent: HBoxContainer
var survivor_view: SubViewport
var survivor_art: Node3D
var survivor_pack_tier: int=-1
var vest_view: SubViewport
var vest_preview: VEST_MODEL
var vest_preview_key: Vector2i = Vector2i(-1,-1)
var carry_buttons: Array[Button]=[]
var carry_grid: GridContainer
var reserve_title: Label
var selection_label: Label
var totals_panel: VBoxContainer
var build_panel: VBoxContainer
var icon_cache: Dictionary={}
var carry_title: Label
var move_from: int=-1
var carry_signature: String=""
var equipped_slot_key: String=""
const RESOURCE_CARDS := [
	["wood","Madeira","wood"],["stone","Pedra","stone"],["raw_iron","Minério de ferro","stone"],
	["iron","Ferro","metal"],["coal","Carvão","stone"],["steel","Aço","metal"],
	["raw_copper","Minério de cobre","stone"],["copper","Cobre","metal"],["fuel","Combustível","fuel"],
	["food","Refeições","eat"],["ammo","Munição (reserva)","ammo"],["fish","Peixes","fish"],
	["eggs","Ovos","eat"],["greens","Hortaliças","farm"],["carrot","Cenouras","farm"],
	["tomato","Tomates","farm"],["seed_greens","Sementes: hortaliças","forage"],
	["seed_carrot","Sementes: cenouras","forage"],["seed_tomato","Sementes: tomates","forage"],
	["saplings","Mudas de árvores","farm"],["chickens","Galinhas por instalar","eat"],["raw_meat","Carne crua","eat"],["hide","Couro cru","chest"],["milk","Leite cru","eat"],["water","Água não tratada","dirty_water"],["clean_water","Água potável","water"],["furniture_bench","Bancada","bench"],["furniture_chest","Baú","chest"],["furniture_bed","Cama","bed"],["furniture_furnace","Fornalha","furnace"],["furniture_generator","Gerador","fuel"],["furniture_lamp","Luminária","light"],["furniture_sprinkler","Irrigador","water"],["furniture_trough_feed","Cocho","farm"],["furniture_trough_water","Bebedouro","water"],["furniture_rain_collector","Coletor de chuva","rain_collector"],["furniture_water_station","Estação de tratamento","water_station"],["furniture_water_tank","Reservatório de água","water_tank"],["pipe_kit","Kit de tubulação","pipe_kit"],["furniture_table","Mesa","furniture_table"],["furniture_chair","Cadeira","furniture_chair"],["furniture_shelf","Estante","furniture_shelf"],["furniture_sofa","Sofá","furniture_sofa"],["furniture_torch","Tocha de chão","light"],["part_handle","Cabo simples","tool"],["part_handle_reinforced","Cabo reforçado","tool"],["part_axe_wood","Lâmina de madeira","axe"],["part_pick_wood","Cabeça de madeira","tool"],["part_axe_stone","Lâmina de pedra","axe"],["part_pick_stone","Cabeça de pedra","tool"],["part_handle_heavy","Cabo robusto","tool"],["part_axe_iron","Lâmina de ferro","axe"],["part_pick_iron","Cabeça de ferro","tool"],["part_axe_steel","Lâmina de aço","axe"],["part_pick_steel","Cabeça de aço","tool"],["part_plank","Tábua","wood"],["hand_lantern","Lanterna de mão","light"],["cloth","Tecido","cloth"],["bandage","Curativo","bandage"],["medkit","Kit médico","medkit"]]
const ACTION_ICONS := {"empty":"chest","axe":"axe","tool":"tool","weapon":"weapon","build":"build","eat":"eat","farm":"farm","fish":"fish","forage":"forage","light":"light","craft_menu":"tool","bench":"tool","drink":"water","trap":"build","camp":"camp","replant":"farm","reload":"ammo","chicken":"eat","chest":"chest","furnace":"camp"}
var layout: Array[String]=[]
var quick_titles: Array[Label]=[]
var quick_icons: Array[TextureRect]=[]
var resource_cards: Dictionary={}
var layout_note: Label
var tool_list: VBoxContainer
var journal_label: Label
const WEAPON_NAMES := {"pistol":"Pistola","rifle":"Rifle","heavy":"Pesada","legendary":"Lendária"}
var world
var opened := false
var panel: ColorRect
var quick: HBoxContainer
var slots: Array[PanelContainer] = []
var quick_values: Array[Label] = []
var details: Dictionary = {}
var buttons: Dictionary = {}
var piece_buttons: Array[Button] = []
var last_view: Dictionary = {}
var hint: Label

static func view(state: Dictionary, perks: Array, normal_weapon: String, tool: bool, building: bool, kind: int, driving: bool) -> Dictionary:
	var weapon := str(state.get("weapon","pistol"))
	var base: Dictionary=RULES.WEAPONS.get(normal_weapon,RULES.WEAPONS.pistol)
	var active: Dictionary=RULES.WEAPONS.get(weapon,RULES.WEAPONS.pistol)
	var cost := maxi(1,int(base.cost)-(2 if "recycler" in perks else 0))
	var batch := int(base.batch)+(8 if "supplier" in perks else 0)
	var survival: bool=bool(state.get("survival_mode",false))
	if survival:
		cost=RULES.SURVIVAL_AMMO_COST
		batch=RULES.SURVIVAL_AMMO_BATCH
	var heal := 25+(10 if "medic" in perks else 0)+(15 if "field_medic" in perks else 0)
	var ammo := int(state.get("ammo",0))
	var clip := int(state.get("clip",0))
	var iron := int(state.get("iron",0))
	var wood := int(state.get("wood",0))
	var food := int(state.get("food",0))
	var hp := int(state.get("hp",0))
	var max_hp := int(state.get("max_hp",100))
	var legend := bool(state.get("legend",false))
	var alive := bool(state.get("alive",false))
	var owned := bool(state.get("gun_owned",true))
	var loading := bool(state.get("reloading",false))
	return {"weapon":WEAPON_NAMES.get(weapon,weapon) if owned else "Sem arma", "owned":owned,"stone":int(state.get("stone",0)),"raw_iron":int(state.get("raw_iron",0)),"coal":int(state.get("coal",0)),"steel":int(state.get("steel",0)),"raw_copper":int(state.get("raw_copper",0)),"copper":int(state.get("copper",0)),"tool_tier":int(state.get("tool_tier",0)),"equipment_status":str(state.get("equipment_status","")),"normal":WEAPON_NAMES.get(normal_weapon,normal_weapon),"legend":legend,"legend_left":int(state.get("legend_left",0)),"ammo":ammo,"clip":clip,"capacity":int(state.get("capacity",active.capacity)),"iron":iron,"wood":wood,"food":food,"hp":hp,"max_hp":max_hp,"cost":cost,"batch":batch,"heal":heal,"loading":loading,"reload_pct":roundi(float(state.get("reload_progress",0.0))*100.0),"selected":-1 if driving else (2 if building else (0 if tool else 1)),"kind":clampi(kind,0,BUILD.NAMES.size()-1),"can_equip":alive and not driving,"can_craft":alive and not survival and owned and iron>=cost,"survival":survival,"can_reload":alive and owned and not loading and clip<int(state.get("capacity",active.capacity)) and (legend or ammo>0),"can_eat":alive and food>0 and hp<max_hp}

func style(selected: bool=false) -> StyleBoxFlat:
	var existing: StyleBoxFlat=selected_style if selected else normal_style
	if is_instance_valid(existing): return existing
	var s := StyleBoxFlat.new()
	s.bg_color=Color("414938") if selected else Color(0.11,0.15,0.12,0.97)
	s.border_color=UI.ACCENT if selected else UI.EDGE
	s.set_border_width_all(2 if selected else 1)
	s.set_corner_radius_all(5)
	s.content_margin_left=10
	s.content_margin_right=10
	s.content_margin_top=5
	s.content_margin_bottom=5
	if selected: selected_style=s
	else: normal_style=s
	return s

func quick_style(selected: bool=false) -> StyleBoxFlat:
	if not compact_quick: return style(selected)
	var existing: StyleBoxFlat=compact_selected if selected else compact_normal
	if is_instance_valid(existing): return existing
	var result: StyleBoxFlat=UI.panel_style(Color(0.05,0.07,0.06,0.66),Color("d8ddd4") if selected else Color(0.65,0.70,0.65,0.48),3.0,3,2 if selected else 1)
	if selected: compact_selected=result
	else: compact_normal=result
	return result

func label(parent: Control, value: String, font_size: int=16) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func item_texture(key: String) -> Texture2D:
	if not icon_cache.has(key):
		icon_cache[key]=load("res://assets/ui/%s.svg" % key) as Texture2D
	return icon_cache[key] as Texture2D

# Only the first two physical spaces are available without a pack. The same
# indices appear in the HUD and in the inventory; never create duplicate slots.
static func is_quick_position(index: int) -> bool:
	return index>=0 and index<CARRY.QUICK

func toggle_section(section: Control, button: Button, heading: String) -> void:
	section.visible=not section.visible
	button.text=("− " if section.visible else "+ ")+heading

func item_icon(key: String) -> String:
	if key.is_empty(): return ""
	if key.begins_with("armor:"): return RULES.PROTECTION.icon(int(key.trim_prefix("armor:")))
	var item: Dictionary=item_for(key)
	if not item.is_empty(): return str({"axe":"axe","pick":"tool","rod":"rod"}.get(item.get("kind",""),"tool"))
	var stack: Dictionary=CARRY.stack(carry_state(),key)
	for card in RESOURCE_CARDS:
		if card[0]==stack.get("kind",""): return str(card[2])
	return "weapon" if key.begins_with("gun:") else ""

func icon_rect(parent: Control, key: String, pixels: int=24) -> TextureRect:
	var t := TextureRect.new()
	t.texture=item_texture(key)
	t.custom_minimum_size=Vector2(pixels,pixels)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func _ready() -> void:
	layer=20
	layout=HOTBAR.normalize(HOTBAR.DEFAULTS)
	compact_quick=bool(world.rules.survival_mode)
	var overlay := Control.new()
	UI.apply(overlay)
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	center.offset_left=-520
	center.offset_right=520
	center.offset_top=-72 if compact_quick else -110
	center.offset_bottom=-16 if compact_quick else -35
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	quick=HBoxContainer.new()
	quick.add_theme_constant_override("separation",5)
	quick.mouse_filter=Control.MOUSE_FILTER_IGNORE
	center.add_child(quick)
	for i in range(layout.size()):
		var card := PanelContainer.new()
		card.custom_minimum_size=Vector2(48,48) if compact_quick else Vector2(84,72)
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel",quick_style())
		quick.add_child(card)
		slots.append(card)
		var stack := VBoxContainer.new()
		stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(stack)
		var top := HBoxContainer.new()
		top.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_child(top)
		top.add_theme_constant_override("separation",2 if compact_quick else 4)
		label(top,str(i+1),11 if compact_quick else 14).modulate=Color("d8ddd4") if compact_quick else Color("f4c76a")
		quick_icons.append(icon_rect(top,"tool",23 if compact_quick else 28))
		var heading := label(stack,"",12)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		quick_titles.append(heading)
		heading.visible=not compact_quick
		var val := label(stack,"",10 if compact_quick else 12)
		val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		val.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		quick_values.append(val)
	panel=ColorRect.new()
	panel.color=UI.OVERLAY
	UI.apply(panel)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	panel.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(900,0)
	frame.add_theme_stylebox_override("panel",UI.panel_style(UI.PANEL,UI.EDGE,14.0,7,1))
	middle.add_child(frame)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",5)
	frame.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := label(header,"INVENTÁRIO  /  FABRICAÇÃO",24)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",UI.ACCENT)
	add_button(header,"basic_craft","Receitas",open_basic_craft)
	buttons.basic_craft.custom_minimum_size=Vector2(130,38)
	buttons.basic_craft.size_flags_horizontal=Control.SIZE_SHRINK_END
	add_button(header,"close","Voltar [E / Esc]",close)
	buttons.close.size_flags_horizontal=Control.SIZE_SHRINK_END
	label(outer,"Arraste ou clique em dois espaços para mover. Selecione um item para usar as ações.",14).modulate=UI.MUTED
	var scroll := ScrollContainer.new()
	inventory_scroll=scroll
	scroll.custom_minimum_size=Vector2(875,520)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",5)
	scroll.add_child(body)
	craft_host=VBoxContainer.new()
	body.add_child(craft_host)
	carry_title=label(body,"BARRA RÁPIDA",18)
	var hands := HBoxContainer.new()
	hands.add_theme_constant_override("separation",4)
	body.add_child(hands)
	selection_label=label(body,"Nenhum item selecionado",14)
	selection_label.modulate=Color("e4c77f")
	selection_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var stack_actions := HBoxContainer.new()
	body.add_child(stack_actions)
	add_button(stack_actions,"split_stack","Dividir pilha",split_selected)
	add_button(stack_actions,"drop_stack","Largar item",drop_selected)
	reserve_title=label(body,"RESERVA DA MOCHILA",14)
	reserve_title.modulate=UI.MUTED
	carry_grid=GridContainer.new()
	carry_grid.columns=8
	carry_grid.add_theme_constant_override("h_separation",4)
	carry_grid.add_theme_constant_override("v_separation",4)
	body.add_child(carry_grid)
	for i in range(CARRY.HANDS+CARRY.MAX_PACK):
		var button=SLOT_BUTTON.new()
		button.inventory=self
		button.slot_index=i
		button.custom_minimum_size=Vector2(101,64)
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width",28)
		button.add_theme_stylebox_override("normal",style())
		button.add_theme_stylebox_override("hover",style(true))
		button.add_theme_stylebox_override("pressed",style(true))
		button.add_theme_font_size_override("font_size",12)
		button.pressed.connect(click_slot.bind(i))
		button.clip_text=true
		if is_quick_position(i): hands.add_child(button)
		else: carry_grid.add_child(button)
		carry_buttons.append(button)
	label(body,"PROTEÇÃO  /  TORSO",16).modulate=UI.MUTED
	var torso := HBoxContainer.new()
	body.add_child(torso)
	survivor_parent=torso
	details.armor_icon=icon_rect(torso,"armor",36)
	make_vest_preview(torso)
	details.armor_slot=label(torso,"Torso vazio",16)
	details.armor_slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_button(torso,"armor_remove","Retirar",select_armor.bind(0))
	var armor_choices := HBoxContainer.new()
	body.add_child(armor_choices)
	add_button(armor_choices,"armor_equip","Vestir item selecionado",equip_selected_armor)
	add_button(body,"backpack","Fabricar mochila: 12 madeira",craft_backpack)
	tool_list=VBoxContainer.new()
	body.add_child(tool_list)
	add_button(body,"totals_toggle","+ Recursos e estado do jogador",func(): toggle_section(totals_panel,buttons.totals_toggle,"Recursos e estado do jogador"))
	totals_panel=VBoxContainer.new()
	body.add_child(totals_panel)
	totals_panel.hide()
	add_button(body,"journal","Diário de sobrevivência — mostrar / ocultar",toggle_journal)
	journal_label=label(body,"",15)
	journal_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	journal_label.hide()
	for category in [["MATERIAIS E COMBUSTÍVEL",0,9],["ALIMENTOS E MUNIÇÃO",9,16],["SEMENTES E CRIAÇÃO",16,21],["CAÇA E PECUÁRIA",21,25],["MÓVEIS FABRICADOS",25,39],["COMPONENTES",39,RESOURCE_CARDS.size()-4],["EQUIPAMENTOS PORTÁTEIS",RESOURCE_CARDS.size()-4,RESOURCE_CARDS.size()-3],["SUPRIMENTOS MÉDICOS",RESOURCE_CARDS.size()-3,RESOURCE_CARDS.size()]]:
		label(totals_panel,str(category[0]),16).modulate=UI.MUTED
		var grid := GridContainer.new()
		grid.columns=5
		grid.add_theme_constant_override("h_separation",6)
		grid.add_theme_constant_override("v_separation",6)
		totals_panel.add_child(grid)
		for index in range(int(category[1]),int(category[2])):
			var item: Array=RESOURCE_CARDS[index]
			var card := PanelContainer.new()
			card.custom_minimum_size=Vector2(160,48)
			card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel",style())
			grid.add_child(card)
			resource_cards[item[0]]=card
			var column := VBoxContainer.new()
			card.add_child(column)
			var item_name := label(column,item[1],12)
			item_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			item_name.modulate=UI.MUTED
			var content := HBoxContainer.new()
			column.add_child(content)
			icon_rect(content,item[2],22)
			details[item[0]]=label(content,"0",19)
	details.hp=label(totals_panel,"Vida",16)
	details.equipment=label(totals_panel,"",15)
	details.equipment.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	details.weapon=label(totals_panel,"Arma",18)
	details.ammo_status=label(totals_panel,"Munição",16)
	var equip := HBoxContainer.new()
	body.add_child(equip)
	add_button(equip,"pick","Equipar última ferramenta",func(): select_equipment(true))
	add_button(equip,"gun","Equipar arma",func(): select_equipment(false))
	var actions := HBoxContainer.new()
	body.add_child(actions)
	add_button(actions,"craft","Fabricar",func(): request("craft"))
	add_button(actions,"reload","Recarregar",func(): request("reload"))
	add_button(actions,"eat","Comer",func(): request("eat"))
	add_button(body,"build_toggle","+ Construção",func(): toggle_section(build_panel,buttons.build_toggle,"Construção"))
	build_panel=VBoxContainer.new()
	body.add_child(build_panel)
	build_panel.hide()
	label(build_panel,"Selecione uma peça para posicionar no terreno",14).modulate=UI.MUTED
	var pieces := GridContainer.new()
	pieces.columns=3
	build_panel.add_child(pieces)
	for i in range(BUILD.NAMES.size()):
		var b := Button.new()
		b.text="%s  |  %s" % [BUILD.NAMES[i],BUILD.cost_text(i)]
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pieces.add_child(b)
		b.pressed.connect(select_piece.bind(i))
		piece_buttons.append(b)
	hint=label(build_panel,"",14)
	layout_note=label(outer,"",13)
	buttons.pick.hide()
	buttons.gun.hide()
	for card in slots: card.hide()
	panel.hide()

func toggle_journal() -> void:
	if not is_instance_valid(world.survival): return
	journal_label.visible=not journal_label.visible
	if journal_label.visible: journal_label.text=world.survival.objective_journal()+"\n"+world.survival.blueprint_status(world.rules.players.get("local",{}))

func owned_tools() -> Array:
	if not is_instance_valid(world): return []
	return world.rules.tool_items("local")

func item_for(action: String) -> Dictionary:
	if not is_instance_valid(world) or not action.begins_with("item:"): return {}
	return world.rules.find_tool("local",int(action.trim_prefix("item:")))

func carry_state() -> Dictionary:
	if not is_instance_valid(world): return {}
	return world.rules.players.get("local",{})

func action_name(action: String) -> String:
	var stack: Dictionary=CARRY.stack(carry_state(),action)
	if not stack.is_empty():
		for item in RESOURCE_CARDS:
			if item[0]==stack.kind: return str(item[1])
	if action.begins_with("item:"):
		var item: Dictionary=item_for(action)
		return RULES.item_name(item) if not item.is_empty() else "Vazio"
	if action.begins_with("armor:"):
		var armor: Dictionary=CARRY.armor_item(carry_state(),action)
		if not armor.is_empty(): return LOOT.describe({"equipment":armor})
	if action.begins_with("gun:"): return str(WEAPON_NAMES.get(action.trim_prefix("gun:"),action))
	return "Vazio"

func slot_key(index: int) -> String:
	var current: Array=carry_state().get("carry_slots",[])
	return str(current[index]) if index>=0 and index<current.size() else ""

func valid_slot(index: int) -> bool:
	return index>=0 and index<carry_state().get("carry_slots",[]).size()

func move_slot(a: int,b: int) -> void:
	if not opened or not last_view.get("can_equip",false): return
	var own := carry_state()
	if CARRY.merge_or_swap(own,a,b):
		move_from=-1
		apply_selected()
		update_view()

func click_slot(index: int) -> void:
	if not valid_slot(index): return
	if move_from<0:
		if not slot_key(index).is_empty(): move_from=index
	elif move_from==index: move_from=-1
	else: move_slot(move_from,index)
	carry_signature=""
	update_view()

func split_selected() -> void:
	if not opened or not last_view.get("can_equip",false): return
	if CARRY.split(carry_state(),move_from):
		move_from=-1
		carry_signature=""
		update_view()
	else: world.message("Selecione uma pilha com 2 ou mais itens e tenha um espaço vazio.")

func drop_selected() -> void:
	if not opened or not last_view.get("can_equip",false) or not valid_slot(move_from): return
	var own := carry_state()
	var key: String=slot_key(move_from)
	if key.is_empty(): return
	if world.loot_crates.size()>=LOOT.MAX_CRATES:
		world.message("Limite de caixas no mundo. Recolha alguma antes de largar itens.")
		return
	var items: Dictionary=CARRY.remove_equipment(own,move_from) if key.begins_with("item:") or key.begins_with("gun:") or key.begins_with("armor:") else CARRY.remove_stack(own,move_from)
	if items.is_empty(): return
	var at: Vector3=world.terrain.grounded(world.player.position-world.player.global_transform.basis.z*1.2)
	world.spawn_loot_crate(at,items,0.0)
	move_from=-1
	carry_signature=""
	apply_selected()
	world.refresh()
	update_view()

func craft_backpack() -> void:
	if not opened or not last_view.get("can_equip",false): return
	if CARRY.upgrade_pack(carry_state()):
		var own := carry_state()
		world.message("%s equipada: %d espaços" % [CARRY.PACK_NAMES[CARRY.pack_tier(own)],CARRY.pack_size(own)])
		world.refresh()
		update_view()
	else: world.message("Materiais insuficientes ou mochila no nível máximo")

func refresh_carry(own: Dictionary) -> void:
	var current: Array=own.carry_slots
	var count := CARRY.quick_count(own)
	layout.clear()
	for i in range(slots.size()):
		var key: String=str(current[i]) if i<count else ""
		layout.append(key)
		slots[i].visible=i<count
		quick_titles[i].text=action_name(key) if not key.is_empty() else "Vazio"
		var icon: String=item_icon(key)
		quick_icons[i].visible=not icon.is_empty()
		if not icon.is_empty(): quick_icons[i].texture=item_texture(icon)
	var tier: int=CARRY.pack_tier(own)
	carry_title.text="BARRA RÁPIDA  ·  mãos 1–2" if tier>0 else "MÃOS  ·  Q alterna  ·  botão direito: apoio"
	reserve_title.visible=tier>0
	carry_grid.visible=tier>0
	var used: int=0
	for key in current:
		if not str(key).is_empty(): used+=1
	reserve_title.text="RESERVA DA MOCHILA  ·  %s" % CARRY.PACK_NAMES[tier]
	layout_note.text="%d / %d espaços ocupados  ·  %s" % [used,current.size(),CARRY.PACK_NAMES[tier]]
	var recipe: Dictionary=CARRY.next_pack_recipe(own)
	buttons.backpack.visible=not recipe.is_empty()
	if not recipe.is_empty():
		var costs := PackedStringArray()
		for kind in recipe:
			for card in RESOURCE_CARDS:
				if card[0]==kind: costs.append("%d %s" % [recipe[kind],card[1]])
		buttons.backpack.text="%s: %s (%d espaços) | %s" % ["Fabricar" if tier==0 else "Melhorar",CARRY.PACK_NAMES[tier+1],CARRY.PACK_SIZES[tier+1]," + ".join(costs)]
	buttons.backpack.disabled=not CARRY.can_upgrade_pack(own)
	for i in range(carry_buttons.size()):
		var button: Button=carry_buttons[i]
		button.visible=i<current.size()
		if not button.visible: continue
		var key: String=current[i]
		var item: Dictionary=item_for(key)
		var condition: String=""
		var stack: Dictionary=CARRY.stack(own,key)
		if not stack.is_empty(): condition=" ×%d" % int(stack.count)
		if not item.is_empty() and item.get("kind","")!="rod" and int(item.tier)>0: condition=" %d/%d" % [maxi(0,int(RULES.TOOL_LIFE[int(item.tier)])-int(item.wear)),RULES.TOOL_LIFE[int(item.tier)]]
		var prefix: String="Mão %d" % (i+1) if i<2 else (str(i+1) if i<count else "")
		var item_label: String=action_name(key)
		button.text=prefix+("\n" if not prefix.is_empty() else "")+(item_label if not key.is_empty() else "—")+condition
		button.tooltip_text=item_label+condition
		var icon: String=item_icon(key)
		button.icon=item_texture(icon) if not icon.is_empty() else null
		button.add_theme_stylebox_override("normal",style(i==move_from))
		button.modulate=Color(0.72,0.76,0.74) if key.is_empty() else Color.WHITE
	selection_label.text="Nenhum item selecionado" if slot_key(move_from).is_empty() else "Selecionado: "+carry_buttons[move_from].tooltip_text
	for child in tool_list.get_children():
		tool_list.remove_child(child)
		child.queue_free()
	var chosen: Dictionary=CARRY.stack(own,slot_key(move_from))
	buttons.split_stack.disabled=int(chosen.get("count",0))<2 or not ("" in current)
	buttons.drop_stack.disabled=slot_key(move_from).is_empty()
	if not own.resource_overflow.is_empty():
		var parts := PackedStringArray()
		for kind in own.resource_overflow:
			for card in RESOURCE_CARDS:
				if card[0]==kind: parts.append("%s: %d" % [card[1],own.resource_overflow[kind]])
		label(tool_list,"Reserva de compatibilidade (entra nos espaços livres): "+" | ".join(parts),13)
	if not own.carry_overflow.is_empty():
		label(tool_list,"Equipamentos antigos excedentes: selecione um espaço ocupado e escolha qual recuperar.",13)
		for key in own.carry_overflow:
			var button:=Button.new()
			button.text="Recuperar "+action_name(str(key))
			button.disabled=move_from<0
			button.pressed.connect(recover_item.bind(str(key)))
			tool_list.add_child(button)

func recover_item(key: String) -> void:
	if not opened or move_from<0 or not last_view.get("can_equip",false): return
	if CARRY.recover_overflow(carry_state(),key,move_from):
		move_from=-1
		apply_selected()
		update_view()

func apply_selected() -> void:
	if not is_instance_valid(world.player): return
	var own := carry_state()
	if own.is_empty(): return
	CARRY.sync(own)
	var key: String=slot_key(int(own.carry_selected))
	var p=world.player
	equipped_slot_key=key
	p.held_resource=CARRY.selected_stack_kind(own)
	p.empty_hand=true
	p.tool_mode=false
	if key.begins_with("item:") and world.rules.equip_tool("local",int(key.trim_prefix("item:"))):
		p.tool_mode=true
		p.empty_hand=false
	elif key.begins_with("gun:") and world.rules.equip_gun("local",key.trim_prefix("gun:")):
		p.tool_mode=false
		p.empty_hand=false
	elif key.begins_with("stack:") and is_instance_valid(world.survival):
		var kind: String=str(CARRY.stack(own,key).get("kind",""))
		if kind.begins_with("seed_") and world.survival.CROPS.has(kind.trim_prefix("seed_")):
			world.survival.selected_crop=kind.trim_prefix("seed_")
	p.preview_tap=false

func activate_slot(index: int) -> void:
	if opened or not is_instance_valid(world.player) or world.gameplay_ui_open() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or is_instance_valid(world.player.car): return
	var own := carry_state()
	if own.is_empty() or not own.get("alive",false): return
	CARRY.sync(own)
	if index<0 or index>=CARRY.quick_count(own): return
	if int(own.carry_selected)!=index: world.player.cancel_consumption()
	own.carry_selected=index
	world.player.build_mode=false
	apply_selected()
	world.refresh()
	update_view()

func switch_hand() -> void:
	var own := carry_state()
	if own.is_empty(): return
	var selected: int=int(own.get("carry_selected",0))
	if selected in [0,1]: activate_slot(1-selected)

func cycle_slot(step: int) -> void:
	var own := carry_state()
	if own.is_empty(): return
	activate_slot(posmod(int(own.get("carry_selected",0))+step,CARRY.quick_count(own)))

func add_button(parent: Control, key: String, text: String, callback: Callable) -> void:
	var b := Button.new()
	b.text=text
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	b.pressed.connect(callback)
	buttons[key]=b

func equip_selected_armor() -> void:
	var piece: Dictionary=CARRY.armor_item(carry_state(),slot_key(move_from))
	if not piece.is_empty(): select_armor(int(piece.tier))

func select_armor(tier: int) -> void:
	if not opened or not last_view.get("can_equip",false): return
	if world.rules.equip_armor("local",tier):
		move_from=-1
		carry_signature=""
		apply_selected()
		world.refresh()
		update_view()
	else: world.message("Sem espaço para guardar a proteção equipada.")

# An isolated, on-demand preview: never renders the game world a second time.
# Full survivor portrait, independent of first-person arms and camera.
func ensure_survivor_preview() -> void:
	if is_instance_valid(survivor_view) or not is_instance_valid(survivor_parent): return
	if not ResourceLoader.exists(VISUAL_UPGRADE.SURVIVOR): return
	var container := SubViewportContainer.new()
	container.custom_minimum_size=Vector2(104,138)
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	survivor_parent.add_child(container)
	survivor_view=SubViewport.new()
	survivor_view.size=Vector2i(104,138)
	survivor_view.own_world_3d=true
	survivor_view.transparent_bg=true
	survivor_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	container.add_child(survivor_view)
	var stage := Node3D.new()
	survivor_view.add_child(stage)
	var art: Node3D=world.model(stage,VISUAL_UPGRADE.SURVIVOR,Vector3.ZERO,1.8)
	if not is_instance_valid(art):
		container.queue_free()
		survivor_view=null
		return
	survivor_art=art
	survivor_pack_tier=-1
	var animations: Array=art.find_children("*","AnimationPlayer",true,false)
	if not animations.is_empty():
		var animator: AnimationPlayer=animations[0]
		for clip in animator.get_animation_list():
			if str(clip).get_file()=="Idle":
				animator.play(clip)
				animator.advance(0.1)
				animator.pause()
				break
	var camera := Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.0
	stage.add_child(camera)
	camera.position=Vector3(1.2,1.15,3.0)
	camera.look_at(Vector3(0,0.9,0),Vector3.UP)
	camera.current=true
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees=Vector3(-30,160,0)
	key_light.light_energy=1.3
	stage.add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees=Vector3(-20,-60,0)
	fill_light.light_energy=0.7
	stage.add_child(fill_light)

func refresh_survivor_equipment(own: Dictionary) -> void:
	if not opened or not is_instance_valid(survivor_art) or not is_instance_valid(survivor_view): return
	var tier: int=CARRY.pack_tier(own)
	if survivor_pack_tier==tier: return
	survivor_pack_tier=tier
	VISUAL_UPGRADE.show_survivor_pack(survivor_art,tier)
	survivor_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func make_vest_preview(parent: Control) -> void:
	var container := SubViewportContainer.new()
	container.custom_minimum_size=Vector2(136,104)
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	container.stretch=false
	parent.add_child(container)
	vest_view=SubViewport.new()
	vest_view.size=Vector2i(136,104)
	vest_view.own_world_3d=true
	vest_view.transparent_bg=true
	vest_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	container.add_child(vest_view)
	var camera := Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.76
	vest_view.add_child(camera)
	camera.position=Vector3(0.72,0.55,1.5)
	camera.look_at(Vector3(0,0.28,0),Vector3.UP)
	camera.current=true
	var light := DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-35,-25,0)
	light.light_energy=1.2
	vest_view.add_child(light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-20,135,0)
	fill.light_energy=0.6
	vest_view.add_child(fill)
	vest_preview=VEST_MODEL.new()
	vest_view.add_child(vest_preview)
	container.hide()

func refresh_vest_preview(tier: int, wear: int) -> void:
	if not is_instance_valid(vest_view): return
	var container: Control=vest_view.get_parent() as Control
	container.visible=opened and tier>0
	if not container.visible:
		vest_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		vest_preview_key=Vector2i(-1,-1)
		return
	var key := Vector2i(tier,wear)
	if key==vest_preview_key: return
	vest_preview_key=key
	vest_preview.configure(tier,wear)
	vest_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func refresh_armor_slot(can_equip: bool) -> void:
	var active: int=world.rules.armor_tier("local")
	var remaining: int=world.rules.armor_remaining("local")
	details.armor_slot.text="Torso vazio" if active==0 else "%s | %d/%d%s" % [RULES.ARMOR_NAMES[active],remaining,RULES.ARMOR_LIFE[active]," | Danificada" if remaining==0 else " | %d%% proteção" % roundi(float(RULES.ARMOR_REDUCTION[active])*100.0)]
	buttons.armor_remove.disabled=not can_equip or active==0
	details.armor_icon.texture=PROTECTION_TEXTURES[active]
	details.armor_slot.tooltip_text=RULES.PROTECTION.description(active)
	var piece: Dictionary=CARRY.armor_item(carry_state(),slot_key(move_from))
	var preview_tier: int=int(piece.get("tier",active))
	var preview_wear: int=int(piece.get("wear",int(RULES.ARMOR_LIFE[active])-remaining))
	refresh_vest_preview(preview_tier,preview_wear)
	if not piece.is_empty():
		details.armor_slot.text+="\nPrévia: "+RULES.ARMOR_NAMES[preview_tier]
	buttons.armor_equip.disabled=not can_equip or piece.is_empty()
	buttons.armor_equip.text="Vestir item selecionado" if piece.is_empty() else "Vestir "+RULES.ARMOR_NAMES[int(piece.tier)]

func update_view() -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player) or world.data.is_empty(): return
	var p=world.player
	var own: Dictionary=world.rules.players.get("local",{})
	if own.is_empty(): return
	sync_cache.reconcile(own)
	# Consumption, transfers and auto-placement may change the active slot.
	if slot_key(int(own.carry_selected))!=equipped_slot_key or p.held_resource!=CARRY.selected_stack_kind(own):
		apply_selected()
	var signature: String=str(own.carry_slots)+str(CARRY.pack_tier(own))+str(owned_tools())+str(own.carry_overflow)+str(own.get("armor_reserve",{}))+str(own.carry_stacks)+str(own.resource_overflow)+str(move_from)
	if signature!=carry_signature:
		carry_signature=signature
		refresh_carry(own)
		last_view={}
	var v := view(world.data,own.get("perks",[]),str(own.get("weapon","pistol")),p.tool_mode,p.build_mode,p.build_kind,is_instance_valid(p.car))
	v.fuel=int(own.get("fuel",0))
	v.raw_meat=int(own.get("raw_meat",0))
	v.hide=int(own.get("hide",0))
	v.milk=int(own.get("milk",0))
	v.water=int(own.get("water",0))
	v.clean_water=int(own.get("clean_water",0))
	for kind in CARRY.LIMITS:
		if str(kind).begins_with("furniture_") or str(kind).begins_with("part_") or kind in ["hand_lantern","cloth","bandage","medkit","pipe_kit"]: v[kind]=int(own.get(kind,0))
	v.light=bool(p.flashlight_enabled)
	if is_instance_valid(world.survival):
		var survival=world.survival
		v.hunger=roundi(survival.hunger)
		v.thirst=roundi(survival.thirst)
		v.can_eat=bool(world.data.get("alive",false)) and v.food>0 and (v.hp<v.max_hp or survival.hunger<100.0)
		v.saplings=survival.sapling_count()
		v.fish=survival.homestead.product_count("fish")
		v.eggs=survival.homestead.product_count("eggs")
		v.chickens=int(survival.homestead.chickens)
		v.rod=survival.homestead.rod_owned()
		v.crop=str(survival.selected_crop)
		v.crop_name=str(survival.CROPS[v.crop].name)
		for crop in ["greens","carrot","tomato"]:
			v[crop]=survival.crop_count(crop)
			v["seed_"+crop]=survival.seed_count(crop)
	if opened and is_instance_valid(world.survival) and journal_label.visible:
		var journal_text: String=world.survival.objective_journal()+"\n"+world.survival.blueprint_status(own)
		if journal_label.text!=journal_text: journal_label.text=journal_text
	v.carry_selected=int(own.carry_selected)
	v.backpack=bool(own.backpack)
	v.backpack_tier=CARRY.pack_tier(own)
	if opened:
		refresh_survivor_equipment(own)
		if is_instance_valid(inventory_craft): inventory_craft.refresh()
		buttons.backpack.disabled=not v.can_equip or not CARRY.can_upgrade_pack(own)
		refresh_armor_slot(bool(v.can_equip))
	if v==last_view: return
	last_view=v
	for i in range(layout.size()):
		var action: String=layout[i]
		var item: Dictionary=item_for(action)
		var slot_style: StyleBoxFlat=quick_style(i==v.carry_selected and not p.build_mode and not is_instance_valid(p.car))
		if slots[i].get_theme_stylebox("panel")!=slot_style: slots[i].add_theme_stylebox_override("panel",slot_style)
		if not item.is_empty():
			var tier: int=int(item.tier)
			quick_values[i].text="" if compact_quick else (RULES.CARRY.RODS.condition(tier) if item.get("kind","")=="rod" else ("Básica" if tier==0 else "%d/%d" % [maxi(0,int(RULES.TOOL_LIFE[tier])-int(item.wear)),RULES.TOOL_LIFE[tier]]))
		elif not CARRY.stack(own,action).is_empty():
			quick_values[i].text=str(CARRY.stack(own,action).count)
		elif action.begins_with("armor:"):
			var piece: Dictionary=CARRY.armor_item(own,action)
			quick_values[i].text="" if compact_quick or piece.is_empty() else RULES.PROTECTION.condition(int(piece.tier),int(piece.wear))
		elif action.begins_with("gun:"):
			quick_values[i].text="%d/%d" % [v.clip,v.capacity] if action=="gun:"+str(own.get("weapon","")) else ("" if compact_quick else "Arma")
		else: quick_values[i].text=""
	# Hidden detail panels do not need text, theme or button updates.
	# open() invalidates the full view before displaying them.
	if not opened: return
	for item in RESOURCE_CARDS:
		var key: String=item[0]
		var amount: int=int(v.get(key,0))
		details[key].text=str(amount)
		resource_cards[key].modulate=Color.WHITE if amount>0 else Color(0.65,0.70,0.76)
	details.equipment.text=v.equipment_status if v.survival else ""
	if v.survival and is_instance_valid(world.survival) and is_instance_valid(world.survival_hud):
		var status: Dictionary=world.survival_hud.last_view
		var conditions: String=str(status.get("warning",""))
		if not conditions.is_empty(): details.equipment.text+=("\n" if not details.equipment.text.is_empty() else "")+conditions
	details.hp.text="Vida %d/%d  |  Fome %d%%  |  Sede %d%%  |  Nível %d  |  XP %d" % [v.hp,v.max_hp,int(v.get("hunger",100)),int(v.get("thirst",100)),int(own.get("level",1)),int(own.get("xp",0))]
	details.weapon.text=str(v.weapon)
	details.ammo_status.text="Carregador %d/%d  |  Reserva %s%s" % [v.clip,v.capacity,"infinita" if v.legend else str(v.ammo),"  |  Recarga %d%%" % v.reload_pct if v.loading else ""]
	buttons.basic_craft.visible=v.survival
	buttons.basic_craft.disabled=not v.can_equip
	buttons.craft.visible=not v.survival
	buttons.craft.disabled=not v.can_craft
	buttons.reload.disabled=not v.can_reload
	buttons.eat.disabled=not v.can_eat
	buttons.pick.disabled=not v.can_equip
	buttons.gun.disabled=not v.can_equip or not v.owned
	for i in range(piece_buttons.size()):
		piece_buttons[i].disabled=not v.can_equip
		piece_buttons[i].text="%s\n%s" % [BUILD.NAMES[i],BUILD_PLACEMENT.material_text(i,own,BUILD.normalize_material(i,world.player.build_material))]
		var enough: bool=true
		for material in BUILD_PLACEMENT.costs(i):
			if int(own.get(material,0))<int(BUILD_PLACEMENT.costs(i)[material]): enough=false
		piece_buttons[i].modulate=Color("f4c76a") if v.selected==2 and v.kind==i else (Color.WHITE if enough else Color("d7a29a"))
	hint.text="Saia do veículo para equipar ou construir." if not v.can_equip else "B: construção • U: mapa • Armas e munição: bancada."

func open() -> void:
	if opened: return
	opened=true
	ensure_inventory_craft()
	ensure_survivor_preview()
	if is_instance_valid(survivor_view): survivor_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	world.player.preview_tap=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.show()
	quick.hide()
	move_from=-1
	carry_signature=""
	totals_panel.hide()
	buttons.totals_toggle.text="+ Recursos e estado do jogador"
	build_panel.hide()
	buttons.build_toggle.text="+ Construção"
	journal_label.hide()
	update_view()

func close() -> void:
	if not opened: return
	opened=false
	if is_instance_valid(survivor_view): survivor_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if is_instance_valid(inventory_craft): inventory_craft.clear_ingredients()
	refresh_vest_preview(0,0)
	move_from=-1
	panel.hide()
	quick.show()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func ensure_inventory_craft() -> void:
	if is_instance_valid(inventory_craft) or not is_instance_valid(world.survival): return
	inventory_craft=INVENTORY_CRAFT.new()
	craft_host.add_child(inventory_craft)
	inventory_craft.setup(world.survival)

func open_basic_craft() -> void:
	if not opened or not last_view.get("can_equip",false) or not is_instance_valid(world.survival): return
	ensure_inventory_craft()
	if is_instance_valid(inventory_craft):
		inventory_scroll.ensure_control_visible(inventory_craft)
		inventory_craft.picker.grab_focus()

func request(kind: String) -> void:
	if not opened or kind not in ["craft","reload","eat"]: return
	if not last_view.get("can_"+kind,false): return
	world.action(kind)
	update_view()

func select_equipment(_pick: bool) -> void:
	# Legacy buttons are hidden; select an actual quick slot instead.
	return

func select_piece(kind: int) -> void:
	if not opened or not last_view.get("can_equip",false): return
	var p=world.player
	p.build_mode=true
	p.build_kind=kind
	p.build_material=BUILD.normalize_material(kind,p.build_material)
	p.build_auto_snap=true
	p.build_turn=posmod(roundi(p.rotation.y/(PI/2.0)),4)
	p.build_level=clampi(floori(p.global_position.y/BUILD.HEIGHT),0,BUILD.MAX_LEVEL)
	close()
