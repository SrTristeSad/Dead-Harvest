extends CanvasLayer
## A searched fixture reveals only its existing authoritative payload.
## Buttons enqueue requests. Physics validates the pinned fixture and transfers.
const UI=preload("res://game/ui_identity.gd")
const LOOT=preload("res://game/loot.gd")
const CARRY=preload("res://game/carry_slots.gd")
const ITEM_PRESENTATION=preload("res://game/item_presentation.gd")
var world
var opened: bool=false
var target: Node3D
var fixture: StaticBody3D
var origin:=Vector3.ZERO
var epoch: int=-1
var pending: Dictionary={}
var panel: Control
var frame: PanelContainer
var title: Label
var summary: Label
var rows: VBoxContainer
var scroll: ScrollContainer
var status: Label
var amount_mode: OptionButton
var exact: SpinBox
var take_all: Button

func setup(w) -> void:
	world=w
	layer=25
	panel=Control.new()
	UI.apply(panel)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim:=ColorRect.new()
	dim.color=Color(0.02,0.035,0.025,0.72)
	panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame=PanelContainer.new()
	frame.add_theme_stylebox_override("panel",UI.panel_style(UI.PANEL,UI.EDGE,12.0,10))
	center.add_child(frame)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",9)
	frame.add_child(column)
	var header:=HBoxContainer.new()
	column.add_child(header)
	title=make_label(header,"Suprimentos encontrados",22)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",UI.ACCENT)
	var back:=Button.new()
	back.text="Fechar [Esc]"
	header.add_child(back)
	back.pressed.connect(close)
	summary=make_label(column,"",14)
	column.add_child(HSeparator.new())
	var options:=HBoxContainer.new()
	column.add_child(options)
	make_label(options,"Quantidade:",14)
	amount_mode=OptionButton.new()
	for value in ["1 unidade","Metade","Pilha inteira","Quantidade exata"]: amount_mode.add_item(value)
	amount_mode.select(2)
	options.add_child(amount_mode)
	exact=SpinBox.new()
	exact.min_value=1
	exact.max_value=1000000
	exact.step=1
	exact.value=1
	exact.custom_minimum_size.x=90
	options.add_child(exact)
	exact.hide()
	amount_mode.item_selected.connect(func(index: int):
		exact.visible=index==3
		update_row_amounts()
	)
	exact.value_changed.connect(func(_value: float): update_row_amounts())
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	rows=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",5)
	scroll.add_child(rows)
	status=make_label(column,"",14)
	status.add_theme_color_override("font_color",UI.MUTED)
	take_all=Button.new()
	take_all.text="Recolher tudo que couber"
	take_all.custom_minimum_size.y=40
	column.add_child(take_all)
	take_all.pressed.connect(request.bind(""))
	panel.hide()

func make_label(parent: Control,content: String,font_size: int) -> Label:
	var label:=Label.new()
	label.text=content
	label.add_theme_font_size_override("font_size",font_size)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

static func amount_for(count: int,mode: int,exact_amount: int=1) -> int:
	count=maxi(0,count)
	match mode:
		0: return mini(count,1)
		1: return ceili(float(count)*0.5)
		3: return mini(count,maxi(1,exact_amount))
		_: return count

static func available(pack: Dictionary,key: String,payload: Dictionary) -> int:
	var trial: Dictionary=pack.duplicate(true)
	if key=="equipment":
		var item: Dictionary=payload.get(key,{})
		return 1 if not item.is_empty() and CARRY.receive_equipment(trial,item) else 0
	return mini(maxi(0,int(payload.get(key,0))),CARRY.space_for(trial,key))

func valid_target() -> bool:
	return opened and world.fixture_loot_access(target,fixture,origin,epoch)

func open(crate: Node3D,body: StaticBody3D) -> bool:
	if opened or world.gameplay_ui_open() or not is_instance_valid(body) or not is_instance_valid(crate): return false
	target=crate
	fixture=body
	origin=world.player.global_position
	epoch=world.player.pose_epoch
	opened=true
	if not valid_target():
		opened=false
		target=null
		fixture=null
		return false
	pending.clear()
	var viewport: Vector2=get_viewport().get_visible_rect().size
	frame.custom_minimum_size.x=minf(580.0,maxf(300.0,viewport.x-32.0))
	scroll.custom_minimum_size.y=minf(270.0,maxf(100.0,viewport.y*0.40))
	title.text=str(body.get_meta("site_fixture_label","Suprimentos"))
	status.text="Selecione os itens que deseja levar."
	amount_mode.select(2)
	exact.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.show()
	refresh_rows()
	return true

