extends Control
## Local, receipt-only feedback for the two-pane storage menu.
## No inventory references, no input handling, no queued gameplay actions.
const UI=preload("res://game/ui_identity.gd")
const ITEMS=preload("res://game/item_presentation.gd")
const DURATION: float=0.42
const MAX_FLIGHTS: int=4
const CHIP_SIZE:=Vector2(88,42)
var flights: Array[Dictionary]=[]
var last_receipt: Dictionary={}
var total_receipts: int=0
var chip_style: StyleBoxFlat

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=20
	chip_style=UI.panel_style(UI.INK,UI.ACCENT,0.0,7,1)
	set_process(false)

static func sample(from: Vector2,to: Vector2,progress: float) -> Dictionary:
	var p: float=clampf(progress,0.0,1.0)
	var along: float=smoothstep(0.0,1.0,p)
	var at: Vector2=from.lerp(to,along)
	at.y-=sin(PI*along)*minf(42.0,absf(to.x-from.x)*0.10)
	return {"at":at,"alpha":1.0-smoothstep(0.75,1.0,p),"arrival":smoothstep(0.65,0.90,p)*(1.0-smoothstep(0.90,1.0,p))}

# Source cards can be rebuilt immediately after a transaction. Snapshot only
# their position, clipped to the visible scroll area, never retain the card.
func point_for(grid: GridContainer,card: Dictionary={},left_side: bool=false) -> Vector2:
	var viewport: Vector2=get_viewport_rect().size
	var fallback:=Vector2(viewport.x*(0.25 if left_side else 0.75),viewport.y*0.50)
	if not is_instance_valid(grid) or not grid.is_inside_tree(): return fallback
	var scroll: Control=grid.get_parent() as Control
	if not is_instance_valid(scroll): return fallback
	var area: Rect2=scroll.get_global_rect()
	if area.size.x<64.0 or area.size.y<40.0: return fallback
	var point: Vector2=area.get_center()
	if not card.is_empty():
		for child in grid.get_children():
			if not child is Button or child.card!=card: continue
			var visible_area: Rect2=area.intersection(child.get_global_rect())
			if visible_area.has_area(): point=visible_area.get_center()
			break
	return get_global_transform().affine_inverse()*point

func show_transfer(deposit: bool,count: int,icon_key: String,from: Vector2,to: Vector2,label: String) -> bool:
	if count<=0 or not from.is_finite() or not to.is_finite() or is_queued_for_deletion(): return false
	if flights.size()>=MAX_FLIGHTS: flights.pop_front()
	# Containers may not have completed their first layout pass yet.
	# Preserve the semantic direction when both panes report stale geometry.
	if (deposit and from.x>=to.x) or (not deposit and from.x<=to.x):
		var viewport: Vector2=get_viewport_rect().size if is_inside_tree() else from+to
		var left: Vector2=get_global_transform().affine_inverse()*Vector2(viewport.x*0.25,viewport.y*0.5)
		var right: Vector2=get_global_transform().affine_inverse()*Vector2(viewport.x*0.75,viewport.y*0.5)
		from=left if deposit else right
		to=right if deposit else left
	var receipt: Dictionary={"deposit":deposit,"count":count,"icon":icon_key,"label":label,"from":from,"to":to}
	last_receipt=receipt.duplicate()
	total_receipts+=1
	receipt["elapsed"]=0.0
	receipt["texture"]=ITEMS.texture(icon_key)
	flights.append(receipt)
	set_process(true)
	queue_redraw()
	return true

func clear() -> void:
	flights.clear()
	last_receipt.clear()
	set_process(false)
	queue_redraw()

func advance(dt: float) -> void:
	for index in range(flights.size()-1,-1,-1):
		flights[index].elapsed+=maxf(0.0,dt)
		if float(flights[index].elapsed)>=DURATION: flights.remove_at(index)
	if flights.is_empty(): set_process(false)
	queue_redraw()

func _process(dt: float) -> void:
	advance(dt)

func _draw() -> void:
	if chip_style==null: return
	var font: Font=get_theme_default_font()
	for flight in flights:
		var visual: Dictionary=sample(flight.from,flight.to,float(flight.elapsed)/DURATION)
		var at: Vector2=visual.at
		var alpha: float=visual.alpha
		var color: Color=UI.ACCENT
		color.a=alpha
		var rect:=Rect2(at-CHIP_SIZE*0.5,CHIP_SIZE)
		chip_style.bg_color=Color(UI.INK,alpha*0.97)
		chip_style.border_color=color
		draw_style_box(chip_style,rect)
		if flight.texture!=null:
			draw_texture_rect(flight.texture,Rect2(rect.position+Vector2(6,8),Vector2(26,26)),false,Color(1,1,1,alpha))
		draw_string(font,rect.position+Vector2(37,26),"×"+str(flight.count),HORIZONTAL_ALIGNMENT_LEFT,46,13,Color(UI.TEXT,alpha))
		var arrival: float=visual.arrival
		if arrival>0.0:
			draw_arc(flight.to,18.0+9.0*arrival,0.0,TAU,28,Color(UI.ACCENT,arrival*0.85),2.0,true)
