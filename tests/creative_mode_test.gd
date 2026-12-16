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

func lobby(creative: bool):
	var w=load("res://game/main.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	if creative:
		w.network.mode_picker.select(1)
		w.network.mode_picker.item_selected.emit(1)
	check(w.creative_mode==creative,"mode selector")
	return w

func press_b(world) -> void:
	var event:=InputEventKey.new()
	event.keycode=KEY_B
	event.pressed=true
	world._input(event)

func run() -> void:
	# A private isolated test slot may already exist on a repeated run.
	var w=lobby(false)
	w.network.launch(false)
	var s=w.survival
	w.safe=0.0
	w.hurt_player(5)
	var state: Dictionary=w.rules.living("local")
	check(state.hp==w.rules.max_health("local")-5,"normal damage in survival")
	check(w.build_menu.catalog.tabs.size()==2,"survival only lists construction and paid furniture")
	check(not s.furniture.recipe_error("bed").is_empty(),"paid furniture in survival")
	check(w.build_error(w.player,"local",Vector2i(1,0),0,0).contains("insuficientes"),"paid construction in survival")
	check(s.save_world(false),"saved survival")
	var original:=FileAccess.get_sha256(STORE.SAVE)
	var old_save: Dictionary=STORE.inspect().best.record
	old_save.erase("creative")
	check(STORE.matches_slot(old_save,STORE.paths()) and not STORE.matches_slot(old_save,STORE.paths(true)),"old records remain exclusive to survival")
	w.free()
	await process_frame

	w=lobby(true)
	w.network.launch(false)
	w.player.set_physics_process(false)
	s=w.survival
	state=w.rules.living("local")
	for frame in 3: await physics_frame
	check(w.started and w.creative_mode and state.backpack_tier==3,"creative with large backpack")
	check(not w.starter_panel.visible and w.inventory.quick.visible,"creative on-foot HUD")
	w.safe=0.0
	w.hurt_player(500,"",false,"melee")
	s.tick(2.0)
	check(state.hp==w.rules.max_health("local") and s.hunger==100 and s.thirst==100,"creative protection and no hunger or thirst")
	var built:=false
	for cell in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
		if not w.build_error(w.player,"local",cell,0,0).is_empty(): continue
		var wood: int=state.wood
		var xp: int=state.xp
		w.try_build_piece(w.player,"local",cell,0,0)
		check(state.wood==wood and state.xp==xp and w.build_pieces.size()==1,"construction free without XP farming")
		check(not w.build_error(w.player,"local",cell,0,0).is_empty(),"collision still enforced")
		var piece=w.build_pieces[0]
		piece.set_health(piece.hp-10)
		check(w.maintain_piece(w.player,"local",piece,"repair_piece").contains("reparada"),"free repairs")
		check(w.maintain_piece(w.player,"local",piece,"material_1").contains("alterado"),"free material changes")
		built=true
		break
	check(built,"found free site")
	press_b(w)
	var menu=w.build_menu
	var catalog=menu.catalog
	check(menu.opened and menu.balance.text.contains("Sem custo") and catalog.structures.visible,"B opens creative structures")
	catalog.tabs[2].pressed.emit()
	await process_frame
	await process_frame
	check(catalog.grid.get_child_count()>30 and not catalog.structures.visible and catalog.scroll.visible,"resource cards")
	check(catalog.get_global_rect().end.y<=catalog.get_viewport_rect().end.y,"catalog fits viewport")
	var index: int=catalog.entries.find_custom(func(entry): return entry.key=="copper")
	var copper: int=state.copper
	catalog.grid.get_child(index).pressed.emit()
	check(state.copper==copper+32,"requested stack granted")
	catalog.tabs[3].pressed.emit()
	var count: int=state.tools.size()
	catalog.grid.get_child(3).pressed.emit()
	check(state.tools.size()==count+1 and state.tools.back().tier==3,"physical tool in inventory")
	catalog.tabs[1].pressed.emit()
	index=catalog.entries.find_custom(func(entry): return entry.key=="furniture_bed")
	catalog.grid.get_child(index).pressed.emit()
	check(not menu.opened and s.furniture.placement_kind=="bed","direct furniture placement")
	s.furniture.cancel_placement()
	var ground=w.get_node("NaturalTerrain")
	var placed:=false
	for at in [Vector3(0,0,3),Vector3(3,0,0),Vector3(-3,0,0),Vector3(0,0,-3)]:
		if s.furniture.place_piece("bed",{"normal":Vector3.UP,"position":at,"collider":ground}):
			placed=true
			break
	check(placed and state.wood==0,"place without owning furniture or wood")
	s.autosave=90.0
	s.tick(0.01)
	var slot:=STORE.inspect(STORE.paths(true))
	check(not slot.best.is_empty() and slot.best.record.creative,"creative autosave")
	check(FileAccess.get_sha256(STORE.SAVE)==original,"autosave preserved survival")
	check(s.save_world(false) and FileAccess.file_exists(STORE.paths(true)[3]),"independent backup")
	check(not STORE.save(s.read_save()).ok and FileAccess.get_sha256(STORE.SAVE)==original,"cross-mode write refused")
	w.free()
	await process_frame

	w=lobby(true)
	check(not w.network.resume_button.disabled,"can continue creative")
	w.network.resume_button.pressed.emit()
	check(w.started and w.creative_mode and w.build_pieces.size()==1,"creative structure restored")
	check(w.survival.furniture.pieces.size()==1 and w.rules.living("local").copper==copper+32,"creative inventory and furniture restored")
	check(FileAccess.get_sha256(STORE.SAVE)==original,"loading creative leaves survival untouched")
	w.free()
	await process_frame
	print("Creative checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
