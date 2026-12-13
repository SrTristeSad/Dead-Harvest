extends CanvasLayer
## Local presentation only. All amounts come from the match snapshot.
const RULES = preload("res://game/rules.gd")
const BUILD = preload("res://game/build_layout.gd")
const HOTBAR = preload("res://game/hotbar.gd")
const RESOURCE_CARDS := [
	["wood","Madeira","wood"],["stone","Pedra","stone"],["raw_iron","Minério de ferro","stone"],
	["iron","Ferro","metal"],["coal","Carvão","stone"],["steel","Aço","metal"],
	["raw_copper","Minério de cobre","stone"],["copper","Cobre","metal"],["fuel","Combustível","fuel"],
	["food","Refeições","eat"],["ammo","Munição (reserva)","ammo"],["fish","Peixes","fish"],
	["eggs","Ovos","eat"],["greens","Hortaliças","farm"],["carrot","Cenouras","farm"],
	["tomato","Tomates","farm"],["seed_greens","Sementes: hortaliças","forage"],
	["seed_carrot","Sementes: cenouras","forage"],["seed_tomato","Sementes: tomates","forage"],
	["saplings","Mudas de árvores","farm"],["chickens","Galinhas por instalar","eat"]]
const ACTION_ICONS := {"empty":"chest","axe":"axe","tool":"tool","weapon":"weapon","build":"build","eat":"eat","farm":"farm","fish":"fish","forage":"forage","light":"light","craft_menu":"tool","bench":"tool","drink":"water","trap":"build","camp":"camp","replant":"farm","reload":"ammo","chicken":"eat","chest":"chest","furnace":"camp"}
var layout: Array[String]=[]
var quick_titles: Array[Label]=[]
var quick_icons: Array[TextureRect]=[]
var slot_options: Array[OptionButton]=[]
var resource_cards: Dictionary={}
var layout_note: Label
var tool_list: VBoxContainer
var option_keys: Array[String]=[]
var tool_signature: String=""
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
	var s := StyleBoxFlat.new()
	s.bg_color=Color("293d50") if selected else Color(0.055,0.09,0.13,0.94)
	s.border_color=Color("f4c76a") if selected else Color("53697b")
	s.set_border_width_all(2 if selected else 1)
	s.set_corner_radius_all(7)
	s.content_margin_left=10
	s.content_margin_right=10
	s.content_margin_top=5
	s.content_margin_bottom=5
	return s

