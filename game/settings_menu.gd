extends CanvasLayer
const UI = preload("res://game/ui_identity.gd")
const SETTINGS = preload("res://game/local_settings.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")
const RETICLE = preload("res://game/reticle.gd")
var world
var opened := false
var panel: ColorRect
var fields := {}
var preview
var feedback: Label
var match_note: Label
var resolution: OptionButton
var menu_button:=Button.new()

func _ready() -> void:
	layer=100
	panel=ColorRect.new()
	panel.color=UI.OVERLAY
	UI.apply(panel)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(620,600)
	center.add_child(frame)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,18)
	frame.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	margin.add_child(body)
	var title := Label.new()
	title.text="CONFIGURAÇÕES"
	title.add_theme_font_size_override("font_size",30)
	title.add_theme_color_override("font_color",UI.ACCENT)
	body.add_child(title)
	match_note=Label.new()
	match_note.text="Preferências locais."
	body.add_child(match_note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(0,365)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	section(list,"CONTROLES")
	slider(list,"sensitivity","Sensibilidade do mouse",0.25,3.0,0.05)
	slider(list,"aim_sensitivity","Sensibilidade ao mirar",0.25,2.0,0.05)
	section(list,"ÁUDIO E VÍDEO")
	slider(list,"volume","Volume geral",0.0,1.0,0.05)
	slider(list,"ambient_volume","Volume ambiente",0.0,1.0,0.05)
	options(list,"quality","Qualidade gráfica",GRAPHICS.NAMES)
	var full := CheckButton.new()
	full.text="Tela cheia"
	list.add_child(full)
	fields.fullscreen=full
	full.toggled.connect(func(value: bool): resolution.disabled=value)
	var sizes := []
	for value in SETTINGS.RESOLUTIONS: sizes.append("%d × %d" % [value.x,value.y])
	resolution=options(list,"resolution","Resolução em janela",sizes)
	section(list,"MIRA")
	options(list,"reticle_color","Cor",SETTINGS.COLOR_NAMES)
	options(list,"reticle_style","Estilo",SETTINGS.STYLES)
	slider(list,"reticle_scale","Tamanho",0.7,1.6,0.05)
	var backdrop := ColorRect.new()
	backdrop.color=Color("405845")
	backdrop.custom_minimum_size=Vector2(0,66)
	list.add_child(backdrop)
	preview=RETICLE.new()
	backdrop.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for key in ["reticle_color","reticle_style"]:
		fields[key].item_selected.connect(func(_v: int): update_preview())
	fields.reticle_scale.value_changed.connect(func(_v: float): update_preview())
	feedback=Label.new()
	body.add_child(feedback)
	var actions := HBoxContainer.new()
	body.add_child(actions)
	for item in [["Restaurar padrões",reset_fields],["Cancelar",close],["Aplicar e voltar",apply]]:
		var button := Button.new()
		button.text=item[0]
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		actions.add_child(button)
		button.pressed.connect(item[1])
	menu_button.text="Salvar partida e voltar ao menu inicial"
	menu_button.pressed.connect(func():
		world.network.back_to_menu()
		if not world.network.closing: feedback.text="Falha ao salvar. A partida continua aberta.")
	body.add_child(menu_button)
	panel.hide()

func section(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text=text
	label.modulate=UI.ACCENT
	parent.add_child(label)

func row(parent: Control, title: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var label := Label.new()
	label.text=title
	label.custom_minimum_size.x=205
	h.add_child(label)
	return h

func slider(parent: Control,key: String,title: String,low: float,high: float,step: float) -> void:
	var h := row(parent,title)
	var s := HSlider.new()
	s.min_value=low
	s.max_value=high
	s.step=step
	s.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	h.add_child(s)
	fields[key]=s
	var label := Label.new()
	label.custom_minimum_size.x=65
	h.add_child(label)
	s.value_changed.connect(func(value: float): label.text="%d%%" % roundi(value*100.0))
	s.value=float(SETTINGS.DEFAULTS[key])
	label.text="%d%%" % roundi(s.value*100.0)

func options(parent: Control,key: String,title: String,items: Array) -> OptionButton:
	var h := row(parent,title)
	var control := OptionButton.new()
	for item in items: control.add_item(str(item))
	control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	h.add_child(control)
	fields[key]=control
	return control

func populate(values: Dictionary, quality: int) -> void:
	for key in ["sensitivity","aim_sensitivity","volume","ambient_volume","reticle_scale"]: fields[key].value=values[key]
	for key in ["resolution","reticle_color","reticle_style"]: fields[key].select(int(values[key]))
	fields.fullscreen.button_pressed=values.fullscreen
	resolution.disabled=values.fullscreen
	fields.quality.select(quality)
	update_preview()

func update_preview() -> void:
	if not is_instance_valid(preview): return
	preview.configure(SETTINGS.COLORS[fields.reticle_color.selected],fields.reticle_style.selected,fields.reticle_scale.value)

func reset_fields() -> void:
	populate(SETTINGS.DEFAULTS,1)
	feedback.text="Padrões selecionados. Clique em Aplicar para salvar."

func open() -> void:
	if opened: return
	opened=true
	menu_button.visible=world.started
	populate(world.local_settings,world.graphics_quality)
	feedback.text=""
	match_note.text="A partida continua. Você ainda pode sofrer dano." if world.started else "Preferências locais, salvas neste computador."
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world.player): world.player.preview_tap=false
	panel.show()

func close() -> void:
	opened=false
	panel.hide()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if world.started and not world.network.dedicated else Input.MOUSE_MODE_VISIBLE

func apply() -> void:
	var raw := {}
	for key in ["sensitivity","aim_sensitivity","volume","ambient_volume","reticle_scale"]: raw[key]=fields[key].value
	for key in ["resolution","reticle_color","reticle_style"]: raw[key]=fields[key].selected
	raw.fullscreen=fields.fullscreen.button_pressed
	if world.commit_local_settings(raw,fields.quality.selected)!=OK:
		feedback.text="Configurações aplicadas, mas não foi possível salvar."
		return
	close()
