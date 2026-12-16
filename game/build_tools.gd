extends PanelContainer
## Aiming, feedback and short holds belong to the active local building tool.
## Only the world and furniture services can change inventory or geometry.
const B=preload("res://game/build_layout.gd")
const UI=preload("res://game/ui_identity.gd")
const GUIDE=preload("res://game/build_placement.gd")
const HOLD_SECONDS:=0.5
const EDIT:="Reformar"
const MOVE:="Mover móvel"
const REMOVE:="Desmontar"
const WIRES:="Fios"
const PIPES:="Canos"
var origin: Node3D
var unlink:=false
var mode:=""
var world
var heading:=Label.new()
var detail:=Label.new()
var help:=Label.new()
var progress:=ProgressBar.new()
var focus:=preload("res://game/interaction_highlight.gd").new()
var pinned: Node3D
var elapsed:=0.0
var pressed:=false
var checked_piece: Node3D
var blocked:=""
var check_left:=0.0

func setup(w) -> void:
	world=w
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	offset_left=-352
	offset_right=352
	offset_top=-118
	offset_bottom=-14
	add_theme_stylebox_override("panel",UI.panel_style(Color("14221af5"),UI.EDGE,12,9))
	var column:=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.alignment=BoxContainer.ALIGNMENT_CENTER
	for label in [heading,detail,help]:
		column.add_child(label)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",17 if label==heading else (15 if label==detail else 13))
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_color_override("font_color",UI.ACCENT)
	help.add_theme_color_override("font_color",UI.MUTED)
	column.add_child(progress)
	progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	progress.custom_minimum_size.y=5
	progress.show_percentage=false
	progress.max_value=HOLD_SECONDS
	progress.step=0.001
	progress.add_theme_stylebox_override("fill",UI.panel_style(Color("ff9876"),Color.TRANSPARENT,0,2,0))
	progress.add_theme_stylebox_override("background",UI.panel_style(UI.EDGE,Color.TRANSPARENT,0,2,0))
	progress.hide()
	hide()

func cancel_press() -> void:
	pinned=null
	elapsed=0.0
	pressed=false
	progress.value=0
	progress.hide()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: cancel_press()

func select(value: String) -> void:
	cancel_press()
	focus.clear()
	origin=null
	mode=value
	checked_piece=null
	hide()

func display(title: String,note: String,controls: String,ok: bool) -> void:
	heading.text=title
	detail.text=note
	var tone:=Color("a3eac2") if ok else Color("ffad91")
	if detail.get_theme_color("font_color")!=tone: detail.add_theme_color_override("font_color",tone)
	help.text=controls
	show()

func handle(event: InputEventMouseButton) -> bool:
	var p=world.player
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
		if mode.is_empty():
			var step:=1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
			if event.shift_pressed:
				if not p.cottage_plan: p.build_level=clampi(p.build_level+step,0,B.MAX_LEVEL)
			else:
				p.build_turn=posmod(p.build_turn+step,4)
				p.build_auto_snap=false
		return true
	if event.button_index!=MOUSE_BUTTON_LEFT or mode.is_empty(): return false
	if event.pressed:
		cancel_press()
		unlink=event.shift_pressed
		pinned=focus.focused
		pressed=is_instance_valid(pinned)
	elif mode==REMOVE: cancel_press()
	return true

func tick(dt: float) -> void:
	var p=world.player
	if world.gameplay_ui_open() or is_instance_valid(p.car) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or world.rules.living("local").is_empty():
		cancel_press()
		focus.clear()
		hide()
		return
	if not p.build_mode:
		if not mode.is_empty(): select("")
		if world.furniture_placement_active():
			var f=world.survival.furniture
			var title: String=("Mover" if f.moving_node!=null else "Instalar")+"   •   "+str(f.LABELS["furniture_"+f.placement_kind])
			display(title,f.placement_status,"Clique  Confirmar     •     Roda  Girar     •     B  Catálogo     •     Direito ou Esc  Cancelar",f.placement_ok)
		else: hide()
		return
	if mode in [WIRES,PIPES]: network_tool()
	elif mode.is_empty(): placement_status(p)
	else: target_tool(dt)

