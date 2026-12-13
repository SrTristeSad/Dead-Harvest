extends SceneTree
const BUILD=preload("res://game/build_layout.gd")
const PIECE=preload("res://game/build_piece.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var cell := Vector2i(10,10)
	var kind := BUILD.REINFORCED_DOOR
	check(BUILD.DOOR==9 and kind==10,"stable legacy piece IDs")
	check(BUILD.valid(cell,kind,0,2) and BUILD.is_wall(kind),"upper floor wall support")
	check(BUILD.HEALTH[kind]==340 and BUILD.HEALTH[BUILD.DOOR]==150,"separate health")
	check(BUILD.COSTS[kind]==18 and BUILD.iron_cost(kind)==10,"recipe")
	check(BUILD.repair_cost(kind,259)==3 and BUILD.repair_material(kind)=="iron","repair calculation")
	check(BUILD.repair_cost(BUILD.DOOR,75)==3 and BUILD.repair_material(BUILD.DOOR)=="wood","legacy repair")
	check(BUILD.key(cell,kind,0)==BUILD.key(cell,BUILD.DOOR,0),"shared edge")
	var keys := {}
	for level in range(BUILD.MAX_LEVEL+1):
		for k in range(BUILD.NAMES.size()):
			for turn in range(4):
				var key := level*BUILD.LEVEL_STRIDE+k*4+turn
				check(not keys.has(key),"unique preview key")
				keys[key]=true
	var ghost=PIECE.new()
	ghost.configure(cell,kind,0,"local",true)
	check(ghost.door_panel!=null and ghost.door_collision==null,"ghost has no collider")
	ghost.free()
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(40,1,35.5)
	var state: Dictionary=world.rules.players.local
	state.wood=18
	state.iron=9
	check(world.try_build_piece(world.player,"local",cell,kind,0)=="Precisa de 10 ferro","insufficient iron rejected")
	check(state.wood==18 and state.iron==9,"failed build retains materials")
	var door=world.spawn_build_piece(cell,kind,0,"local")
	check(door.hp==340 and door.door_collision!=null,"reinforced collision")
	door.set_health(259)
	state.iron=2
	check(world.maintain_piece(world.player,"local",door,"repair_piece")=="Ferro insuficiente","insufficient repair rejected")
	check(door.hp==259 and state.iron==2 and state.wood==18,"failed repair preserves state")
	state.iron=3
	check(world.maintain_piece(world.player,"local",door,"repair_piece")=="Reparada! -3 ferro","repair uses iron")
	check(door.hp==340 and state.iron==0 and state.wood==18,"repair cost paid once")
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Abrindo porta","open reinforced door")
	door.tick_door(0.05)
	var saved: Array=door.door_motion_record()
	check(saved.size()==2 and door.door_collision.transform.is_equal_approx(door.door_panel.transform),"animated collision")
	door.set_door_open(false)
	door.restore_door_motion(saved)
	for i in range(12): door.tick_door(0.05)
	check(door.gate_open and not door.door_moving,"restore and finish opening")
	print("Reinforced doors 0.54 failures: ",failures)
	quit(1 if failures else 0)
