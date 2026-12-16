extends CanvasLayer
const BUILD = preload("res://game/build_layout.gd")
const UI = preload("res://game/ui_identity.gd")
const GUIDE = preload("res://game/build_placement.gd")
const CREATIVE_CATALOG=preload("res://game/creative_catalog.gd")
var catalog: CREATIVE_CATALOG
var world
var opened: bool=false
var panel: Control
var material_buttons: Array[Button]=[]
var level_buttons: Array[Button]=[]
var piece_buttons: Array[Button]=[]
var material: int=0
var floor_level: int=0
var auto_snap: CheckButton
var balance: Label
var last_selection: int=0
var cabin:=Button.new()
var wheel:=preload("res://game/build_wheel.gd").new()
var plank_row:=HBoxContainer.new()
var saw_buttons: Array[Button]=[]

func setup(w) -> void:
	world=w
	layer=25
	panel=Control.new()
	UI.apply(panel)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color=Color(0.02,0.035,0.025,0.70)
	panel.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(680,0)
	frame.add_theme_stylebox_override("panel",UI.panel_style(UI.PANEL,UI.EDGE,12.0,8))
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",7)
	frame.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var title := Label.new()
	title.text="CRIATIVO" if world.creative_mode else "CONSTRUÇÃO"
	title.add_theme_font_size_override("font_size",22)
	title.add_theme_color_override("font_color",UI.ACCENT)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var radial:=Button.new()
	radial.text="Roda de peças"
	radial.pressed.connect(open_wheel)
	heading.add_child(radial)
	var cancel := Button.new()
	cancel.text="Sair (Esc)"
	cancel.pressed.connect(close.bind(true))
	heading.add_child(cancel)
	var construction:=VBoxContainer.new()
	construction.add_theme_constant_override("separation",7)
	if world.creative_mode:
		catalog=CREATIVE_CATALOG.new()
		column.add_child(catalog)
		catalog.setup(self,construction)
	column.add_child(construction)
	var materials := HBoxContainer.new()
	construction.add_child(materials)
	for i in range(BUILD.MATERIAL_NAMES.size()):
		var button := Button.new()
		button.text=BUILD.MATERIAL_NAMES[i]
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y=34
		button.toggle_mode=true
		button.pressed.connect(select_material.bind(i))
		materials.add_child(button)
		material_buttons.append(button)
	var levels := HBoxContainer.new()
	construction.add_child(levels)
	for i in range(BUILD.MAX_LEVEL+1):
		var button := Button.new()
		button.text="Térreo" if i==0 else "Andar %d" % (i+1)
		button.toggle_mode=true
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.pressed.connect(select_level.bind(i))
		levels.add_child(button)
		level_buttons.append(button)
	balance=Label.new()
	balance.add_theme_font_size_override("font_size",14)
	balance.add_theme_color_override("font_color",UI.MUTED)
	construction.add_child(balance)
	if not world.creative_mode:
		construction.add_child(plank_row)
		var info:=Label.new()
		info.text="2 madeiras por tábua  •  Preparo automático ao construir"
		info.add_theme_font_size_override("font_size",13)
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		plank_row.add_child(info)
		for amount in [1,5,10]:
			var saw:=Button.new()
			saw.text="Cortar %d" % amount
			saw.pressed.connect(prepare.bind(amount))
			plank_row.add_child(saw)
			saw_buttons.append(saw)
	else: plank_row.free()
	var grid := GridContainer.new()
	grid.columns=5
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	construction.add_child(grid)
	for i in range(BUILD.NAMES.size()):
		var button := Button.new()
		button.custom_minimum_size=Vector2(158,54)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",12)
		button.clip_text=true
		button.pressed.connect(choose.bind(i))
		grid.add_child(button)
		piece_buttons.append(button)
	cabin.custom_minimum_size.y=35
	cabin.add_theme_color_override("font_color",UI.ACCENT)
	cabin.pressed.connect(choose_cottage)
	construction.add_child(cabin)
	auto_snap=CheckButton.new()
	auto_snap.text="Encaixe automático de pisos, paredes e telhados"
	auto_snap.button_pressed=true
	construction.add_child(auto_snap)
	var tip := Label.new()
	tip.text="Clique coloca   •   Botão direito abre a roda   •   Q gira   •   R reativa encaixe   •   Z / X mudam andar"
	tip.add_theme_font_size_override("font_size",13)
	construction.add_child(tip)
	panel.hide()
	add_child(wheel)
	wheel.setup(self)

func prepare(amount: int) -> void:
	if not opened or world.creative_mode or amount not in [1,5,10]: return
	var state: Dictionary=world.rules.living("local")
	if int(state.get("wood",0))<2*amount: return
	if not world.RULES.CARRY.try_change(state,{"wood":-2*amount,"part_plank":amount}):
		balance.text="Libere espaço para as tábuas. A construção automática dispensa espaço extra."
		return
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	world.refresh()
	refresh()