func placement_status(p) -> void:
	var kind: int=p.build_kind
	var level: int=p.build_level
	var storey: String="Térreo" if level==0 else "%dº andar" % (level+1)
	var part: String="Cabana" if p.cottage_plan else B.display_name(kind,level)
	var title: String="%s   /   %s   •   %s   •   %s" % [storey,part,B.MATERIAL_NAMES[p.build_material],"Encaixe" if p.build_auto_snap else "Manual"]
	var pack: Dictionary=world.rules.living("local")
	var cost:=GUIDE.material_text(kind,pack,p.build_material)
	if p.cottage_plan: cost=B.resource_text(B.payment(world.COTTAGE.cost(p.build_material),pack))
	if world.creative_mode: cost="Livre"
	var note: String=world.build_preview_error
	var valid:=note.is_empty()
	if valid:
		note="Local livre"
		if kind in [4,B.STAIRS]: note="A saída fica à frente do último degrau"
		elif kind==B.BEAM: note="Ligar pilares"
		if not world.build_stability_text.is_empty() and kind not in [4,B.STAIRS]:
			note=world.build_stability_text
		if is_instance_valid(world.build_preview) and world.build_preview.footing_depth>0.04:
			note="Fundação nivelada • %.2f m" % world.build_preview.footing_depth
	display(title,cost+"    |    "+note,"Clique  Colocar   •   Roda  Girar   •   R  Encaixar   •   Z / X  Andar   •   Direito  Peças   •   B  Menu   •   Esc  Sair",valid)

func target_tool(dt: float) -> void:
	var target: Dictionary=world.local_interaction_target(B.MAINTENANCE_REACH)
	var subject: Node3D
	var part:=""
	var note:=""
	var error:=""
	var furniture: Dictionary={}
	var f=world.survival.furniture if is_instance_valid(world.survival) else null
	if target.get("kind")=="piece" and mode!=MOVE and target.node.builder_id=="local":
		subject=target.node
		part=B.display_name(subject.kind,subject.level)+"  •  "+B.MATERIAL_NAMES[subject.material_kind]
		if mode==REMOVE:
			# This dependency scan is costlier than the aim ray. The actual
			# demolition always revalidates the pinned piece independently.
			check_left-=dt
			if not is_instance_valid(checked_piece) or checked_piece!=subject or check_left<=0:
				checked_piece=subject
				check_left=0.2
				blocked=world.demolition_error(subject)
			error=blocked
			note="Recupera "+B.resource_text(B.dismantle_yield(subject.kind,subject.material_kind,subject.hp))
		else: note="Clique para reparar, trocar o material ou editar a abertura"
	elif target.get("kind")=="furniture" and mode!=EDIT and f!=null:
		var index: int=f.aimed_index(target.hit)
		if index>=0 and index<f.pieces.size():
			furniture=f.pieces[index]
			subject=furniture.node
			part=f.LABELS["furniture_"+furniture.kind]
			error=f.move_error(furniture)
			if mode==REMOVE:
				if error.is_empty(): error=f.removal_error(furniture)
				note="Recupera "+B.resource_text(f.recovery(furniture.kind))
			else: note="Clique para mudar de lugar com o conteúdo"
	focus.overlay.albedo_color=Color(1,0.25,0.13,0.32) if mode==REMOVE else Color(0.25,0.92,0.71,0.32)
	focus.focus(subject)
	if not is_instance_valid(subject):
		cancel_press()
		part="Mire em uma peça sua" if mode==EDIT else ("Mire em um móvel seu" if mode==MOVE else "Mire em uma peça ou móvel seu")
		note="Aproxime-se a até 4,5 m"
	elif not is_instance_valid(pinned) or pinned!=subject:
		cancel_press()
	var action: String="Segure o clique por 0,5 s" if mode==REMOVE else "Clique para selecionar"
	display(mode.to_upper()+"   /   "+part,note if error.is_empty() else error,action+"    •    B  Catálogo    •    Direito  Roda de peças    •    Esc  Sair",error.is_empty())
	if not pressed: return
	if not error.is_empty():
		cancel_press()
		return
	if mode==REMOVE:
		elapsed+=dt
		progress.show()
		progress.value=elapsed
		if elapsed<HOLD_SECONDS: return
		cancel_press()
		if furniture.is_empty():
			world.message(world.maintain_piece(world.player,"local",subject,"dismantle_piece"))
		else: f.dismantle(subject)
		focus.clear()
		world.refresh()
	elif mode==EDIT:
		cancel_press()
		if not world.structure_menu.open(subject): world.message("Aproxime-se da peça")
	else:
		cancel_press()
		if f.begin_placement(furniture.kind,false,furniture): select("")