func label(parent: Control, value: String, font_size: int=16) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func icon_rect(parent: Control, key: String, pixels: int=24) -> TextureRect:
	var t := TextureRect.new()
	t.texture=load("res://assets/ui/%s.svg" % key) as Texture2D
	t.custom_minimum_size=Vector2(pixels,pixels)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func _ready() -> void:
	layer=20
	layout=HOTBAR.normalize(HOTBAR.DEFAULTS)
	var overlay := Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	center.offset_left=-520
	center.offset_right=520
	center.offset_top=-102
	center.offset_bottom=-35
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	quick=HBoxContainer.new()
	quick.add_theme_constant_override("separation",5)
	quick.mouse_filter=Control.MOUSE_FILTER_IGNORE
	center.add_child(quick)
	for i in range(layout.size()):
		var card := PanelContainer.new()
		card.custom_minimum_size=Vector2(95,64)
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel",style())
		quick.add_child(card)
		slots.append(card)
		var stack := VBoxContainer.new()
		stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(stack)
		var top := HBoxContainer.new()
		top.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_child(top)
		label(top,str(i+1),14).modulate=Color("f4c76a")
		quick_icons.append(icon_rect(top,"tool",22))
		var heading := label(stack,"",12)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		quick_titles.append(heading)
		var val := label(stack,"—",12)
		val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		val.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		quick_values.append(val)
	panel=ColorRect.new()
	panel.color=Color(0.025,0.045,0.07,0.96)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	panel.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(900,0)
	frame.add_theme_stylebox_override("panel",style())
	middle.add_child(frame)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",8)
	frame.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := label(header,"MOCHILA  /  EQUIPAMENTOS",24)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_button(header,"close","Voltar [Tab / Esc]",close)
	buttons.close.size_flags_horizontal=Control.SIZE_SHRINK_END
	label(outer,"1–8: escolha o item de cada posição. A partida continua ativa.",14).modulate=Color("b5c9d9")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(875,410)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)
	label(body,"FERRAMENTAS  /  cada unidade tem sua própria durabilidade",16).modulate=Color("b5c9d9")
	tool_list=VBoxContainer.new()
	body.add_child(tool_list)
	add_button(body,"journal","Diário de sobrevivência — mostrar / ocultar",toggle_journal)
	journal_label=label(body,"",15)
	journal_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	journal_label.hide()
	for category in [["MATERIAIS E COMBUSTÍVEL",0,9],["ALIMENTOS E MUNIÇÃO",9,16],["SEMENTES E CRIAÇÃO",16,21]]:
		label(body,str(category[0]),16).modulate=Color("b5c9d9")
		var grid := GridContainer.new()
		grid.columns=5
		grid.add_theme_constant_override("h_separation",6)
		grid.add_theme_constant_override("v_separation",6)
		body.add_child(grid)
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
			item_name.modulate=Color("b5c9d9")
			var content := HBoxContainer.new()
			column.add_child(content)
			icon_rect(content,item[2],22)
			details[item[0]]=label(content,"0",19)
	details.hp=label(body,"Vida",16)
	details.equipment=label(body,"",15)
	details.weapon=label(body,"Arma",18)
	details.ammo_status=label(body,"Munição",16)
	var equip := HBoxContainer.new()
	body.add_child(equip)
	add_button(equip,"pick","Equipar última ferramenta",func(): select_equipment(true))
	add_button(equip,"gun","Equipar arma",func(): select_equipment(false))
	var actions := HBoxContainer.new()
	body.add_child(actions)
	add_button(actions,"craft","Fabricar",func(): request("craft"))
	add_button(actions,"basic_craft","Fabricação básica",open_basic_craft)
	add_button(actions,"reload","Recarregar",func(): request("reload"))
	add_button(actions,"eat","Comer",func(): request("eat"))
	label(body,"CONSTRUÇÃO  /  selecione uma peça",16).modulate=Color("b5c9d9")
	var pieces := GridContainer.new()
	pieces.columns=3
	body.add_child(pieces)
	for i in range(BUILD.NAMES.size()):
		var b := Button.new()
		b.text="%s  |  %d madeira%s" % [BUILD.NAMES[i],BUILD.COSTS[i]," + 6 ferro + 4 cobre" if i==8 else (" + 6 ferro" if i==7 else "")]
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pieces.add_child(b)
		b.pressed.connect(select_piece.bind(i))
		piece_buttons.append(b)
	hint=label(body,"",14)
	var config := GridContainer.new()
	config.columns=4
	config.add_theme_constant_override("h_separation",6)
	config.add_theme_constant_override("v_separation",6)
	outer.add_child(config)
	outer.move_child(config,2)
	for i in range(layout.size()):
		var row := HBoxContainer.new()
		row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		config.add_child(row)
		label(row,str(i+1),15)
		var option := OptionButton.new()
		option.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		option.fit_to_longest_item=false
		option.custom_minimum_size=Vector2(170,32)

		row.add_child(option)
		slot_options.append(option)
		option.item_selected.connect(change_slot.bind(i))
	layout_note=label(outer,"Escolha uma ferramenta específica ou um atalho.",13)
	outer.move_child(layout_note,3)
	add_button(header,"reset_slots","Restaurar barra",reset_slots)
	sync_layout()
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

func action_name(action: String) -> String:
	if action.begins_with("item:"):
		var item: Dictionary=item_for(action)
		return RULES.item_name(item) if not item.is_empty() else "Vazio"
	return str(HOTBAR.NAMES.get(action,"Vazio"))

func sync_layout() -> void:
	option_keys.assign(HOTBAR.ACTIONS)
	for item in owned_tools(): option_keys.append("item:%d" % int(item.id))
	for i in range(layout.size()):
		var action: String=layout[i]
		quick_titles[i].text=action_name(action)
		var item: Dictionary=item_for(action)
		var icon: String="axe" if item.get("kind","")=="axe" else ("tool" if not item.is_empty() else str(ACTION_ICONS.get(action,"chest")))
		quick_icons[i].texture=load("res://assets/ui/%s.svg" % icon) as Texture2D
		var option: OptionButton=slot_options[i]
		option.clear()
		for candidate in option_keys:
			var suffix: String=" #%s" % candidate.trim_prefix("item:") if candidate.begins_with("item:") else ""
			option.add_item(action_name(candidate)+suffix)
		option.select(option_keys.find(action))
	last_view={}

func save_slots() -> void:
	var own: Dictionary=world.rules.players.get("local",{})
	if not own.is_empty(): own.item_hotbar=layout.duplicate()
	layout_note.text="Barra alterada. Salva junto com a partida."

