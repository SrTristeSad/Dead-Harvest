extends SceneTree
## Headless offline test. Use -- --seed=26026 and an isolated XDG_DATA_HOME.
var failures: int = 0
var checks: int = 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	var data_root: String = OS.get_environment("XDG_DATA_HOME").replace("\\", "/")
	var user_path: String = OS.get_user_data_dir().replace("\\", "/")
	if not data_root.is_absolute_path() or not data_root.contains("/dead_harvest_checks/") or not user_path.begins_with(data_root + "/"):
		printerr("REFUSED: set XDG_DATA_HOME to an isolated absolute directory containing /dead_harvest_checks/.")
		quit(2)
		return
	call_deferred("run")

const STORE=preload("res://game/save_store.gd")
func settle() -> void:
	for i in 5: await process_frame

func click(control: Control) -> void:
	var rect:=control.get_global_rect()
	check(control.is_visible_in_tree() and root.get_visible_rect().encloses(rect),"visible button "+control.name+" "+str(rect))
	var motion:=InputEventMouseMotion.new()
	motion.position=rect.get_center()
	root.push_input(motion,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=motion.position
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)

func key(code: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)

func lobby():
	var scene=load("res://game/main.tscn").instantiate()
	root.add_child(scene)
	current_scene=scene
	scene.network.mode_picker.select(1)
	scene.network.mode_picker.item_selected.emit(1)
	return scene