func network_tool() -> void:
	var f=world.survival.furniture
	var electric:=mode==WIRES
	var target: Dictionary=world.local_interaction_target(B.MAINTENANCE_REACH)
	var item: Dictionary={}
	if target.get("kind")=="furniture":
		var index: int=f.aimed_index(target.hit)
		if index>=0 and index<f.pieces.size(): item=f.pieces[index]
	var source: Dictionary=f.water_piece_at(origin.position) if is_instance_valid(origin) else {}
	var first:=source.is_empty()
	var label: String=("Gerador ou interruptor" if electric else "Bomba, coletor ou reservatório") if first else "Selecione o destino"
	var action: String="Clique na origem" if first else "Clique no destino"
	var error: String=""
	var valid:=not item.is_empty()
	if valid:
		label=f.LABELS["furniture_"+item.kind]
		if first:
			var output: bool=item.kind in f.POWER.OUTPUTS if electric else f.WATER_NETWORK.source_kind(item.kind)
			if not output: action="Escolha a origem primeiro"
			if electric and item.kind in f.POWER.INPUTS: action+="  •  "+f.power_status(item)
			if not electric and f.WATER_NETWORK.capacity(item.kind)>0: action+="  •  "+str(item.stock.get("water",0))+" água"
		else:
			label=f.LABELS["furniture_"+source.kind]+" → "+label+"   %.1f m" % source.at.distance_to(item.at)
			if electric: error=f.POWER.wire_error(source,item)
			elif not f.WATER_NETWORK.can_connect(source,item): error="Conexão incompatível ou acima de 6 m"
			elif item.has("pipe_source"): error="Já existe uma entrada"
			elif not f.water_pipe_clear(source,item): error="Caminho bloqueado"
	var pack: Dictionary=world.rules.living("local")
	var stock: String="Livre" if world.creative_mode else ("%d fios" % pack.get("wire",0) if electric else "%d kits" % pack.get("pipe_kit",0))
	focus.overlay.albedo_color=Color(0.9,0.57,0.15,0.38) if electric else Color(0.15,0.69,0.92,0.38)
	focus.focus(item.get("node"))
	display(mode.to_upper()+"   /   "+label,stock+"    •    "+(action if error.is_empty() else error),"Clique  Conectar     •     Shift + clique  Retirar entrada     •     B  Menu     •     Esc  Sair",error.is_empty())
	if not pressed: return
	var same: bool=valid and is_instance_valid(pinned) and pinned==item.node
	cancel_press()
	if not same: return
	if first and not unlink:
		if (electric and item.kind in f.POWER.OUTPUTS) or (not electric and f.WATER_NETWORK.source_kind(item.kind)): origin=item.node
		else: world.message("Primeiro escolha a origem da conexão")
		return
	var result: String=f.utility_link(source,item,electric,unlink)
	world.message(result)
	if unlink or item.has("wire_source" if electric else "pipe_source"): origin=null
