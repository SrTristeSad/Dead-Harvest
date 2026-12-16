extends SceneTree
const B=preload("res://game/build_layout.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		printerr("FAIL: ",label)
		failures+=1

func _initialize() -> void:
	call_deferred("run")

func button(which: MouseButton,down: bool=true,shift: bool=false) -> InputEventMouseButton:
	var event:=InputEventMouseButton.new()
	event.button_index=which
	event.pressed=down
	event.shift_pressed=shift
	return event

func run() -> void:
	root.size=Vector2i(1022,574)
	var w=load("res://game/main.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	w.set_physics_process(false)
	w.set_process(false)
	w.rules.survival_mode=true
	var pack: Dictionary=w.rules.join("local")
	w.survival=w.SURVIVAL.new()
	w.survival.world=w
	w.add_child(w.survival)
	w.make_hud()
	w.make_player()
	var f=w.survival.furniture
	var p=w.player
	p.set_physics_process(false)
	p.position=Vector3(12,1,15)
	pack.wood=24
	w.RULES.CARRY.sync(pack)
	w.refresh()
	var menu=w.build_menu
	var tools=menu.tools
	menu.open()
	for i in 4: await process_frame
	check(menu.level_buttons.size()==6 and root.get_visible_rect().encloses(menu.auto_snap.get_global_rect()),"six storeys and visible controls")
	check(menu.groups.size()==3 and menu.piece_buttons[B.STAIRS].visible,"stair page")
	menu.groups[1].pressed.emit()
	check(menu.piece_buttons[B.DOOR].visible and not menu.piece_buttons[B.STAIRS].visible,"wall page")
	menu.catalog.tabs[1].pressed.emit()
	check(menu.catalog.entries.size()==22 and menu.catalog.tabs.size()==2,"paid furniture only")
	menu.catalog.select_page(4)
	check(menu.catalog.page==1,"no free resource page")
	for entry in menu.catalog.entries:
		check(not f.recipe_cost(entry.key.trim_prefix("furniture_")).is_empty(),"recipe "+entry.key)
	var table_index: int=menu.catalog.entries.find_custom(func(e): return e.key=="furniture_table")
	menu.catalog.take(table_index)
	check(f.placement_kind=="table" and pack.wood==24,"preview before payment")
	f.cancel_placement()
	check(pack.wood==24,"cancel without charge")
	var cell:=Vector2i(3,3)
	var floor_piece=w.spawn_build_piece(cell,2,0,"local")
	var hit: Dictionary={"collider":floor_piece,"position":Vector3(12,0.18,12),"normal":Vector3.UP}
	await physics_frame
	check(f.place_piece("table",hit) and pack.wood==14,"paid table")
	if f.pieces.is_empty():
		quit(1)
		return
	var table: Dictionary=f.pieces[0]
	f.interact_existing(0)
	check(w.survival.market_open and f.chest_access() and f.storage_target_name=="Mesa","table opens storage")
	w.survival.close_market()
	check(f.transfer(pack,table.stock,"wood",2,true,f.storage_capacity("table"))==2,"deposit into table")
	check(not f.removal_error(table).is_empty(),"full table protected")
	p.camera.look_at(table.at+Vector3.UP*0.5)
	await physics_frame
	menu.open()
	menu.choose_tool(tools.MOVE)
	tools.target_tool(0.02)
	tools.handle(button(MOUSE_BUTTON_LEFT))
	tools.target_tool(0.02)
	check(f.moving_node==table.node,"aimed move")
	f.cancel_placement()
	check(table.at==hit.position and table.stock.wood==2,"move cancelled")
	f.begin_placement("table",false,table)
	f.placement_turn=1
	hit.position=Vector3(13,0.18,12)
	var dest: Vector3=f.placement(hit,"table",1)
	check(dest==hit.position and f.relocate(dest),"relocate and rotate")
	f.cancel_placement()
	check(table.at==hit.position and table.stock.wood==2 and pack.wood==12 and table.turn==1,"contents preserved without second payment")
	var saved: Dictionary=f.record()
	check(saved.pieces[0][1]==hit.position and saved.pieces[0][2].wood==2 and saved.pieces[0][8]==1,"save relocation")
	check(w.demolition_error(floor_piece).contains("móveis"),"floor protected")
	f.transfer(pack,table.stock,"wood",2,false,40)
	p.camera.look_at(table.at+Vector3.UP*0.5)
	await physics_frame
	menu.open()
	menu.choose_tool(tools.REMOVE)
	tools.target_tool(0.01)
	tools.handle(button(MOUSE_BUTTON_LEFT))
	tools.target_tool(0.25)
	tools.handle(button(MOUSE_BUTTON_LEFT,false))
	tools.target_tool(0.40)
	check(f.pieces.size()==1 and tools.elapsed==0,"short click cancelled")
	tools.handle(button(MOUSE_BUTTON_LEFT))
	tools.target_tool(0.51)
	check(f.pieces.is_empty() and pack.wood==19,"remove empty table and refund once")
	tools.target_tool(0.60)
	check(pack.wood==19,"no chain demolition")
	var door=w.spawn_build_piece(cell,B.DOOR,2,"local")
	p.position=Vector3(12,1,16.5)
	p.camera.look_at(door.position+Vector3.UP)
	await physics_frame
	menu.open()
	menu.choose_tool(tools.EDIT)
	tools.target_tool(0.02)
	tools.handle(button(MOUSE_BUTTON_LEFT))
	tools.target_tool(0.02)
	var editor=w.structure_menu
	check(editor.opened and editor.latch.is_visible_in_tree(),"edit door by mouse")
	for i in 4: await process_frame
	check(root.get_visible_rect().encloses(editor.demolition.get_global_rect()),"door menu fits")
	editor.latch.pressed.emit()
	check(w.renovation_request==[door,"lock_piece"],"lock targets selected door")
	w.renovation_request.clear()
	w.maintain_piece(p,"local",door,"lock_piece")
	check(door.locked and not w.demolition_error(door).is_empty(),"lock protects door")
	w.maintain_piece(p,"local",door,"lock_piece")
	menu.open()
	menu.choose(2)
	var turn: int=p.build_turn
	tools.handle(button(MOUSE_BUTTON_WHEEL_UP))
	tools.handle(button(MOUSE_BUTTON_WHEEL_UP,true,true))
	check(p.build_turn==(turn+1)%4 and p.build_level==1,"wheel and shift-wheel")
	tools.placement_status(p)
	w.sync_play_hud()
	for i in 4: await process_frame
	check(tools.visible and root.get_visible_rect().encloses(tools.get_global_rect()) and not w.inventory.quick.visible,"dock replaces hotbar")
	p.build_mode=false
	w.sync_play_hud()
	check(w.inventory.quick.visible,"normal HUD restored")
	# A continuous stair flight built with the same rules as the player.
	w.creative_mode=true
	var base:=Vector2i(-4,4)
	for i in 6:
		var current:=base+Vector2i.UP*i
		for level in range(i+1):
			p.position=B.center(current)+Vector3(0,1.1+level*B.HEIGHT,3.2)
			var result: String=w.try_build_piece(p,"local",current,2,0,level)
			check(result.contains("construída"),"floor %d/%d " % [i,level]+result)
			if level<i:
				for side in [1,3]:
					check(w.try_build_piece(p,"local",current,0,side,level).contains("construída"),"lateral support")
		if i<5:
			p.build_mode=true
			p.build_kind=B.STAIRS
			p.build_auto_snap=false
			w.place_selected_piece([current,B.STAIRS,0,i,0])
			check(p.build_level==i+1 and p.build_kind==2 and p.build_auto_snap,"floor selected after stairs "+str(i))
			p.build_kind=B.STAIRS
			w.place_selected_piece([current,B.STAIRS,0,i,0])
			check(p.build_kind==B.STAIRS,"occupied stairs do not advance placement")
		else:
			check(w.build_error(p,"local",current,B.STAIRS,0,i).contains("último"),"no dead-end flight beyond maximum")
	w.collider(w,Vector3.DOWN*0.5,Vector3(80,1,80))
	p.position=B.center(base)+Vector3(0,0.91,3.4)
	await physics_frame
	for step in 650:
		p.velocity=Vector3(0,-0.2,-3)
		if p.is_on_floor(): p.step_onto_building(Vector3(0,0,-0.05))
		p.move_and_slide()
		await physics_frame
		if p.position.z< -3.2: break
	check(p.position.y>14.9 and p.position.z< -3.2,"climb five flights without jumping "+str(p.position))
	check(w.SITE.floor_at(w,p.position)==5,"detect top storey")
	var top=w.piece_at(B.key(base+Vector2i.UP*5,2,0,5))
	if is_instance_valid(top):
		check(top.save_record()[3]==5,"save sixth storey")
		f.add_piece("bed",top.position+Vector3.UP*0.18)
		f.active_bed=f.pieces.size()-1
		await physics_frame
		check(f.respawn(Vector3.ZERO).y>14.9,"spawn next to upper bed")
	w.free()
	print("Workshop: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