func run() -> void:
	root.size=Vector2i(1022,574)
	var w=lobby()
	await settle()
	print("Logical UI ",root.get_visible_rect(),", window ",root.size)
	check(not w.settings_menu.menu_button.visible or not w.settings_menu.panel.visible,"menu only during play")
	w.network.world_name.text="Bosque"
	click(w.network.new_button)
	await settle()
	if not w.started:
		check(false,"create by mouse")
		quit(1)
		return
	var first: String=w.slot_id
	var files:=STORE.paths(true,first)
	check(not first.is_empty() and FileAccess.file_exists(files[0]),"first save")
	w.player.set_physics_process(false)
	key(KEY_E)
	await settle()
	var bag=w.inventory
	check(bag.opened and bag.inventory_craft.free_grid.visible,"E opens 2x2")
	check(root.get_visible_rect().encloses(bag.inventory_scroll.get_global_rect()),"inventory below grid in viewport")
	check(bag.inventory_scroll.get_global_rect().encloses(bag.carry_buttons[7].get_global_rect()),"quick slots in view")
	click(bag.buttons.basic_craft)
	await settle()
	check(bag.inventory_craft.picker.is_visible_in_tree(),"recipe book")
	check(root.get_visible_rect().encloses(bag.inventory_scroll.get_global_rect()),"inventory visible below recipe book")
	click(bag.buttons.catalog)
	await settle()
	var catalog=w.build_menu.catalog
	check(catalog.is_visible_in_tree() and catalog.page==4,"open all items from E")
	var pack: Dictionary=w.rules.living("local")
	for kind in w.RULES.CARRY.LIMITS:
		check(catalog.entries.any(func(entry):return entry.key==kind),"listed "+kind)
	catalog.search.text="Cobre"
	catalog.search.text_changed.emit("Cobre")
	await settle()
	var idx: int=catalog.entries.find_custom(func(entry):return entry.key=="copper")
	if idx>=0: click(catalog.grid.get_child(idx))
	check(pack.copper==32,"obtain material by mouse")
	click(catalog.tabs[3])
	await settle()
	var before: int=pack.tools.size()
	click(catalog.grid.get_child(3))
	check(pack.tools.size()==before+1,"get tool by mouse")
	click(catalog.tabs[0])
	await settle()
	click(w.build_menu.cabin)
	check(w.player.build_mode and w.player.cottage_plan,"cabin shortcut")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	await settle()
	check(w.settings_open() and w.settings_menu.menu_button.is_visible_in_tree(),"menu option")
	w.settings_menu.close()
	# Build on two naturally generated slopes, then load the named slot.
	var start: Vector3=w.player.position
	var sites: Array=[]
	for x in range(-24,25):
		if sites.size()==2: break
		for z in range(-24,25):
			var cell:=Vector2i(x,z)
			var at: Vector3=w.BUILD.center(cell)
			var limits: Vector2=w.SITE.terrain_range(w.terrain,cell)
			if limits.y<0.5 or limits.y-limits.x<0.2 or limits.y-limits.x>1.4: continue
			w.player.position=at+Vector3(0,limits.y+0.9,-5)
			if sites.is_empty():
				if not w.COTTAGE.error(w,cell,0,1).is_empty(): continue
				check(w.COTTAGE.build(w,cell,0,1).contains("construída"),"real hillside cottage")
			else:
				if not w.build_error(w.player,"local",cell,w.BUILD.TRIANGLE,2,0,2).is_empty(): continue
				check(w.try_build_piece(w.player,"local",cell,w.BUILD.TRIANGLE,2,0,2).contains("construída"),"real hillside triangular foundation")
				for form in [[w.BUILD.POST,1],[w.BUILD.POST,2],[w.BUILD.BEAM,2],[w.BUILD.HALF_WALL,2]]:
					check(w.try_build_piece(w.player,"local",cell,form[0],form[1],0,2).contains("construída"),"place metal frame "+str(form))
			var placed=w.piece_at(w.BUILD.key(cell,2,0))
			sites.append([cell,placed.kind,placed.turn,placed.material_kind,placed.base_y,placed.footing_depth])
			if sites.size()==2: break
	check(sites.size()==2,"two suitable natural slopes")
	w.player.position=start
	w.VEHICLE_CONTACT.take_hit(w,w.cars[0],100)
	w.cars[1].set_meta("fuel",0.0)
	w.VEHICLE_CONTACT.take_hit(w,w.cars[1],100)
	key(KEY_ESCAPE)
	await settle()
	click(w.settings_menu.menu_button)
	await settle()
	check(is_instance_valid(current_scene) and not current_scene.started,"settings saved and returned to menu")
	var digest:=FileAccess.get_sha256(files[0])
	w=current_scene
	w.network.mode_picker.select(1)
	w.network.mode_picker.item_selected.emit(1)
	w.network.world_name.text="Bosque"
	await settle()
	click(w.network.new_button)
	check(w.slot_id!=first and FileAccess.get_sha256(files[0])==digest,"duplicate name does not replace world")
	w.free()
	await settle()
	w=lobby()
	await settle()
	var index: int=w.network.slots.find_custom(func(slot): return slot.id==first)
	check(index>=0 and w.network.slots.size()>=2,"separate worlds in list")
	w.network.world_list.select(index)
	w.network.world_list.item_selected.emit(index)
	click(w.network.resume_button)
	check(w.started and w.slot_id==first and w.rules.living("local").copper==32,"selected world restored")
	check(w.cars[0].get_meta("burned",false) and w.cars[0].get_meta("integrity")==0,"burned wreck persisted")
	check(not w.cars[1].get_meta("burned",false) and w.cars[1].get_meta("integrity")==0,"dry vehicle persisted")
	for site in sites:
		var slab=w.piece_at(w.BUILD.key(site[0],2,0))
		check(is_instance_valid(slab) and slab.kind==site[1] and slab.turn==site[2] and slab.material_kind==site[3],"restored footing shape and material")
		check(is_instance_valid(slab) and is_equal_approx(slab.base_y,site[4]) and is_equal_approx(slab.footing_depth,site[5]),"restored slope elevation and depth")
		if site[1]==w.BUILD.TRIANGLE:
			for form in [[w.BUILD.POST,1],[w.BUILD.POST,2],[w.BUILD.BEAM,2],[w.BUILD.HALF_WALL,2]]:
				var member=w.piece_at(w.BUILD.key(site[0],form[0],form[1]))
				check(is_instance_valid(member) and member.kind==form[0] and member.turn==form[1] and member.material_kind==2 and is_equal_approx(member.base_y,site[4]),"saved frame "+str(form))
			check(w.supported(site[0],w.BUILD.BEAM,2,"local",0),"restored beam carries loads")
		if site[1]==2:
			var roof=w.piece_at(w.BUILD.key(site[0],w.BUILD.PITCHED_ROOF,0))
			check(is_instance_valid(roof) and is_equal_approx(roof.position.y,site[4]),"cottage roof remains at its original height")
	var dry=w.cars[1]
	var work=w.survival.furniture
	w.player.set_physics_process(false)
	w.player.position=dry.global_position+Vector3.RIGHT*3.0+Vector3.UP
	work.selected_car=dry
	work.open_storage(true)
	work.repair_body()
	check(dry.get_meta("integrity")==25,"dry wreck accepts body repairs")
	w.survival.close_market()
	w.free()
	print("Menu and world checks: ",checks," failures: ",failures)
	quit(1 if failures else 0)
