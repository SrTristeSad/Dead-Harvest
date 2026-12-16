extends SceneTree
## Run with --fixed-fps 60 and an isolated XDG_DATA_HOME.
var failures:=0
var checks:=0

func verify(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		printerr("FAIL: ",label)
		failures+=1

func press(world,key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	world._input(event)

func _initialize() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("/dead_harvest_checks/"):
		quit(2)
		return
	call_deferred("run")

func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.network.lobby.queue_free()
	world.start_match(false)
	var sim=world.survival
	var storage=sim.furniture
	var player=world.player
	var state: Dictionary=world.rules.living("local")
	# Keep the hill, clock, weather, player physics and live furniture.
	# Isolate the bed from distant enemies until the interruption case.
	for mob in world.mobs:
		mob.set_physics_process(false)
		mob.position=Vector3(75,2,75)
	player.position=Vector3(0,0.92,0)
	player.rotation=Vector3.ZERO
	storage.add_piece("bed",Vector3(0,0,-2.3))
	var bed: Dictionary=storage.pieces.back()
	storage.add_piece("generator",Vector3(5,0,0))
	var generator: Dictionary=storage.pieces.back()
	generator.fuel_left=120.0
	var old_spawn: int=storage.active_bed
	for frame in 6: await physics_frame
	player.camera.look_at(bed.node.global_position+Vector3.UP*0.2)
	world.rules.time=465.0
	world.tick_acc=0.0
	var before: float=world.rules.time
	sim.add_plot(Vector3(-3,0,1),before-48.0,"carrot")
	var stage: int=sim.plots.back().visual_stage
	var needs:=Vector2(sim.hunger,sim.thirst)
	var fuel: float=generator.fuel_left
	storage.use("bed")
	verify(sim.active_shop=="sleep","F3 at physical bed opens selector")
	if sim.active_shop!="sleep":
		world.free()
		quit(1)
		return
	var panel=sim.market_layer
	panel.duration.value=1
	verify(panel.preview.text.contains("23:30") and panel.preview.text.contains("00:30") and panel.preview.text.contains("+1 dia"),"preview crosses midnight")
	verify(panel.action.text.contains("Cochilar"),"one hour nap")
	panel.action.pressed.emit()
	verify(sim.sleeping() and Engine.time_scale==sim.SLEEP_SPEED,"sleep starts even at full HP")
	for frame in range(240):
		await physics_frame
		if not sim.sleeping(): break
	var elapsed: float=world.rules.time+world.tick_acc-before
	print("Overnight nap: ",elapsed," seconds of simulation, ",world.DAY_CYCLE.clock_text(world.rules.time))
	verify(absf(elapsed-30.0)<0.2 and not sim.sleeping(),"one game hour, no forced sunrise")
	verify(Engine.time_scale==1.0 and storage.active_bed==old_spawn,"restore rate and preserve respawn")
	verify(absf(fuel-generator.fuel_left-elapsed)<0.1,"fuel drains during actual simulation")
	verify(sim.plots.back().visual_stage>stage,"planted carrot grows during nap")
	verify(sim.hunger<needs.x and sim.thirst<needs.y,"hunger and thirst progress")
	verify(not sim.begin_rest(bed,9) and not sim.begin_rest(bed,-1),"reject out-of-range durations")
	sim.open_sleep(bed)
	press(world,KEY_ESCAPE)
	verify(not sim.market_open and not sim.sleeping(),"cancel chooser without sleeping")
	verify(sim.begin_rest(bed,8),"eight hours allowed")
	press(world,KEY_ESCAPE)
	verify(not sim.sleeping() and Engine.time_scale==1.0,"manual wake")
	verify(sim.begin_rest(bed,2),"multiple hour sleep")
	world.mobs[0].position=player.position+Vector3(4,0,0)
	sim.tick_rest(0.1)
	verify(not sim.sleeping() and not sim.begin_rest(bed,2) and Engine.time_scale==1.0,"nearby zombie wakes and prevents sleep")
	world.mobs[0].position=Vector3(75,2,75)
	verify(sim.begin_rest(bed,2),"resume after danger")
	world.safe=0
	world.hurt_player(3)
	verify(not sim.sleeping() and Engine.time_scale==1.0,"damage immediately restores normal speed")
	verify(sim.begin_rest(bed,2),"injured sleep")
	sim.thirst=20
	sim.tick_rest(0.1)
	verify(not sim.sleeping() and Engine.time_scale==1.0,"critical thirst wakes without further recovery")
	sim.thirst=80
	var car: Node3D=world.cars[2]
	car.set_meta("modules",{"front":"bed"})
	world.refresh_vehicle_modules(car)
	var mobile: Dictionary={"kind":"bed","node":world.vehicle_rest_bed(car),"vehicle":car}
	player.global_position=car.to_global(Vector3(0,1,-car.get_meta("size").z*0.5-0.4))
	player.camera.look_at(mobile.node.global_position)
	storage.use("bed")
	verify(sim.active_shop=="sleep","truck opens sleep menu")
	if sim.active_shop=="sleep": sim.market_layer.action.pressed.emit()
	verify(sim.sleeping() and sim.rest_session.get("vehicle")==car,"mobile sleep starts")
	car.position.x+=0.2
	sim.tick_rest(0.1)
	verify(not sim.sleeping() and storage.active_bed==old_spawn and Engine.time_scale==1.0,"movement wakes without changing respawn")
	player.camera.look_at(car.get_meta("parked_body").global_position)
	var entry: String=world.toggle_vehicle(player,"local")
	verify(player.car==car,"physical entry before cabin access: "+entry)
	if player.car!=car:
		world.free()
		quit(1)
		return
	verify(not world.inventory.quick.visible and not world.starter_panel.visible and not world.interaction_panel.visible,"no on-foot overlays on entry")
	verify(world.notice.offset_bottom<=-230.0,"notice clears dashboard")
	for mode in range(player.DRIVE_CAMERA_NAMES.size()):
		player.drive_camera_mode=mode
		world.refresh()
		world.inventory.update_view()
		verify(world.survival_hud.last_view.vehicle.mode==mode and not world.inventory.quick.visible,"dashboard alone in camera mode "+str(mode))
	car.set_meta("cargo",{"glass":3})
	player.drive_speed=3.0
	press(world,KEY_E)
	verify(not sim.market_open and not storage.cabin_storage,"no moving access")
	player.drive_speed=0
	press(world,KEY_E)
	world.refresh()
	verify(not world.inventory.quick.visible and not world.survival_hud.visible,"trunk hides dashboard and hotbar")
	verify(sim.active_shop=="vehicle_storage" and storage.cabin_storage and storage.selected_car==car,"E opens own stationary cargo")
	verify(not is_instance_valid(storage.repair_component_button) and not is_instance_valid(storage.module_status) and not is_instance_valid(storage.refuel_button),"no cabin maintenance controls")
	state.backpack=true
	state.backpack_tier=3
	var glass: int=state.glass
	storage.move_card(storage.stock_cards(car.get_meta("cargo"))[0],false)
	verify(state.glass==glass+3 and storage.total(car.get_meta("cargo"))==0,"actual cargo transfer")
	var old_fuel: float=car.get_meta("fuel")
	state.fuel=1
	storage.refuel_vehicle()
	verify(car.get_meta("fuel")==old_fuel and state.fuel==1,"stale maintenance request blocked")
	press(world,KEY_E)
	verify(not sim.market_open and not storage.cabin_storage,"E closes trunk")
	world.refresh()
	verify(world.survival_hud.visible and not world.inventory.quick.visible,"only dashboard restored after trunk")
	press(world,KEY_E)
	car.set_meta("speed",1.0)
	sim.tick(0.01)
	verify(not sim.market_open and not storage.cabin_storage,"loss of access closes storage")
	car.set_meta("speed",0.0)
	car.set_meta("driver","other")
	press(world,KEY_E)
	verify(not sim.market_open,"cannot open another driver's vehicle")
	car.set_meta("driver","local")
	world.release_vehicle(player,false)
	verify(world.inventory.quick.visible and world.survival_hud.last_view.vehicle.is_empty() and world.notice.offset_bottom==-128,"on-foot HUD restored on exit")
	player.global_position=bed.node.global_position+Vector3(0,0.95,1.3)
	verify(sim.begin_rest(bed,2),"sleep before teardown")
	world.free()
	verify(Engine.time_scale==1.0,"leaving world restores engine speed")
	print("Sleep and cargo checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