func open_wheel() -> void:
	if not opened: open()
	if not opened: return
	panel.hide()
	wheel.open()

func show_catalog() -> void:
	wheel.hide()
	panel.show()
	refresh()

func open() -> void:
	if opened or not is_instance_valid(world.player) or is_instance_valid(world.player.car) or world.player.swimming or world.player.aquatic.underwater: return
	if world.rules.living("local").is_empty(): return
	var p=world.player
	opened=true
	last_selection=p.build_kind
	material=clampi(p.build_material,0,2)
	floor_level=p.build_level if p.build_mode else world.SITE.floor_at(world,p.global_position)
	auto_snap.set_pressed_no_signal(p.build_auto_snap)
	p.preview_tap=false
	world.hide_build_preview()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(catalog) and p.build_mode: catalog.select_page(0)
	panel.show()
	refresh()

func close(cancel: bool=false) -> void:
	if not opened: return
	opened=false
	wheel.hide()
	panel.hide()
	if is_instance_valid(world.player):
		if cancel: world.player.build_mode=false
		world.player.suppress_attack_until_release=true
		world.player.suppress_support_until_release=true
		world.player.right_interaction_consumed=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func select_material(value: int) -> void:
	material=clampi(value,0,2)
	refresh()

func select_level(value: int) -> void:
	floor_level=clampi(value,0,BUILD.MAX_LEVEL)
	refresh()

func refresh() -> void:
	var state: Dictionary=world.rules.living("local")
	for i in saw_buttons.size():
		saw_buttons[i].disabled=int(state.get("wood",0))<2*[1,5,10][i]
	balance.text="%d tábuas  •  %d madeira  •  %d pedra  •  %d ferro  •  %d cobre" % [int(state.get("part_plank",0)),int(state.get("wood",0)),int(state.get("stone",0)),int(state.get("iron",0)),int(state.get("copper",0))]
	if world.creative_mode: balance.text="Construção livre • Sem custo de materiais"
	cabin.text="Cabana 4 × 4 m   •   Porta, duas janelas e telhado   •   "+("Livre" if world.creative_mode else BUILD.resource_text(BUILD.payment(world.COTTAGE.cost(material),state)))
	cabin.disabled=floor_level!=0
	cabin.tooltip_text="Escolha o térreo e gire a entrada com Q. As seis peças podem ser editadas."
	for i in range(material_buttons.size()):
		material_buttons[i].set_pressed_no_signal(i==material)
	for i in range(level_buttons.size()):
		level_buttons[i].set_pressed_no_signal(i==floor_level)
	for i in range(piece_buttons.size()):
		var m: int=BUILD.normalize_material(i,material)
		var button: Button=piece_buttons[i]
		var cost:=BUILD.payment(BUILD.material_costs(i,m),state)
		var price:=BUILD.resource_text(cost)
		if cost.size()>2:
			var rows:=PackedStringArray()
			var keys:=cost.keys()
			for j in range(0,keys.size(),2):
				var row: Dictionary={}
				for key in keys.slice(j,j+2): row[key]=cost[key]
				rows.append(BUILD.resource_text(row))
			price="\n".join(rows)
		button.text="%s\n%s" % [BUILD.display_name(i,floor_level),"Livre" if world.creative_mode else price]
		button.tooltip_text=BUILD.NAMES[i] if world.creative_mode else GUIDE.material_text(i,state,m)
		match i:
			BUILD.POST: button.tooltip_text+="\nMire em um canto do piso ou coloque em terreno plano."
			BUILD.BEAM: button.tooltip_text+="\nLigue dois pilares. Duas vigas sustentam um teto ou piso."
			BUILD.HALF_WALL: button.tooltip_text+="\nGuarda-corpo de 1,40 m. Cabe sob uma viga."
		button.disabled=not BUILD.valid(Vector2i.ZERO,i,0,floor_level) or m!=material
		var enough: bool=world.creative_mode or BUILD.affords(cost,state)
		button.modulate=Color.WHITE if enough else Color("d1b19a")
		if i==last_selection: button.add_theme_stylebox_override("normal",UI.panel_style(Color("4b4934"),UI.ACCENT,9.0))
		else: button.remove_theme_stylebox_override("normal")
		if not enough: button.tooltip_text+=" | Materiais insuficientes"

func choose_cottage() -> void:
	if not opened or floor_level!=0: return
	choose(2)
	world.player.cottage_plan=true
	world.player.build_turn=posmod(world.player.build_turn+2,4)

func choose(kind: int) -> void:
	if not opened or kind<0 or kind>=piece_buttons.size() or piece_buttons[kind].disabled: return
	var p=world.player
	p.build_mode=true
	p.cottage_plan=false
	p.build_kind=kind
	p.build_material=BUILD.normalize_material(kind,material)
	p.build_level=floor_level
	p.build_turn=posmod(roundi(p.rotation.y/(PI/2.0)),4)
	p.build_auto_snap=auto_snap.button_pressed
	close(false)
	world.refresh()
