extends CanvasLayer
## Local presentation only. All amounts come from the match snapshot.
const RULES = preload("res://game/rules.gd")
const BUILD = preload("res://game/build_layout.gd")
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

func _ready() -> void:
	layer=20
	var overlay := Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	center.offset_left=-510
	center.offset_right=510
	center.offset_top=-120
	center.offset_bottom=-49
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	quick=HBoxContainer.new()
	quick.add_theme_constant_override("separation",6)
	quick.mouse_filter=Control.MOUSE_FILTER_IGNORE
	center.add_child(quick)
	for title in ["1  PICARETA","2  ARMA","B  CONSTRUIR","MUNIÇÃO","F  COMIDA","TAB  MOCHILA"]:
		var card := PanelContainer.new()
		card.custom_minimum_size=Vector2(125,62)
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel",style())
		quick.add_child(card)
		slots.append(card)
		var stack := VBoxContainer.new()
		stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(stack)
		var heading := label(stack,title,13)
		heading.modulate=Color("b5c9d9")
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var val := label(stack,"—",15)
		val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		quick_values.append(val)
	panel=ColorRect.new()
	panel.color=Color(0.025,0.045,0.07,0.95)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	panel.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(690,0)
	frame.add_theme_stylebox_override("panel",style())
	middle.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",9)
	frame.add_child(body)
	label(body,"MOCHILA  /  EQUIPAMENTOS",25)
	label(body,"A partida continua enquanto a mochila estiver aberta.",15).modulate=Color("b5c9d9")
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation",8)
	body.add_child(grid)
	for item in [["iron","FERRO"],["raw_iron","MINERIO"],["stone","PEDRA"],["wood","MADEIRA"],["food","COMIDA"],["hp","VIDA"]]:
		var card := PanelContainer.new()
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",style())
		grid.add_child(card)
		var column := VBoxContainer.new()
		card.add_child(column)
		label(column,item[1],13).modulate=Color("b5c9d9")
		details[item[0]]=label(column,"—",23)
	details.metals=label(body,"Carvao 0 | Aco 0",16)
	details.equipment=label(body,"",15)
	details.weapon=label(body,"Arma",18)
	details.ammo=label(body,"Munição",16)
	var equip := HBoxContainer.new()
	body.add_child(equip)
	add_button(equip,"pick","Equipar picareta",func(): select_equipment(true))
	add_button(equip,"gun","Equipar arma",func(): select_equipment(false))
	var actions := HBoxContainer.new()
	body.add_child(actions)
	add_button(actions,"craft","Fabricar",func(): request("craft"))
	add_button(actions,"reload","Recarregar",func(): request("reload"))
	add_button(actions,"eat","Comer",func(): request("eat"))
	label(body,"CONSTRUÇÃO  /  selecione uma peça para equipar",16).modulate=Color("b5c9d9")
	var pieces := HBoxContainer.new()
	body.add_child(pieces)
	for i in range(BUILD.NAMES.size()):
		var b := Button.new()
		b.text="%s\n%d madeira%s" % [BUILD.NAMES[i],BUILD.COSTS[i]," + 6 ferro" if i==7 else ""]
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pieces.add_child(b)
		b.pressed.connect(select_piece.bind(i))
		piece_buttons.append(b)
	hint=label(body,"",15)
	add_button(body,"close","Voltar à partida [Tab / Esc]",close)
	panel.hide()

func add_button(parent: Control, key: String, text: String, callback: Callable) -> void:
	var b := Button.new()
	b.text=text
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	b.pressed.connect(callback)
	buttons[key]=b

func update_view() -> void:
	if not is_instance_valid(world.player) or world.data.is_empty(): return
	var p=world.player
	var own: Dictionary=world.rules.players.get("local",{})
	var v := view(world.data,own.get("perks",[]),str(own.get("weapon","pistol")),p.tool_mode,p.build_mode,p.build_kind,is_instance_valid(p.car))
	if v==last_view: return
	var old_selected := int(last_view.get("selected",-2))
	last_view=v
	if old_selected!=v.selected:
		for i in range(slots.size()): slots[i].add_theme_stylebox_override("panel",style(i==v.selected))
	quick_values[0].text=RULES.TOOL_NAMES[clampi(int(v.tool_tier),0,3)].replace("Ferramenta de ","").capitalize()
	quick_values[1].text="%s %d/%d" % [v.weapon,v.clip,v.capacity]
	quick_values[2].text="%s • %d" % [BUILD.NAMES[v.kind],v.wood]
	quick_values[3].text="∞" if v.legend else "%d reserva" % v.ammo
	quick_values[4].text="%d unidades" % v.food
	quick_values[5].text="Ferro %d | Pedra %d" % [v.iron,v.stone]
	for key in ["iron","raw_iron","stone","wood","food"]: details[key].text=str(v[key])
	details.metals.text="Carvao %d | Aco %d | Cobre bruto %d | Cobre %d" % [v.coal,v.steel,v.raw_copper,v.copper]
	details.equipment.text=v.equipment_status if v.survival else ""
	details.hp.text="%d/%d" % [v.hp,v.max_hp]
	details.weapon.text="%s%s" % [v.weapon,"  •  %ds restantes | arma normal: %s" % [v.legend_left,v.normal] if v.legend else ""]
	details.ammo.text="Carregador %d/%d  |  Reserva %s%s" % [v.clip,v.capacity,"infinita (normal: %d)" % v.ammo if v.legend else str(v.ammo),"  |  Recarga %d%%" % v.reload_pct if v.loading else ""]
	buttons.craft.visible=not v.survival
	buttons.craft.text="Municao +%d\n%d ferro" % [v.batch,v.cost]
	buttons.reload.text="Recarregar"
	buttons.eat.text="Comer\nAté +%d HP" % v.heal
	buttons.craft.disabled=not v.can_craft
	buttons.reload.disabled=not v.can_reload
	buttons.eat.disabled=not v.can_eat
	buttons.pick.disabled=not v.can_equip
	buttons.gun.disabled=not v.can_equip or not v.owned
	for i in range(piece_buttons.size()):
		piece_buttons[i].disabled=not v.can_equip
		piece_buttons[i].modulate=Color("f4c76a") if v.selected==2 and v.kind==i else Color.WHITE
	hint.text="Saia do veículo para equipar ou construir." if not v.can_equip else ("Munição e armas: use a bancada (F8)." if v.survival else "Peças são equipadas aqui; o custo só é cobrado ao construir.")

func open() -> void:
	if opened: return
	opened=true
	world.player.preview_tap=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.show()
	quick.hide()
	update_view()

func close() -> void:
	if not opened: return
	opened=false
	panel.hide()
	quick.show()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func request(kind: String) -> void:
	if not opened or kind not in ["craft","reload","eat"]: return
	if not last_view.get("can_"+kind,false): return
	world.action(kind)
	update_view()

func select_equipment(pick: bool) -> void:
	if not opened or not last_view.get("can_equip",false): return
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