func change_slot(action_index: int, slot: int) -> void:
	if action_index<0 or action_index>=option_keys.size(): return
	layout=HOTBAR.assign(layout,slot,option_keys[action_index])
	save_slots()
	sync_layout()
	update_view()

func reset_slots() -> void:
	layout=HOTBAR.normalize(HOTBAR.DEFAULTS)
	save_slots()
	sync_layout()
	update_view()

func refresh_tool_list(items: Array, active_id: int) -> void:
	for child in tool_list.get_children():
		tool_list.remove_child(child)
		child.queue_free()
	for item in items:
		var row:=HBoxContainer.new()
		tool_list.add_child(row)
		icon_rect(row,"axe" if item.kind=="axe" else "tool",24)
		var tier: int=int(item.tier)
		var condition: String="reserva básica" if tier==0 else "%d/%d" % [maxi(0,int(RULES.TOOL_LIFE[tier])-int(item.wear)),RULES.TOOL_LIFE[tier]]
		var title:=label(row,"%s  #%d  |  %s" % [RULES.item_name(item),int(item.id),condition],15)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var button:=Button.new()
		button.text="Equipada" if int(item.id)==active_id and world.player.tool_mode and not world.player.build_mode else "Equipar"
		row.add_child(button)
		button.disabled=not bool(last_view.get("can_equip",true))
		button.pressed.connect(equip_instance.bind(int(item.id)))

func equip_instance(uid: int) -> void:
	if not opened or not last_view.get("can_equip",false): return
	if world.rules.equip_tool("local",uid):
		world.player.tool_mode=true
		world.player.build_mode=false
		close()
		world.refresh()

func activate_slot(index: int) -> void:
	if index<0 or index>=layout.size() or opened or not is_instance_valid(world.player): return
	if world.gameplay_ui_open() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or is_instance_valid(world.player.car): return
	if world.rules.living("local").is_empty(): return
	var p=world.player
	var action: String=layout[index]
	if action.begins_with("item:"):
		if world.rules.equip_tool("local",int(action.trim_prefix("item:"))):
			p.build_mode=false
			p.tool_mode=true
		else: world.message("Espaço vazio")
		world.refresh()
		update_view()
		return
	match action:
		"empty": return
		"tool","axe":
			if not world.rules.equip_tool_kind("local","axe" if action=="axe" else "pick"): return
			p.build_mode=false
			p.tool_mode=true
		"weapon":
			if not world.rules.gun_owned("local"):
				world.message("Fabrique uma arma na bancada (F8)")
				return
			p.build_mode=false
			p.tool_mode=false
		"build":
			p.build_mode=true
			p.build_turn=posmod(roundi(p.rotation.y/(PI/2.0)),4)
			p.build_level=clampi(floori(p.global_position.y/BUILD.HEIGHT),0,BUILD.MAX_LEVEL)
		"eat","reload": world.action(action)
		"light": p.flashlight_enabled=not p.flashlight_enabled
		_:
			if is_instance_valid(world.survival):
				p.build_mode=false
				world.survival.request(action)
	p.preview_tap=false
	update_view()

func add_button(parent: Control, key: String, text: String, callback: Callable) -> void:
	var b := Button.new()
	b.text=text
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	b.pressed.connect(callback)
	buttons[key]=b

