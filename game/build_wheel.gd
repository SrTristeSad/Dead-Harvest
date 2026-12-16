extends Control
## House palette. Geometry and hit testing use the same angle and radius.
const BUILD=preload("res://game/build_layout.gd")
const UI=preload("res://game/ui_identity.gd")
const KINDS:=[2,0,BUILD.DOOR,BUILD.WINDOW,1,BUILD.STAIRS,4,3,BUILD.PITCHED_ROOF,BUILD.TRIANGLE,BUILD.DIAGONAL,BUILD.POST,BUILD.BEAM,BUILD.HALF_WALL]
const NAMES:=["Fundação","Parede","Porta","Janela","Entrada","Escada","Rampa","Teto","Telhado","Triângulo","Diagonal","Pilar","Viga","Mureta"]
const STEP:=TAU/14.0
const INNER:=102.0
const OUTER:=252.0
var menu
func piece_label(index: int) -> String:
	if menu.floor_level>0 and KINDS[index]==2: return "Piso"
	return NAMES[index]

var hover:=-1
var material_hover:=-1

func setup(host) -> void:
	menu=host
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func center() -> Vector2:
	return size*0.5-Vector2(0,23)

func sector_at(point: Vector2) -> int:
	var v:=point-center()
	if v.length()<INNER or v.length()>OUTER+12.0: return -1
	return posmod(roundi((v.angle()+PI/2)/STEP),KINDS.size())

func chip(i: int) -> Rect2:
	return Rect2(center()+Vector2((i-1)*134-64,268),Vector2(128,37))

func point_for(i: int) -> Vector2:
	return center()+Vector2.UP.rotated(i*STEP)*181.0

func open() -> void:
	hover=-1
	material_hover=-1
	show()
	queue_redraw()
	if DisplayServer.get_name()!="headless": get_viewport().warp_mouse(center())

func track(point: Vector2) -> void:
	var current:=sector_at(point)
	var material:=-1
	for i in 3:
		if chip(i).has_point(point): material=i
	if hover!=current or material_hover!=material:
		hover=current
		material_hover=material
		queue_redraw()

func handle(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		track(event.position)
		return true
	if not event is InputEventMouseButton: return false
	track(event.position)
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		menu.select_material(posmod(menu.material+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),3))
		queue_redraw()
	elif (event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed):
		if material_hover>=0:
			menu.select_material(material_hover)
			queue_redraw()
		elif hover>=0:
			menu.choose(KINDS[hover])
		elif event.button_index==MOUSE_BUTTON_LEFT: menu.show_catalog()
	return true

