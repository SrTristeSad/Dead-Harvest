extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
const GUIDE = preload("res://game/build_placement.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var cell := Vector2i(3,3)
	var center: Vector3=BUILD.center(cell)
	for turn in range(4):
		var normal: Vector2i=BUILD.edge(Vector2i.ZERO,turn)
		var delta:=Vector3(normal.x,0,normal.y)
		check(GUIDE.snap_on_slab(center,0,turn,0,cell,2,0)==cell,"center chooses selected edge")
		check(GUIDE.snap_on_slab(center+delta*1.8,9,turn,0,cell,2,0)==cell,"near selected edge")
		var other: Vector2i=GUIDE.snap_on_slab(center-delta*1.8,9,turn,0,cell,2,0)
		check(other==cell-normal,"opposite edge chooses adjacent cell")
		check(BUILD.key(other,9,turn,0)==BUILD.key(cell,9,posmod(turn+2,4),0),"opposite edge shared key")
		check(GUIDE.snap_on_slab(center,0,turn,1,cell,3,0)==cell,"roof supports upper wall snap")
		check(GUIDE.snap_on_slab(center+delta*1.8,2,turn,1,cell,3,0)==cell+normal,"extend upper slab")
		check(GUIDE.snap_on_slab(center+delta*1.8,4,turn,0,cell,2,0)==cell,"ramp stays on aimed slab")
		for kind in range(BUILD.NAMES.size()):
			var lines: PackedVector3Array=GUIDE.guide_lines(cell,kind,turn,0)
			check(lines.size()>=8 and lines.size()%2==0,"guide line pairs")
			for point in lines: check(point.is_finite(),"finite guide vertex")
	check(BUILD.nearest_edge_turn(center+Vector3(1.8,0,0),cell,0)==3,"auto snaps east edge")
	check(BUILD.nearest_edge_turn(center+Vector3(0,0,-1.8),cell,2)==0,"auto snaps north edge")
	check(BUILD.nearest_edge_turn(center,cell,1)==1,"center preserves rotation")
	check(BUILD.is_wall(BUILD.WINDOW) and BUILD.valid(cell,BUILD.WINDOW,0,1),"window supports upper storeys")
	check(GUIDE.costs(0,1)=={"stone":12,"wood":2},"stone costs differ from wood")
	check(GUIDE.costs(0,2)=={"iron":8,"wood":2},"metal costs differ from wood")
	check(GUIDE.costs(0,0)=={"wood":8},"old wood costs retained")
	check(GUIDE.costs(8)=={"wood":10,"iron":6,"copper":4},"electric fence exact costs")
	check(GUIDE.costs(BUILD.REINFORCED_DOOR)=={"wood":18,"iron":10},"reinforced door exact costs")
	check(GUIDE.material_text(8,{"wood":2,"iron":3})=="madeira 2/10 | ferro 3/6 | cobre 0/4","all material quantities displayed")
	check(GUIDE.support_text(3,0,1,false).contains("1/2"),"roof support counter")
	check(GUIDE.support_text(0,1,0,true).contains("presente"),"upper wall support status")
	check(GUIDE.preview_text(0,0,{"wood":8},0,true,"Encaixe ocupado").contains("Não pode construir: Encaixe ocupado"),"invalid explanation")
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.rules.survival_mode=true
	var p: Dictionary=world.rules.join("local")
	world.make_hud()
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(12,0.9,6)
	await physics_frame
	await physics_frame
	p.wood=80
	check(world.build_error(world.player,"local",cell,3,0,0).contains("duas paredes"),"unsupported roof rejected")
	var before: int=int(p.wood)
	check(not world.try_build_piece(world.player,"local",cell,3,0,0).contains("construída"),"invalid placement rejected by authority")
	check(p.wood==before and world.build_pieces.is_empty(),"invalid placement free")
	check(world.try_build_piece(world.player,"local",cell,0,0,0).contains("construída"),"first actual wall")
	check(world.roof_supports(cell,"local",0)==1,"one wall supports count")
	check(world.try_build_piece(world.player,"local",cell,0,1,0).contains("construída"),"second actual wall")
	check(world.roof_supports(cell,"local",0)==2,"two wall supports count")
	check(world.try_build_piece(world.player,"local",cell,3,0,0).contains("construída"),"supported actual roof")
	check(world.build_pieces.size()==3 and p.wood==56,"each piece charged once")
	check(world.build_error(world.player,"local",cell,2,0,1)=="Encaixe ocupado","upper floor shares roof slab")
	check(world.supported(cell,0,2,"local",1),"upper wall supported by roof")
	var roof=world.piece_at(BUILD.key(cell,3,0,0))
	check(is_instance_valid(roof) and roof.save_record().slice(0,4)==[cell,3,0,0],"existing save record preserved")
	world.update_build_guide(cell,3,0,0,true)
	var mesh: Mesh=world.build_guide.mesh
	check(world.build_guide.visible and mesh.get_surface_count()==1,"actual guide rendered as mesh")
	world.update_build_guide(cell,3,0,0,false)
	check(world.build_guide.mesh==mesh and world.build_guide_material.albedo_color==GUIDE.INVALID_COLOR,"guide recolors without rebuild")
	world.update_build_guide(cell+Vector2i(1,0),3,0,0,true)
	check(world.build_guide.mesh!=mesh and world.build_guide_material.albedo_color==GUIDE.VALID_COLOR,"guide moves when cell changes")
	world.hide_build_preview()
	check(not world.build_guide.visible,"guide hides with preview")
	world.destroy_build_piece(world.piece_at(BUILD.key(cell,0,0,0)))
	check(world.build_pieces.size()==1 and not is_instance_valid(world.piece_at(BUILD.key(cell,3,0,0))),"unsupported roof collapses as before")
	# A masonry window can replace the removed wall in the same edge slot.
	p.stone=30
	p.iron=30
	var wood_before: int=int(p.wood)
	check(world.try_build_piece(world.player,"local",cell,BUILD.WINDOW,0,0,1).contains("construída"),"stone window placed")
	var window=world.piece_at(BUILD.key(cell,BUILD.WINDOW,0))
	check(window.material_kind==1 and window.hp==BUILD.max_health(BUILD.WINDOW,1),"masonry strength")
	check(p.stone==15 and p.wood==wood_before-2,"stone window paid exact materials")
	check(window.save_record().size()==9 and window.save_record()[8]==1,"material in compatible optional save field")
	var duplicate_cost: int=int(p.stone)
	check(not world.try_build_piece(world.player,"local",cell,BUILD.WINDOW,0,0,1).contains("construída") and p.stone==duplicate_cost,"occupied slot does not charge")
	check(world.roof_supports(cell,"local",0)==2,"window supports roof like a wall")
	var menu=world.build_menu
	menu.open()
	check(menu.opened and world.gameplay_ui_open(),"construction palette owns mouse input")
	menu.select_material(2)
	menu.select_level(0)
	check(menu.piece_buttons[0].text.contains("ferro") and menu.piece_buttons[8].disabled,"metal costs and special-defense restrictions")
	menu.choose(BUILD.DOOR)
	check(not menu.opened and world.player.build_mode and world.player.build_material==2 and world.player.build_kind==BUILD.DOOR,"one click selects exact piece and material")
	world.player.build_mode=false
	world.free()
	await process_frame
	print("Construction placement 0.78 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
