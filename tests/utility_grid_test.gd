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

const R=preload("res://game/recycling.gd")
const H=preload("res://game/hygiene.gd")
const POWER=preload("res://game/power.gd")

func click_device(w,item: Dictionary,shift: bool=false) -> void:
	var tools=w.build_menu.tools
	w.player.camera.look_at(item.at+Vector3.UP*0.4)
	await physics_frame
	tools.network_tool()
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.shift_pressed=shift
	tools.handle(click)
	tools.network_tool()

func run() -> void:
	root.size=Vector2i(1022,574)
	var w=new_world(false)
	w.player.set_physics_process(false)
	w.survival.set_process(false)
	w.survival.set_physics_process(false)
	await physics_frame
	var f=w.survival.furniture
	var p=w.player
	var pack: Dictionary=w.rules.living("local")
	pack.backpack=true
	pack.backpack_tier=3
	pack.wood=20
	pack.scrap_iron=3
	pack.scrap_copper=2
	pack.pipe_kit=1
	pack.coal=1
	w.RULES.CARRY.sync(pack)
	var base:=Vector3(12,12,15)
	p.position=base+Vector3.UP
	for row in [["furnace",-2,1],["recycler",2,1],["generator",-2,-2],["switch",2,-2],["lamp",0,-3],["floodlight",3,0]]:
		f.add_piece(row[0],base+Vector3(row[1],0,row[2]))
	var furnace: Dictionary=f.pieces[0]
	var recycler: Dictionary=f.pieces[1]
	f.interact_existing(0)
	var ui=w.survival.market_layer
	ui.buttons.scrap_iron.pressed.emit()
	await process_frame
	check(root.get_visible_rect().encloses(ui.buttons.steel.get_global_rect()),"furnace compact layout")
	check(pack.wood==18 and furnace.smelt_output==3 and ui.buttons.collect.disabled,"one paid charge")
	w.survival.close_market()
	check(not R.cast(pack,recycler,f.pieces,"gear").begins_with("Moldado"),"no early cast")
	f.tick_furnaces(20)
	check(not w.rules.collect_smelting("local",furnace),"cannot take liquid home")
	check(R.source_for({"at":base+Vector3.RIGHT*5},f.pieces,"iron",1).is_empty(),"no remote cast")
	f.interact_existing(1)
	ui=w.survival.market_layer
	ui.buttons.gear.pressed.emit()
	check(pack.get("gear",0)==1 and furnace.smelt_output==1 and ui.buttons.gear.disabled,"two iron for a gear")
	ui.buttons.plate.pressed.emit()
	check(pack.get("plate",0)==1 and furnace.smelt_output==0 and not furnace.node.get_node("FurnaceGlow").visible,"last unit for a plate")
	w.survival.close_market()
	R.start(pack,furnace,"copper")
	f.tick_furnaces(20)
	R.cast(pack,recycler,f.pieces,"wire")
	check(pack.get("wire",0)==4 and furnace.smelt_output==1,"four wires and one liquid copper")
	var gen: Dictionary=f.pieces[2]
	var lever: Dictionary=f.pieces[3]
	var lamp: Dictionary=f.pieces[4]
	var flood: Dictionary=f.pieces[5]
	f.use_power(2)
	check(gen.fuel_left>0 and not POWER.is_powered(lamp,f.pieces),"new lamp needs cable")
	w.build_menu.open()
	w.build_menu.choose_tool(w.build_menu.tools.WIRES)
	await click_device(w,gen)
	await click_device(w,lever)
	check(lever.has("wire_source") and pack.wire==3,"wire tool aims at both ends")
	w.build_menu.tools.select("")
	p.build_mode=false
	f.utility_link(lever,lamp,true,false)
	f.utility_link(lever,flood,true,false)
	check(pack.wire==1 and lamp.node.has_node("PowerCable") and flood.node.get_node("ElectricLight").visible,"wired lights")
	f.utility_link(gen,lamp,true,false)
	check(pack.wire==1 and not f.move_error(gen).is_empty(),"no double billing or moving a wired device")
	f.interact_existing(5,true)
	check(flood.get("tone",0)==1,"change beam tone")
	f.use_power(3)
	check(not POWER.is_powered(lamp,f.pieces) and not POWER.is_powered(flood,f.pieces),"one switch cuts both")
	f.use_power(3)
	var shore:=Vector3.ZERO
	for z in range(-80,81,4):
		var bank:=roundi(w.terrain.river_x(z))
		for x in range(bank+5,bank+13):
			var at:=Vector3(x,w.terrain.height_at(x,z),z)
			var hit: Dictionary={"position":at,"normal":Vector3.UP,"collider":w.get_node("NaturalTerrain")}
			if f.placement(hit,"pump")!=Vector3.INF:
				shore=at
				break
		if shore!=Vector3.ZERO: break
	check(shore!=Vector3.ZERO and not f.near_water(base),"real waterfront")
	p.position=shore+Vector3(0,1,2)
	pack.gear=2
	pack.plate=2
	pack.wire+=1
	w.RULES.CARRY.sync(pack)
	var installed: bool=f.place_piece("pump",{"position":shore,"normal":Vector3.UP,"collider":w.get_node("NaturalTerrain")})
	check(installed and pack.gear==0 and pack.plate==0 and pack.wire==1,"payment and pump placement on generated bank")
	if not installed:
		w.free()
		quit(1)
		return
	f.add_piece("shower",shore+Vector3.RIGHT*2)
	f.add_piece("generator",shore+Vector3.LEFT*2)
	var pump: Dictionary=f.pieces[6]
	var shower: Dictionary=f.pieces[7]
	var motor: Dictionary=f.pieces[8]
	motor.fuel_left=15.0
	f.tick_water_network()
	check(pump.stock.water==0,"no pumping without a wire")
	f.utility_link(motor,pump,true,false)
	w.build_menu.open()
	w.build_menu.choose_tool(w.build_menu.tools.PIPES)
	await click_device(w,pump)
	await click_device(w,shower)
	w.build_menu.tools.select("")
	p.build_mode=false
	check(pack.wire==0 and pack.pipe_kit==0 and shower.has("pipe_source"),"paid utility links")
	for i in 3: f.tick_water_network()
	check(shower.stock.water==3 and pump.stock.water==0,"pumped water conserved")
	pack.hygiene=20.0
	check(not H.advance(pack,59.0),"warning before contamination")
	f.use_shower(shower,false)
	check(shower.stock.water==0 and H.level(pack)==100.0 and not pack.has("dirty_time"),"wash prevents contamination")
	H.soil(pack,80)
	f.use_shower(shower,false)
	check(H.level(pack)==20 and H.advance(pack,60.0),"empty shower cannot prevent contamination")
	pack.water=3
	f.use_shower(shower,true)
	f.use_shower(shower,false)
	check(H.level(pack)==100 and pack.get("contaminated",0)>0,"manual refill, bath does not cure")
	H.soil(pack,10.0)
	shower.stock.water=2
	f.use_shower(shower,true)
	check(shower.stock.water==0 and pack.water==2,"recover the last two portions")
	f.tick_water_network()
	var saved: Dictionary=f.record()
	check(POWER.valid_grid(saved.grid,saved.pieces) and not POWER.valid_grid(saved.grid+saved.grid,saved.pieces),"valid and duplicate circuits")
	check(w.survival.save_world(false),"save both networks")
	w.free()
	await process_frame
	w=new_world(true)
	f=w.survival.furniture
	pack=w.rules.living("local")
	check(f.pieces.size()==9 and H.level(pack)==90 and pack.get("contaminated",0)>0,"loaded fixtures and exposure")
	if f.pieces.size()==9:
		check(R.liquid(f.pieces[0])=="copper" and f.pieces[0].smelt_output==1,"liquid survives reload")
		check(f.pieces[5].get("tone",0)==1 and POWER.is_powered(f.pieces[5],f.pieces),"switch and tone persist")
		check(f.pieces[7].get("pipe_source")==shore and f.pieces[7].stock.water>=1,"plumbing survives reload")
		w.player.position=shore+Vector3.UP
		f.utility_link({},f.pieces[6],true,true)
		f.utility_link({},f.pieces[6],true,true)
		check(pack.wire==1 and not POWER.is_powered(f.pieces[6],f.pieces),"disconnect refunds once")
		w.creative_mode=true
		f.utility_link(f.pieces[8],f.pieces[6],true,false)
		f.utility_link({},f.pieces[6],true,true)
		check(pack.wire==1,"no free wire refund")
		var old_lamp: Dictionary={"kind":"lamp","at":Vector3.ZERO}
		var old_gen: Dictionary={"kind":"generator","at":Vector3.RIGHT,"fuel_left":5}
		check(POWER.is_powered(old_lamp,[old_gen]),"legacy lamp works")
		POWER.connect_wire(pack,old_gen,old_lamp,true)
		POWER.disconnect_wire(pack,old_lamp,Callable())
		check(not POWER.is_powered(old_lamp,[old_gen]),"migration to wires is permanent")
	w.free()
	print("Foundry, utilities and hygiene: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