func caption(at: Vector2,value: String,pixels: int,color: Color) -> void:
	var font:=ThemeDB.fallback_font
	var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	draw_string(font,at+Vector2(-width*0.5,pixels*0.34),value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

# Small line illustrations for the building parts. No scene or texture loads.
func icon(at: Vector2,kind: int,ink: Color) -> void:
	var lines: Array=[]
	match kind:
		0,1,BUILD.DOOR,BUILD.WINDOW:
			lines=[[-21,16,-21,-16],[-21,-16,21,-16],[21,-16,21,16]]
			if kind in [1,BUILD.DOOR]:
				lines.append_array([[-21,16,-10,16],[-10,16,-10,-9],[-10,-9,10,-9],[10,-9,10,16],[10,16,21,16]])
				if kind==BUILD.DOOR:
					lines.append([-10,16,10,16])
					draw_circle(at+Vector2(5,4),2.0,ink)
			else:
				lines.append([-21,16,21,16])
				if kind==BUILD.WINDOW:
					draw_rect(Rect2(at-Vector2(12,8),Vector2(24,16)),ink,false,2.0)
					lines.append([0,-8,0,8])
				else: lines.append_array([[-21,-5,21,-5],[-21,5,21,5]])
		2,3:
			lines=[[0,-12,23,-2],[23,-2,0,8],[0,8,-23,-2],[-23,-2,0,-12],[-23,-2,-23,4],[-23,4,0,14],[0,14,23,4],[23,4,23,-2],[0,8,0,14]]
			if kind==3: lines.append_array([[-21,4,-21,14],[21,4,21,14]])
			else: lines.append_array([[-12,-7,11,3],[-11,3,12,-7]])
		BUILD.TRIANGLE: lines=[[-21,-10,21,-10],[21,-10,-21,14],[-21,14,-21,-10],[-15,-10,-15,-4],[-15,-4,-21,-4]]
		BUILD.POST: lines=[[-10,-15,10,-15],[-10,15,10,15],[-6,-15,-6,15],[6,-15,6,15],[-7,-9,7,-9],[-7,9,7,9]]
		BUILD.BEAM: lines=[[-20,-12,20,-12],[-20,-4,20,-4],[-20,-12,-20,-4],[20,-12,20,-4],[-16,-4,-16,14],[16,-4,16,14]]
		BUILD.HALF_WALL: lines=[[-19,0,19,0],[-19,7,19,7],[-19,14,19,14],[-19,0,-19,14],[19,0,19,14],[-19,-7,-19,-12],[19,-7,19,-12],[-19,-12,-10,-12],[10,-12,19,-12]]
		BUILD.DIAGONAL: lines=[[-19,17,-19,-4],[-19,-4,19,-17],[19,-17,19,4],[19,4,-19,17],[-19,6,19,-7]]
		BUILD.STAIRS:
			for j in 4:
				var x:=j*10-20
				var y:=16-j*8
				lines.append([x,y,x,y-8])
				lines.append([x,y-8,x+10,y-8])
			lines.append([-12,16,20,-10])
		4: lines=[[-21,14,21,-14],[21,-14,21,14],[21,14,-21,14]]
		BUILD.PITCHED_ROOF: lines=[[-24,7,0,-13],[0,-13,24,7],[-18,3,-18,13],[-18,13,18,13],[18,13,18,3]]
	for line in lines:
		draw_line(at+Vector2(line[0],line[1]),at+Vector2(line[2],line[3]),ink,2.3,true)

func _draw() -> void:
	if not is_instance_valid(menu): return
	var c:=center()
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.012,0.032,0.024,0.60))
	draw_circle(c,OUTER+4,Color("121e19"),true,-1,true)
	var pack: Dictionary=menu.world.rules.living("local")
	for i in KINDS.size():
		var vertices:=PackedVector2Array()
		for j in 19: vertices.append(c+Vector2.UP.rotated(STEP*(i-0.49+j*0.98/18))*OUTER)
		for j in range(18,-1,-1): vertices.append(c+Vector2.UP.rotated(STEP*(i-0.49+j*0.98/18))*INNER)
		var active:=i==hover
		var kind: int=KINDS[i]
		var selected: bool=kind==menu.last_selection
		draw_colored_polygon(vertices,UI.ACCENT if active else (Color("455341") if selected else Color("27382f")))
		var ink:=UI.INK if active else UI.TEXT
		var at:=point_for(i)
		icon(at-Vector2(0,11),kind,ink if active else UI.ACCENT)
		caption(at+Vector2(0,20),piece_label(i),13,ink)
	draw_circle(c,INNER-3,UI.INK,true,-1,true)
	if hover>=0:
		var kind: int=KINDS[hover]
		var bill:=BUILD.payment(BUILD.material_costs(kind,menu.material),pack)
		var free: bool=menu.world.creative_mode
		var ok: bool=free or BUILD.affords(bill,pack)
		caption(c+Vector2(0,-42),BUILD.MATERIAL_NAMES[menu.material].to_upper(),13,UI.ACCENT)
		caption(c+Vector2(0,-13),"Meia parede" if kind==BUILD.HALF_WALL else piece_label(hover),17,UI.TEXT)
		var price: String="Livre" if free else BUILD.resource_text(bill)
		caption(c+Vector2(0,14),price,12 if price.length()>22 else 14,UI.MUTED)
		caption(c+Vector2(0,43),"Selecionar" if ok else "Falta material",14,Color("87dfb2") if ok else Color("ffa28b"))
	else:
		caption(c+Vector2(0,-27),"CONSTRUÇÃO",18,UI.ACCENT)
		caption(c,"Térreo" if menu.floor_level==0 else "Andar %d" % (menu.floor_level+1),15,UI.TEXT)
		caption(c+Vector2(0,28),"B  •  Catálogo",14,UI.MUTED)
	for i in 3:
		var rect:=chip(i)
		var chosen: bool=i==menu.material
		draw_style_box(UI.panel_style(UI.ACCENT if chosen else UI.PANEL,UI.TEXT if i==material_hover else UI.EDGE,4,6),rect)
		caption(rect.get_center(),BUILD.MATERIAL_NAMES[i],15,UI.INK if chosen else UI.TEXT)
	caption(c+Vector2(0,330),"Solte ou clique para escolher    •    Roda do mouse troca material    •    Esc volta",14,UI.TEXT)
