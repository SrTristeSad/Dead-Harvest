extends RefCounted
## Shared local UI resources. No gameplay state or input routing.
const INK := Color("151d19")
const PANEL := Color("202a24")
const EDGE := Color("515d4f")
const TEXT := Color("eee9db")
const MUTED := Color("b4c0ae")
const ACCENT := Color("d6b575")
const OVERLAY := Color(0.035,0.055,0.045,0.95)
static var shared: Theme

static func panel_style(bg: Color=PANEL, border: Color=EDGE, padding: float=10.0, radius: int=5, width: int=1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left=padding
	style.content_margin_right=padding
	style.content_margin_top=padding*0.65
	style.content_margin_bottom=padding*0.65
	return style

static func theme() -> Theme:
	if shared!=null: return shared
	shared=Theme.new()
	shared.default_font_size=16
	var normal := panel_style(Color("303c32"),EDGE,9.0)
	var hover := panel_style(Color("414d3d"),ACCENT,9.0)
	var pressed := panel_style(Color("4b4934"),ACCENT,9.0)
	var disabled := panel_style(Color("252d28"),Color("3c463b"),9.0)
	var focus := panel_style(Color.TRANSPARENT,ACCENT,9.0,5,2)
	focus.draw_center=false
	for type in ["Button","OptionButton","CheckButton"]:
		shared.set_stylebox("normal",type,normal)
		shared.set_stylebox("hover",type,hover)
		shared.set_stylebox("pressed",type,pressed)
		shared.set_stylebox("hover_pressed",type,pressed)
		shared.set_stylebox("disabled",type,disabled)
		shared.set_stylebox("focus",type,focus)
		shared.set_color("font_color",type,TEXT)
		shared.set_color("font_hover_color",type,TEXT)
		shared.set_color("font_pressed_color",type,ACCENT)
		shared.set_color("font_disabled_color",type,Color("829083"))
	shared.set_color("font_color","Label",TEXT)
	shared.set_color("font_color","LineEdit",TEXT)
	shared.set_color("font_placeholder_color","LineEdit",MUTED)
	shared.set_stylebox("normal","LineEdit",panel_style(INK,EDGE,8.0))
	shared.set_stylebox("focus","LineEdit",focus)
	shared.set_stylebox("panel","PanelContainer",panel_style())
	shared.set_stylebox("panel","PopupMenu",panel_style(INK,EDGE))
	shared.set_stylebox("hover","PopupMenu",hover)
	shared.set_color("font_color","PopupMenu",TEXT)
	shared.set_color("font_hover_color","PopupMenu",TEXT)
	shared.set_color("font_disabled_color","PopupMenu",MUTED)
	return shared

static func apply(control: Control) -> void:
	control.theme=theme()
