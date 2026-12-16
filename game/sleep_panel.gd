extends CanvasLayer
## The selector and the sleep overlay show simulation time, including midnight.
const UI = preload("res://game/ui_identity.gd")
const DAY = preload("res://game/day_cycle.gd")
const HOUR := DAY.DAY_SECONDS / 24.0
const MAX_HOURS := 8
signal chosen(hours: int)
signal cancelled
var duration: HSlider
var preview: Label
var action: Button
var clock: Label
var bar: ProgressBar
var start_time := 0.0
var end_time := 0.0

func layout(dark: bool) -> VBoxContainer:
	layer=31
	var bg:=ColorRect.new()
	bg.color=Color(0.025,0.04,0.035,0.97 if dark else 0.78)
	UI.apply(bg)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.custom_minimum_size.x=440
	panel.add_theme_stylebox_override("panel",UI.panel_style(UI.INK if dark else UI.PANEL,UI.EDGE,22.0))
	center.add_child(panel)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	panel.add_child(col)
	return col

func label(parent: Control, value: String, font_size: int, tint: Color=UI.TEXT) -> Label:
	var line:=Label.new()
	line.text=value
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",font_size)
	line.add_theme_color_override("font_color",tint)
	parent.add_child(line)
	return line

func button(parent: Control, value: String, callback: Callable) -> Button:
	var control:=Button.new()
	control.text=value
	control.custom_minimum_size.y=38
	control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	control.pressed.connect(callback)
	parent.add_child(control)
	return control

func choose(now: float, mobile: bool) -> void:
	var col:=layout(false)
	label(col,"CAMA DA CAMINHONETE" if mobile else "CAMA DO ABRIGO",14,UI.ACCENT)
	preview=label(col,"",27)
	duration=HSlider.new()
	duration.min_value=1
	duration.max_value=MAX_HOURS
	duration.step=1
	duration.value=2
	duration.tick_count=MAX_HOURS
	duration.ticks_on_borders=true
	duration.custom_minimum_size.y=30
	col.add_child(duration)
	var ticks:=HBoxContainer.new()
	col.add_child(ticks)
	for n in range(1,MAX_HOURS+1):
		if n>1:
			var spacer:=Control.new()
			spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			ticks.add_child(spacer)
		label(ticks,str(n),14,UI.MUTED)
	label(col,"Você vai sentir fome e sede enquanto dorme.\nUm zumbi por perto pode acordar você.",15,UI.MUTED)
	action=button(col,"",func(): chosen.emit(int(duration.value)))
	action.add_theme_color_override("font_color",UI.ACCENT)
	var row:=HBoxContainer.new()
	col.add_child(row)
	button(row,"Só descansar",func(): chosen.emit(0))
	button(row,"Cancelar  [Esc]",func(): cancelled.emit())
	duration.value_changed.connect(func(_value: float): update_choice(start_time))
	update_choice(now)
	duration.grab_focus()

func update_choice(now: float) -> void:
	start_time=now
	var hours:=int(duration.value)
	var target:=now+HOUR*hours
	var tomorrow:=DAY.hour_at(target)<DAY.hour_at(now)
	preview.text="%s   →   %s%s" % [DAY.clock_text(now).left(5),DAY.clock_text(target).left(5),"  (+1 dia)" if tomorrow else ""]
	action.text="Cochilar por 1 hora" if hours==1 else "Dormir por %d horas" % hours

func sleeping(now: float, until: float) -> void:
	start_time=now
	end_time=until
	var col:=layout(true)
	label(col,"DORMINDO",15,UI.ACCENT)
	clock=label(col,"",36)
	bar=ProgressBar.new()
	bar.show_percentage=false
	bar.custom_minimum_size.y=8
	bar.add_theme_stylebox_override("fill",UI.panel_style(UI.ACCENT,UI.ACCENT,0,3))
	col.add_child(bar)
	label(col,"Despertar previsto às "+DAY.clock_text(until).left(5),17)
	label(col,"Esc ou clique para acordar",14,UI.MUTED)
	update_sleep(now)

func update_sleep(now: float) -> void:
	clock.text=DAY.clock_text(now).left(5)
	bar.value=100.0*clampf((now-start_time)/(end_time-start_time),0.0,1.0)
