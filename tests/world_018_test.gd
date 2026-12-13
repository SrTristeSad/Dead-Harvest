extends SceneTree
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
	world.refresh()
	world.update_viewmodel()
	check(world.player.viewmodel.get_parent()==world.player.motion_rig and world.player.motion_rig.get_parent()==world.player.aim_rig,"independent aim and recoil pivots")
	check(world.player.viewmodel.find_child("RightHand",true,false)==null,"old procedural hand removed")
	check(not world.has_method("make_house") and not world.has_method("interact_door"),"houses and doors removed")
	check(world.player.AIM_FOV<world.player.HIP_FOV,"zoom narrows FOV")
	world.player.aim_blend=1.0
	world.player.reset_driving_camera()
	check(world.player.aim_blend==0.0 and world.player.camera.fov==world.player.HIP_FOV,"exit car resets aim")
	world.layout.generate(123)
	check(world.layout.lots.size()==36,"open terrain sectors")
	world.spawn_car(Vector3(40,0,50),0)
	check(world.cars.size()==1,"car spawns freely without roads")
	check(world.network.VERSION>=18,"protocol bumped")
	print("World 0.18 failures: ",failures)
	quit(1 if failures else 0)
