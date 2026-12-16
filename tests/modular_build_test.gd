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

func mouse(button: MouseButton,down: bool,point: Vector2) -> void:
	var event:=InputEventMouseButton.new()
	event.position=point
	event.button_index=button
	event.pressed=down
	root.push_input(event,true)

func run() -> void:
	root.size=Vector2i(1022,574)
	var w=load("res://game/main.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	w.set_physics_process(false)
	w.set_process(false)
	w.rules.survival_mode=true
	var pack: Dictionary=w.rules.join("local")
	w.make_hud()
	w.make_player()
	var actor=w.player
	actor.set_physics_process(false)
	actor.position=Vector3(12,0.9,6)
	pack.wood=30
	pack.backpack=true
	pack.backpack_tier=3
	w.RULES.CARRY.sync(pack)
	var menu=w.build_menu
	var wheel=menu.wheel
	menu.open()
	for i in 4: await process_frame
	check(menu.saw_buttons.size()==3 and root.get_visible_rect().encloses(menu.cabin.get_global_rect()),"controls fit embedded window")
	menu.prepare(5)
	check(pack.wood==20 and pack.part_plank==5,"five boards cost ten wood")
	check(BUILD.payment({"wood":14,"iron":2},pack)=={"wood":4,"part_plank":5,"iron":2},"mixed payment")
	var cell:=Vector2i(3,3)
	menu.choose(2)
	w.started=true
	mouse(MOUSE_BUTTON_RIGHT,true,Vector2.ZERO)
	check(menu.opened and wheel.visible and not menu.panel.visible,"right mouse opens wheel while building")
	for i in wheel.KINDS.size():
		check(wheel.sector_at(wheel.point_for(i))==i,"wheel sector "+str(i))
	check(wheel.sector_at(wheel.center())==-1 and root.get_visible_rect().encloses(wheel.chip(2)),"wheel fits and center is safe")
	mouse(MOUSE_BUTTON_WHEEL_DOWN,true,wheel.point_for(1))
	check(menu.material==1,"scroll material")
	await process_frame
	mouse(MOUSE_BUTTON_RIGHT,false,wheel.point_for(1))
	check(not menu.opened and actor.build_kind==0 and actor.build_material==1,"release selects stone wall")
	mouse(MOUSE_BUTTON_RIGHT,true,wheel.center())
	mouse(MOUSE_BUTTON_RIGHT,false,wheel.center())
	mouse(MOUSE_BUTTON_LEFT,true,wheel.chip(0).get_center())
	mouse(MOUSE_BUTTON_LEFT,true,wheel.point_for(2))
	check(actor.build_mode and actor.build_kind==BUILD.DOOR and actor.build_material==0 and not menu.opened,"click chooses wooden door")
	w.started=false
	check(w.try_build_piece(actor,"local",cell,2,0).contains("construída") and pack.part_plank==2 and pack.wood==20,"foundation uses prepared planks first")
	check(w.try_build_piece(actor,"local",cell,2,0)=="Encaixe ocupado" and pack.part_plank==2 and pack.wood==20,"no cost on invalid foundation")
	await physics_frame
	await physics_frame
	actor.camera.look_at(Vector3(13.8,0.18,12))
	check(w.aimed_build_cell(0,0,0)==cell and actor.build_turn==3,"aim follows east edge")
	check(w.aimed_build_cell(2,0,0)==cell+Vector2i.RIGHT,"extend floor")
	check(w.try_build_piece(actor,"local",cell,0,0).contains("construída") and pack.part_plank==0 and pack.wood==16,"mixed build deducted once")
	await physics_frame
	await physics_frame
	actor.camera.look_at(Vector3(13.65,1.25,9.89))
	check(w.aimed_build_cell(BUILD.DOOR,0,0)==cell and actor.build_turn==3,"wall end wraps onto foundation")
	actor.build_auto_snap=false
	actor.build_turn=1
	w.aimed_build_cell(BUILD.DOOR,1,0)
	check(actor.build_turn==1,"manual rotation preserved")
	actor.build_auto_snap=true
	actor.camera.look_at(Vector3(12,0.38,9.89))
	check(w.aimed_build_cell(2,0,0)==cell+Vector2i.UP,"aim below wall to extend")
	check(GUIDE.free_edge(w,Vector3(13.6,0,10.2),cell,0,0)==3,"corner avoids occupied edge")
	check(GUIDE.free_edge(w,Vector3(12,0,10.2),cell,0,0)==0,"center never jumps to opposite wall")
	var wall=w.piece_at(BUILD.key(cell,0,0))
	wall.set_health(75)
	w.spawn_build_piece(cell,0,1,"local")
	var roof=w.spawn_build_piece(cell,3,0,"local")
	var editor=w.structure_menu
	check(editor.open(wall) and editor.forms.visible,"wall remodeling accessible")
	for i in 4: await process_frame
	check(root.get_visible_rect().encloses(editor.demolition.get_global_rect()),"remodel menu fits")
	editor.form_buttons[3].pressed.emit()
	check(w.renovation_request==[wall,"shape_11"],"menu pins target")
	w.renovation_request.clear()
	check(w.maintain_piece(actor,"local",wall,"shape_11").contains("editada"),"wall becomes window")
	var window=w.piece_at(BUILD.key(cell,0,0))
	check(window.kind==BUILD.WINDOW and window.hp==70 and pack.wood==14 and roof in w.build_pieces,"window keeps condition and roof")
	check(w.maintain_piece(actor,"local",window,"shape_9").contains("editada") and pack.wood==10,"door costs recipe difference")
	var door=w.piece_at(BUILD.key(cell,0,0))
	door.set_locked(true)
	check(w.maintain_piece(actor,"local",door,"shape_0").contains("destranque") and pack.wood==10,"locked door protected")
	door.set_locked(false)
	pack.wood=0
	check(w.maintain_piece(actor,"local",door,"shape_0")=="Materiais insuficientes","not enough resources")
	w.creative_mode=true
	check(w.maintain_piece(actor,"local",door,"shape_1").contains("editada") and pack.wood==0,"creative free remodel")
	w.creative_mode=false
	pack.part_plank=30
	actor.position=Vector3(24,0.9,6)
	check(w.COTTAGE.build(w,Vector2i(6,3),0,0).contains("construída") and pack.part_plank==0,"whole cottage accepts prepared boards")
	# Target the top of the steps from the lower room.
	var stair_cell:=Vector2i(9,3)
	var landing:=stair_cell+Vector2i.UP
	actor.position=Vector3(36,0.9,15)
	w.spawn_build_piece(stair_cell,BUILD.STAIRS,0,"local")
	w.spawn_build_piece(landing,0,1,"local")
	w.spawn_build_piece(landing,0,3,"local")
	await physics_frame
	await physics_frame
	actor.camera.look_at(Vector3(36,2.70,10.4))
	check(w.aimed_build_cell(2,0,1)==landing,"aim at stair top to snap landing")
	pack.wood=6
	w.spawn_build_piece(stair_cell,0,1,"local")
	w.spawn_build_piece(stair_cell,0,3,"local")
	check(w.build_error(actor,"local",stair_cell,2,0,1).contains("escada"),"cannot cap stairwell")
	pack.wood=6
	check(w.try_build_piece(actor,"local",landing,2,0,1).contains("construída"),"supported landing can be built")
	print("Modular build checks: ",checks,", failures: ",failures)
	w.queue_free()
	await process_frame
	quit(1 if failures else 0)
