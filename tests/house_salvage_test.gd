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

func aim(world,key: String,offset: Vector3=Vector3.ZERO) -> void:
	var body: StaticBody3D=world.survival.settlement.salvage.targets[key]
	var interior: Vector3=world.survival.settlement.sites[int(key.get_slice("/",0))].at
	world.player.global_position=Vector3(interior.x,0.9,body.global_position.z)
	if key.begins_with("9/5"): world.player.global_position=interior+Vector3(1.55,0.9,-1.85)
	world.player.camera.look_at(body.global_position+offset)
	var target: Dictionary=world.local_interaction_target()
	check(target.get("hit",{}).get("collider")==body,"camera hits "+key+" instead of "+str(target.get("node")))

func run() -> void:
	var w=new_world(false)
	var sites=w.survival.settlement
	var salvage=sites.salvage
	var pack: Dictionary=w.rules.living("local")
	pack.backpack=true
	w.RULES.CARRY.sync(pack)
	w.player.set_physics_process(false)
	for frame in 3: await physics_frame
	check(salvage.targets.size()==16,"both original residential interiors and three loose objects")
	if salvage.targets.size()!=16:
		w.free()
		quit(1)
		return
	for key in salvage.targets:
		var reward: Dictionary=salvage.reward(salvage.targets[key])
		check(not reward.is_empty() and w.LOOT.contents(reward)==reward,"valid rewards "+key)
	check(not salvage.valid_record(["9/1","9/1/top"]) and not salvage.valid_record(["9/2","9/2"]) and not salvage.valid_record(["9/3/top"]),"reject contradictory, duplicate or invalid IDs")
	var fridge: StaticBody3D=salvage.targets["9/3"]
	var food: Node3D=w.SITE_SUPPLIES.linked_cache(fridge,w.loot_crates)
	aim(w,"9/3")
	w.survival.furniture.dismantle()
	check(w.notice.text.contains("Retire") and not fridge.is_queued_for_deletion(),"sealed fridge protected")
	w.transfer_loot(food,"local","food",1)
	w.survival.furniture.dismantle()
	check(w.notice.text.contains("Retire") and food.get_meta("loot").food==3,"partially looted fridge protected")
	w.transfer_loot(food,"local")
	w.refresh_interaction_hint()
	check(w.interaction_hint.text.contains("F4") and w.interaction_hint.text.contains("3 Sucata de cobre"),"empty fridge preview")
	var bounds: Rect2=fridge.get_meta("fixture_bounds")
	check(bounds in w.building_bounds,"fridge initially blocks navigation")
	var receipt: Dictionary=w.local_interaction_target().hit
	var start_iron: int=pack.get("iron",0)
	w.survival.pending="dismantle"
	w.survival.tick(0.0)
	check(pack.iron==start_iron and pack.scrap_iron==6 and pack.scrap_copper==3 and pack.scrap_glass==2,"one payout via queued F4 command")
	check(fridge.is_queued_for_deletion() and fridge.collision_layer==0 and bounds not in w.building_bounds and w.navigation_dirty,"collision and navigation cleared")
	check(salvage.dismantle(w,receipt).contains("indisponível") and pack.scrap_copper==3,"same frame replay rejected")
	check(9 not in w.survival.recovered_sites,"salvage does not award the location")
	aim(w,"9/5/top")
	w.survival.furniture.dismantle()
	check(pack.scrap_copper==5 and salvage.reward(salvage.targets["9/5"])=={"scrap_wood":4,"scrap_iron":1},"radio removed without desk")
	aim(w,"9/1/top")
	aim(w,"9/1",Vector3(0.3,0,0))
	w.survival.furniture.dismantle()
	check(pack.scrap_copper==6 and pack.scrap_glass==3 and not salvage.targets.has("9/1/top"),"coffee table includes phone")
	aim(w,"10/0/top")
	var glass: int=pack.scrap_glass
	w.survival.furniture.dismantle()
	check(pack.scrap_glass==glass+1 and salvage.targets.has("10/0"),"bottle is independent of dining table")
	aim(w,"9/0")
	var sofa: StaticBody3D=salvage.targets["9/0"]
	var fabric: int=pack.get("scrap_cloth",0)
	w.survival.furniture.dismantle()
	check(sofa.is_queued_for_deletion() and pack.scrap_cloth==fabric+4,"sofa supplies fabric")
	var store=w.survival.SAVE_STORE
	check(w.survival.save_world(false),"save dismantled home")
	var saved: Dictionary=store.inspect().best.record
	saved.house_salvage.append("10/3")
	check(not store.valid_record(saved),"invalidated save cannot erase a stocked fridge")
	saved.erase("house_salvage")
	check(store.valid_record(saved),"legacy save without salvage")
	w.free()
	await process_frame
	w=new_world(true)
	w.player.set_physics_process(false)
	for frame in 3: await physics_frame
	salvage=w.survival.settlement.salvage
	pack=w.rules.living("local")
	check(salvage.removed==["9/3","9/5/top","9/1","10/0/top","9/0"] and salvage.targets.size()==10,"restore exactly removed objects")
	check(w.survival.settlement.fixture_body(9,3)==null and bounds not in w.building_bounds,"no invisible obstacle after load")
	check(is_instance_valid(w.SITE_SUPPLIES.linked_cache(salvage.targets["10/3"],w.loot_crates)),"unrelated residential stock retained")
	aim(w,"9/5")
	w.survival.furniture.dismantle()
	check(pack.scrap_copper==6 and not salvage.targets.has("9/5") and "9/5/top" not in salvage.removed,"no repeat radio award across reload")
	aim(w,"10/1")
	w.player.global_position.x+=1.65
	w.player.camera.look_at(salvage.targets["10/1"].global_position)
	w.survival.furniture.dismantle()
	check(salvage.targets.has("10/1"),"cannot dismantle at range")
	aim(w,"10/1")
	pack.backpack=false
	pack.wood=64
	w.RULES.CARRY.sync(pack)
	var filler: Array=[]
	while w.loot_crates.size()<w.LOOT.MAX_CRATES:
		filler.append(w.spawn_loot_crate(Vector3.ZERO,{"stone":1},0.0))
	w.survival.furniture.dismantle()
	check(w.notice.text.contains("Libere espaço") and salvage.targets.has("10/1") and pack.wood==64,"no loss or partial payment when ground is full")
	for crate in filler: w.discard_loot(crate)
	w.survival.furniture.dismantle()
	var overflow: Node3D=w.loot_crates.back()
	check(not salvage.targets.has("10/1") and overflow.get_meta("loot")=={"scrap_wood":2} and overflow.get_meta("expiry")==0.0,"permanent overflow when pack is full")
	check(w.survival.save_world(false) and store.inspect().best.record.loot.back()[1]=={"scrap_wood":2},"overflow serialized")
	w.free()
	await process_frame
	print("House salvage checks: ",checks," failures: ",failures)
	quit(1 if failures else 0)
