extends CanvasLayer
const BUILD = preload("res://game/build_layout.gd")
const UI = preload("res://game/ui_identity.gd")
var world
var opened: bool=false
var target: Node3D
var panel: Control
var title: Label
var condition: Label
var balance: Label
var status: Label
var latch: Button
var operate: Button
var repair: Button
var material_buttons: Array[Button]=[]
var forms:=VBoxContainer.new()
var form_buttons: Array[Button]=[]
var demolition: Button
var confirmation: HBoxContainer
var confirm_button: Button
var confirm_pending: bool=false
var refresh_left: float=0.0

func setup(w) -> void:
	world=w
	layer=25
	panel=Control.new()
	UI.apply(panel)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color=Color(0.02,0.035,0.025,0.70)
	panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(560,0)
	frame.add_theme_stylebox_override("panel",UI.panel_style(UI.PANEL,UI.EDGE,12.0,12))
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",5)
	frame.add_child(column)
	title=label(column,"",22)
	title.add_theme_color_override("font_color",UI.ACCENT)
	condition=label(column,"",15)
	balance=label(column,"",14)
	column.add_child(HSeparator.new())
	var door_row:=HBoxContainer.new()
	column.add_child(door_row)
	operate=make_button(door_row,"Abrir")
	latch=make_button(door_row,"Trancar")
	operate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	latch.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	operate.pressed.connect(request.bind("edit_piece"))
	latch.pressed.connect(request.bind("lock_piece"))
	repair=make_button(column,"Reparar")
	repair.pressed.connect(request.bind("repair_piece"))
	label(column,"Trocar material (mantém posição e condição)",14)
	var materials := HBoxContainer.new()
	column.add_child(materials)
	for i in range(BUILD.MATERIAL_NAMES.size()):
		var b: Button=make_button(materials,BUILD.MATERIAL_NAMES[i])
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(request.bind("material_%d" % i))
		material_buttons.append(b)
	column.add_child(forms)
	label(forms,"Mudar abertura e manter o apoio do teto",14)
	var shapes:=HBoxContainer.new()
	forms.add_child(shapes)
	for i in BUILD.WALL_FORMS.size():
		var button:=make_button(shapes,BUILD.FORM_NAMES[i])
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(request.bind("shape_%d" % BUILD.WALL_FORMS[i]))
		form_buttons.append(button)
	label(column,"Desmontagem recupera até 50% dos materiais",14)
	demolition=make_button(column,"Desmontar")
	demolition.pressed.connect(ask_demolition)
	confirmation=HBoxContainer.new()
	column.add_child(confirmation)
	confirm_button=make_button(confirmation,"Confirmar desmontagem")
	confirm_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	confirm_button.pressed.connect(confirm_demolition)
	var cancel: Button=make_button(confirmation,"Não desmontar")
	cancel.pressed.connect(cancel_demolition)
	status=label(column,"",14)
	var back: Button=make_button(column,"Voltar ao jogo (Esc)")
	back.pressed.connect(close)
	confirmation.hide()
	panel.hide()

func label(parent: Control,content: String,size: int) -> Label:
	var result := Label.new()
	result.text=content
	result.add_theme_font_size_override("font_size",size)
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(result)
	return result

func make_button(parent: Control,content: String) -> Button:
	var result := Button.new()
	result.text=content
	result.custom_minimum_size.y=32
	parent.add_child(result)
	return result

func valid_target() -> bool:
	return is_instance_valid(world.player) and not is_instance_valid(world.player.car) and not world.player.swimming and not world.player.aquatic.underwater and is_instance_valid(target) and not target.is_queued_for_deletion() and target in world.build_pieces and target.builder_id=="local" and not world.rules.living("local").is_empty() and world.maintenance_distance(world.player,target)<=BUILD.MAINTENANCE_REACH

func open(piece: Node3D) -> bool:
	if opened or not is_instance_valid(world.player) or world.player.swimming or world.player.aquatic.underwater or is_instance_valid(world.player.car) or world.gameplay_ui_open(): return false
	target=piece
	if not valid_target():
		target=null
		return false
	opened=true
	confirm_pending=false
	confirmation.hide()
	demolition.show()
	world.player.preview_tap=false
	world.hide_build_preview()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.show()
	refresh()
	return true

func close() -> void:
	if not opened: return
	opened=false
	target=null
	confirm_pending=false
	panel.hide()
	if is_instance_valid(world.player):
		world.player.suppress_attack_until_release=true
		world.player.suppress_support_until_release=true
		world.player.right_interaction_consumed=true
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

