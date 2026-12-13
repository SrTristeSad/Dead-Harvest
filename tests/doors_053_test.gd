extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(40,1,35.5)
	var door=world.spawn_build_piece(Vector2i(10,10),BUILD.DOOR,0,"local")
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Abrindo porta","begin opening")
	check(door.door_moving and not door.gate_open,"stable state until animation ends")
	door.tick_door(0.05)
	check(door.door_angle>0.0 and door.door_angle<PI/2.0,"intermediate angle")
	check(door.door_collision.transform.is_equal_approx(door.door_panel.transform),"collision follows model")
	var saved: Array=door.door_motion_record()
	var nav: Array=door.nav_rects()
	# Place a furniture collider directly in the next step of the sweep.
	var furniture: StaticBody3D=world.collider(world,door.to_global(BUILD.door_transform(door.door_angle).origin),Vector3(0.3,0.5,0.3))
	furniture.set_meta("furniture_index",0)
	await physics_frame
	await physics_frame
	door.tick_door(0.05)
	check(door.door_blocked and is_equal_approx(door.door_angle,float(saved[0])),"furniture pauses motion")
	check(world.maintain_piece(world.player,"local",door,"edit_piece").begins_with("Porta bloqueada"),"repeat interaction does not restart motion")
	furniture.free()
	await physics_frame
	await physics_frame
	door.set_door_open(false)
	door.restore_door_motion(saved)
	check(door.door_moving and is_equal_approx(door.door_angle,float(saved[0])),"restore intermediate angle")
	check(door.nav_rects()==nav,"swing reservation survives restore")
	for i in range(12): door.tick_door(0.05)
	check(door.gate_open and not door.door_moving and door.door_motion_record().is_empty(),"resume to fully open")
	check(door.nav_rects()!=nav,"release navigation reservation")
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Fechando porta","begin closing")
	for i in range(12): door.tick_door(0.05)
	check(not door.gate_open and not door.door_moving and is_zero_approx(door.door_angle),"finish closing")
	print("Door animation 0.53 failures: ",failures)
	quit(1 if failures else 0)