func close() -> void:
	if not opened: return
	opened=false
	pending.clear()
	world.set_fixture_open(fixture,false)
	target=null
	fixture=null
	epoch=-1
	panel.hide()
	if is_instance_valid(world.player):
		world.player.suppress_attack_until_release=true
		world.player.suppress_support_until_release=true
		world.player.right_interaction_consumed=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func refresh_rows() -> void:
	if not opened or not is_instance_valid(target): return
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var payload: Dictionary=target.get_meta("loot",{})
	var pack: Dictionary=world.rules.living("local")
	var trial: Dictionary=pack.duplicate(true)
	CARRY.sync(trial)
	var occupied: int=0
	for slot in trial.carry_slots:
		if not str(slot).is_empty(): occupied+=1
	summary.text="Inventário: %d/%d espaços ocupados | %d tipo(s) de item" % [occupied,CARRY.capacity(trial),payload.size()]
	var can_take: bool=false
	for key in LOOT.KEYS+["ammo","equipment"]:
		if not payload.has(key): continue
		var count: int=1 if key=="equipment" else int(payload[key])
		if count<=0: continue
		var fit: int=available(pack,key,payload)
		var card:=PanelContainer.new()
		card.add_theme_stylebox_override("panel",UI.panel_style(UI.INK,UI.EDGE,8.0))
		rows.add_child(card)
		var line:=HBoxContainer.new()
		card.add_child(line)
		card.set_meta("loot_key",key)
		card.set_meta("loot_count",count)
		card.set_meta("loot_fit",fit)
		var icon:=TextureRect.new()
		icon.name="ItemIcon"
		icon.texture=ITEM_PRESENTATION.texture(ITEM_PRESENTATION.icon_for(key,payload))
		icon.custom_minimum_size=Vector2(42,42)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var name: String=ITEM_PRESENTATION.name_for(key,payload)
		var details:=VBoxContainer.new()
		details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(details)
		var item_name:=make_label(details,name+" ×"+str(count),16)
		item_name.name="ItemName"
		var capacity:=make_label(details,"Cabe no inventário: %d" % fit if fit>0 else "Sem espaço ou item incompatível",13)
		capacity.name="ItemCapacity"
		capacity.add_theme_color_override("font_color",UI.MUTED if fit>0 else Color("db9e87"))
		var button:=Button.new()
		button.name="TakeItem"
		button.custom_minimum_size.x=118
		button.disabled=fit<=0
		line.add_child(button)
		button.pressed.connect(request.bind(str(key)))
		can_take=can_take or fit>0
	take_all.disabled=not can_take
	update_row_amounts()

# Update quantities in place, not the row tree, as the controls change.
func update_row_amounts() -> void:
	if not is_instance_valid(rows): return
	for card in rows.get_children():
		var count: int=int(card.get_meta("loot_count",0))
		var fit: int=int(card.get_meta("loot_fit",0))
		var requested: int=amount_for(count,amount_mode.selected,int(exact.value))
		var actual: int=mini(requested,fit)
		var button: Button=card.find_child("TakeItem",true,false)
		if not is_instance_valid(button): continue
		button.text="Recolher %d" % actual if actual>0 else "Sem espaço"
		button.tooltip_text="Cabe apenas %d de %d solicitadas" % [actual,requested] if actual<requested else "Recolher a quantidade selecionada"
		button.disabled=actual<=0

func request(key: String) -> void:
	if not opened or not pending.is_empty() or not is_instance_valid(target): return
	var payload: Dictionary=target.get_meta("loot",{})
	if not key.is_empty() and not payload.has(key): return
	var count: int=1 if key=="equipment" else (0 if key.is_empty() else amount_for(int(payload[key]),amount_mode.selected,int(exact.value)))
	pending={"key":key,"count":count}

func tick() -> void:
	if not valid_target():
		close()
		return
	if pending.is_empty(): return
	var request_data: Dictionary=pending.duplicate()
	pending.clear()
	var result: String=world.take_searched_loot(target,str(request_data.key),int(request_data.count))
	status.text=result
	world.message(result)
	if not is_instance_valid(target) or target.is_queued_for_deletion() or target not in world.loot_crates:
		close()
	else:
		refresh_rows()
	world.refresh()