# Recheck dynamic conditions without rebuilding strings every physics frame.
func tick(dt: float) -> void:
	if not valid_target():
		close()
		return
	refresh_left-=dt
	if refresh_left<=0.0:
		refresh_left=0.25
		refresh()

func refresh() -> void:
	if not opened: return
	if not valid_target():
		close()
		return
	var state: Dictionary=world.rules.living("local")
	var kind: int=target.kind
	var material: int=target.material_kind
	title.text=BUILD.display_name(kind,target.level)+" • "+BUILD.MATERIAL_NAMES[material]
	condition.text="Condição: %d / %d HP" % [target.hp,BUILD.max_health(kind,material)]
	if world.STABILITY.overhead(kind,target.level):
		var percent: int=world.STABILITY.rating(world,target.cell,kind,target.turn,target.builder_id,target.level,target.base_y)
		condition.text+="    |    "+world.STABILITY.summary(percent)
		condition.add_theme_color_override("font_color",world.STABILITY.tint(percent))
	else:
		condition.remove_theme_color_override("font_color")
	balance.text="%d tábuas • %d madeira • %d pedra • %d ferro • %d cobre" % [int(state.get("part_plank",0)),int(state.get("wood",0)),int(state.get("stone",0)),int(state.get("iron",0)),int(state.get("copper",0))]
	if world.creative_mode: balance.text="Criativo • Reformas sem custo"
	var price: int=BUILD.repair_cost(kind,target.hp,material)
	var key: String=BUILD.repair_material(kind,material)
	repair.text="Reparar • %d %s" % [price,BUILD.repair_label(kind,material)] if price>0 else "Estrutura intacta"
	if world.creative_mode and price>0: repair.text="Reparar"
	repair.disabled=price==0 or (not world.creative_mode and int(state.get(key,0))<price)
	for i in range(material_buttons.size()):
		var b: Button=material_buttons[i]
		var cost:=BUILD.payment(BUILD.material_costs(kind,i),state)
		b.text=BUILD.MATERIAL_NAMES[i]+"\n"+("Atual" if i==material else ("Livre" if world.creative_mode else BUILD.resource_text(cost)))
		b.disabled=not BUILD.supports_material(kind) or i==material or target.door_moving
		for resource in cost:
			if not world.creative_mode and int(state.get(resource,0))<int(cost[resource]): b.disabled=true
		b.tooltip_text="Sem custo" if world.creative_mode else "Custo total da troca; não reembolsa o material anterior."
	operate.get_parent().visible=kind==6 or BUILD.is_door(kind)
	operate.text="Fechar" if target.gate_open else "Abrir"
	operate.disabled=target.locked or target.door_moving
	latch.text="Destrancar" if target.locked else "Trancar"
	latch.disabled=target.gate_open or target.door_moving
	forms.visible=kind in BUILD.WALL_FORMS
	if forms.visible:
		var blocked: bool=target.locked or target.door_moving or target.gate_open
		for i in form_buttons.size():
			var form: int=BUILD.WALL_FORMS[i]
			var cost:=BUILD.payment(BUILD.reshape_cost(kind,form,material),state)
			var b:=form_buttons[i]
			var price_text: String="Livre" if world.creative_mode else BUILD.resource_text(cost)
			b.text=BUILD.FORM_NAMES[i]+"\n"+("Atual" if form==kind else price_text)
			b.disabled=blocked or form==kind or (not world.creative_mode and not BUILD.affords(cost,state))
			b.tooltip_text="Feche e destranque a porta antes de reformar." if blocked else "Mantém o material e a proporção de vida."
	var error: String=world.demolition_error(target)
	var recovery: String=BUILD.resource_text(BUILD.dismantle_yield(kind,material,target.hp))
	demolition.text="Desmontar • recuperar "+recovery
	confirm_button.text="Confirmar • "+recovery
	demolition.disabled=not error.is_empty()
	confirm_button.disabled=demolition.disabled
	status.text=error if not error.is_empty() else "Excedentes ficam no chão. A troca de material não recupera o material anterior."

func ask_demolition() -> void:
	if not opened or demolition.disabled: return
	confirm_pending=true
	demolition.hide()
	confirmation.show()

func cancel_demolition() -> void:
	confirm_pending=false
	confirmation.hide()
	demolition.show()

func confirm_demolition() -> void:
	if not confirm_pending or confirm_button.disabled: return
	request("dismantle_piece")

func request(command: String) -> void:
	if not opened or not valid_target():
		close()
		return
	if command=="dismantle_piece" and not confirm_pending: return
	# Pin the actual target: do not run ray casts or structural mutations from
	# the GUI event. Authority validates the target again on the physics tick.
	world.renovation_request=[target,command]
	close()
