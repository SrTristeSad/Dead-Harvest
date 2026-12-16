extends SceneTree
## After importing assets: godot --headless --path . --script tests/vehicle_authority_test.gd
## Uses two human-peer fixtures only, no gameplay bots.
var failures := 0
func check(ok: bool, description: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.network.start("solo")
	world.player.set_physics_process(false)
	for mob in world.mobs: mob.set_physics_process(false)
	var car: Node3D=world.cars[0]
	var size: Vector3=car.get_meta("size")
	world.rules.join("p2")
	world.rules.join("p3")
	world.spawn_remote("p2",car.global_position+Vector3(0,1.0,0)+car.transform.basis*Vector3(size.x/2+1.0,0,0),false)
	world.spawn_remote("p3",car.global_position+Vector3(0,1.0,0)+car.transform.basis*Vector3(-size.x/2-1.0,0,0),false)
	var a=world.remote_players["p2"]
	var b=world.remote_players["p3"]
	a.set_physics_process(false)
	b.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(world.toggle_vehicle(a,"p2")=="WASD dirige | C câmera | Botão direito sai","nearby player can enter")
	check(a.car==car and car.get_meta("driver")=="p2","owner reserved immediately")
	check(world.toggle_vehicle(b,"p3")=="Carro ocupado","second driver denied")
	await physics_frame
	await physics_frame
	check(car.get_meta("parked_body").collision_layer==0,"parked collider disabled")
	check(a.get_node("BodyCollision").shape is BoxShape3D,"driver uses car collision")
	check(is_equal_approx(a.floor_snap_length,0.85) and a.floor_constant_speed,"driving floor settings")
	check(world.release_vehicle(a,false),"forced exit on removal succeeds")
	a.position+=Vector3(0,3,0)
	await physics_frame
	await physics_frame
	check(car.get_meta("driver")=="" and a.car==null,"car freed")
	check(car.get_meta("parked_body").collision_layer==1,"parked collider restored")
	check(a.get_node("BodyCollision").shape is CapsuleShape3D,"walking shape restored")
	check(is_equal_approx(a.floor_snap_length,0.45) and not a.floor_constant_speed,"walking floor settings restored")
	print("Vehicle authority failures: ",failures)
	quit(1 if failures else 0)
