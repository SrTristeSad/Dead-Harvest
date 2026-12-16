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

func new_world(resume: bool):
	var world = load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	world.resume_requested = resume
	if is_instance_valid(world.network.lobby):
		world.network.lobby.queue_free()
	world.start_match(false)
	return world

const FREE=preload("res://game/free_craft.gd")
const PARTS=preload("res://game/recipe_parts.gd")
const RECYCLING=preload("res://game/recycling.gd")

func run() -> void:
	var w=new_world(false)
	w.player.set_physics_process(false)
	await physics_frame
	var pack: Dictionary=w.rules.living("local")
	pack.backpack=true
	pack.backpack_tier=3
	pack.wood=23
	pack.stone=12
	pack.iron=0
	w.RULES.CARRY.sync(pack)
	var fish=w.fish_population
	check(fish.named_models.size()==6 and fish.visuals.size()==fish.slots.size() and fish.visuals.size()>0,"all six freshwater species imported")
	for id in fish.visuals:
		var body: Node3D=fish.visuals[id]
		var anims: Array=body.get_meta("swim_animators")
		var opaque:=true
		for mesh in body.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				if mesh.get_active_material(i).albedo_color.a<0.9: opaque=false
		check(opaque,"visible fish material")
		check(not anims.is_empty() and anims[0].is_playing() and anims[0].has_animation("Swimming_Fast"),"animated fish "+str(id))
		check(body.global_position.y<w.terrain.WATER_Y and body.global_position.y>w.terrain.height_at(body.global_position.x,body.global_position.z),"fish below surface")
	w.inventory.open()
	var panel=w.inventory.inventory_craft
	var board=panel.free_grid
	check(board.visible,"manual by default")
	check(board.visible and board.side==2,"manual inventory grid")
	for recipe in w.survival.CRAFT_GRID.catalogue():
		var cost: Dictionary=panel.costs_for(recipe,pack)
		for width in [2,3]:
			if width==2 and recipe.bench: continue
			check(PARTS.sum_parts(FREE.pattern(recipe.id,cost,width))==cost,"material conservation "+str(recipe.id))
	board.sources.select(board.sources_for("wood"))
	board.amount.value=8
	board.buttons[0].pressed.emit()
	board.sources.select(board.sources_for("stone"))
	board.amount.value=6
	board.buttons[1].pressed.emit()
	check(not board.craft.disabled and board.choices[0].id=="place_recycler","manual recipe discovered")
	check(pack.wood==23 and pack.stone==12,"no upfront debit")
	board.craft.pressed.emit()
	check(pack.wood==15 and pack.stone==6 and pack.get("furniture_recycler",0)==1,"one recycler made")
	check(board.craft.disabled,"cannot replay")
	board.switch(false)
	check(panel.picker.visible,"optional book")
	w.inventory.close()
	var base: Vector3=w.player.position-Vector3.UP*0.9
	var furniture=w.survival.furniture
	furniture.add_piece("recycler",base+Vector3.RIGHT*1.7)
	var batch:=RECYCLING.raw({"iron":7,"steel":2,"copper":3,"glass":4,"cloth":2,"part_vehicle_tire":2})
	check(w.RULES.CARRY.try_change(pack,batch),"scrap fits")
	check(pack.iron==0,"unprocessed scrap unusable")
	furniture.add_piece("furnace",base+Vector3.FORWARD*1.6)
	furniture.interact_existing(1)
	w.survival.market_layer.run_action("sort")
	check(pack.iron==0 and pack.scrap_iron==7,"sorting never pays metals")
	pack.wood+=6
	for metal in ["iron","copper","steel"]:
		w.survival.market_layer.run_action("scrap_"+metal)
		var furnace: Dictionary=furniture.pieces[1]
		check(furnace.smelt_left>0 and RECYCLING.liquid(furnace)==metal,"charged "+metal)
		furniture.tick_furnaces(20.0)
		w.survival.close_market()
		furniture.interact_existing(0)
		for unit in furnace.smelt_output: w.survival.market_layer.run_action(metal)
		w.survival.close_market()
		furniture.interact_existing(1)
	w.survival.close_market()
	check(pack.iron==7 and pack.copper==3 and pack.steel==2 and pack.glass==4 and pack.cloth==2 and pack.part_vehicle_tire==2,"exact payout")
	furniture.interact_existing(0)
	w.survival.market_layer.run_action("iron")
	w.survival.close_market()
	check(pack.iron==7 and RECYCLING.batch(pack).is_empty(),"no second payout")
	furniture.add_piece("bench",base-Vector3.RIGHT*1.7)
	w.survival.open_market(true,true)
	var station=w.survival.craft_panel
	station.free_grid.toggle.pressed.emit()
	station.select_category("tools")
	station.select_recipe("gear_wood_pick")
	var grid=station.free_grid
	grid.transfer.pressed.emit()
	check(grid.visible and grid.cells.size()==9 and not grid.craft.disabled,"bench diagram loaded")
	grid.clear_cell(7)
	check(grid.craft.disabled and pack.wood==15,"incomplete pattern rejected")
	grid.sources.select(grid.sources_for("wood"))
	grid.amount.value=1
	grid.place(7)
	check(not grid.craft.disabled,"reconstructed manual pick")
	grid.make()
	if not station.pending_recipe.is_empty(): station._process(5.0)
	check(pack.wood==11,"one bench payment")
	w.survival.close_market()
	check(w.RULES.CARRY.try_change(pack,{"scrap_glass":3}),"carry remaining scrap")
	check(w.VEHICLE_CONTACT.roll(w,w.cars[0],1,true),"setup flipped car")
	check(w.survival.save_world(false),"save")
	w.free()
	await process_frame
	w=new_world(true)
	check(w.survival.furniture.pieces[0].kind=="recycler","recycler saved")
	check(w.rules.living("local").get("scrap_glass",0)==3,"unprocessed scrap saved")
	check(w.cars[0].get_meta("rolled",0)==1,"flipped vehicle saved")
	w.free()
	print("Recycling and craft checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