func update_view() -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player) or world.data.is_empty(): return
	var p=world.player
	var own: Dictionary=world.rules.players.get("local",{})
	var items: Array=owned_tools()
	var saved_layout: Array[String]=HOTBAR.normalize(own.get("item_hotbar",HOTBAR.DEFAULTS))
	var signature: String=str(items)+str(own.get("active_tool",0))+str(p.tool_mode)+str(p.build_mode)+str(is_instance_valid(p.car))
	if saved_layout!=layout or signature!=tool_signature:
		layout=saved_layout
		tool_signature=signature
		sync_layout()
		if opened: refresh_tool_list(items,int(own.get("active_tool",0)))
	var v := view(world.data,own.get("perks",[]),str(own.get("weapon","pistol")),p.tool_mode,p.build_mode,p.build_kind,is_instance_valid(p.car))
	v.fuel=int(own.get("fuel",0))
	v.light=bool(p.flashlight_enabled)
	if is_instance_valid(world.survival):
		var survival=world.survival
		v.hunger=roundi(survival.hunger)
		v.thirst=roundi(survival.thirst)
		v.can_eat=bool(world.data.get("alive",false)) and v.food>0 and (v.hp<v.max_hp or survival.hunger<100.0)
		v.saplings=int(survival.saplings)
		v.fish=int(survival.homestead.fish)
		v.eggs=int(survival.homestead.eggs)
		v.chickens=int(survival.homestead.chickens)
		v.rod=bool(survival.homestead.rod)
		v.crop=str(survival.selected_crop)
		v.crop_name=str(survival.CROPS[v.crop].name)
		for crop in ["greens","carrot","tomato"]:
			v[crop]=survival.crop_count(crop)
			v["seed_"+crop]=survival.seed_count(crop)
	if opened and is_instance_valid(world.survival) and journal_label.visible:
		var journal_text: String=world.survival.objective_journal()+"\n"+world.survival.blueprint_status(own)
		if journal_label.text!=journal_text: journal_label.text=journal_text
	if v==last_view: return
	last_view=v
	var active: String=["item:%d" % int(own.get("active_tool",0)),"weapon","build"][v.selected] if v.selected>=0 else ""
	var values := {"tool":"Melhor disponível","axe":"Melhor disponível","weapon":"%d/%d" % [v.clip,v.capacity] if v.owned else "Sem arma","build":str(BUILD.NAMES[v.kind]),"eat":"%d refeições" % v.food,"farm":"%d sementes" % int(v.get("seed_"+str(v.get("crop","greens")),0)),"fish":"%d peixes" % int(v.get("fish",0)) if v.get("rod",false) else "Sem vara","forage":"%d mudas" % int(v.get("saplings",0)),"light":"Ligada" if v.light else "Desligada","drink":"Sede %d%%" % int(v.get("thirst",100)),"reload":"%d reserva" % v.ammo,"replant":"%d mudas" % int(v.get("saplings",0)),"chicken":"%d por instalar" % int(v.get("chickens",0))}
	for i in range(layout.size()):
		var action: String=layout[i]
		var item: Dictionary=item_for(action)
		var selected: bool=action==active or (v.selected==0 and action==("axe" if world.rules.tool_kind("local")=="axe" else "tool"))
		slots[i].add_theme_stylebox_override("panel",style(selected))
		if not item.is_empty():
			var tier: int=int(item.tier)
			quick_values[i].text="Básica" if tier==0 else "%d/%d" % [maxi(0,int(RULES.TOOL_LIFE[tier])-int(item.wear)),RULES.TOOL_LIFE[tier]]
		else: quick_values[i].text="" if action=="empty" or action.begins_with("item:") else str(values.get(action,"Interagir"))
	for item in RESOURCE_CARDS:
		var key: String=item[0]
		var amount: int=int(v.get(key,0))
		details[key].text=str(amount)
		resource_cards[key].modulate=Color.WHITE if amount>0 else Color(0.65,0.70,0.76)
	details.equipment.text=v.equipment_status if v.survival else ""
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
		piece_buttons[i].modulate=Color("f4c76a") if v.selected==2 and v.kind==i else Color.WHITE
	hint.text="Saia do veículo para equipar ou construir." if not v.can_equip else "Selecione a peça e mire no terreno. Munição e armas: bancada (F8)."

func open() -> void:
	if opened: return
	opened=true
	world.player.preview_tap=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.show()
	quick.hide()
	tool_signature=""
	update_view()

func close() -> void:
	if not opened: return
	opened=false
	panel.hide()
	quick.show()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func open_basic_craft() -> void:
	if not opened or not last_view.get("can_equip",false) or not is_instance_valid(world.survival): return
	world.player.build_mode=false
	close()
	world.survival.request("craft_menu")

func request(kind: String) -> void:
	if not opened or kind not in ["craft","reload","eat"]: return
	if not last_view.get("can_"+kind,false): return
	world.action(kind)
	update_view()

func select_equipment(pick: bool) -> void:
	if not opened or not last_view.get("can_equip",false) or (not pick and not world.rules.gun_owned("local")): return
	world.player.build_mode=false
	world.player.tool_mode=pick
	close()

func select_piece(kind: int) -> void:
	if not opened or not last_view.get("can_equip",false): return
	var p=world.player
	p.build_mode=true
	p.build_kind=kind
	p.build_turn=posmod(roundi(p.rotation.y/(PI/2.0)),4)
	p.build_level=clampi(floori(p.global_position.y/BUILD.HEIGHT),0,BUILD.MAX_LEVEL)
	close()
