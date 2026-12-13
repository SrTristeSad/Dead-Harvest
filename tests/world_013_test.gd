extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.global_position=Vector3(0,1,5)
	world.spawn_iron(Vector3(10,0,0))
	var deposit: Node3D=world.deposits[0]
	for i in range(20): check(world.collect_iron("local",deposit),"permanent deposit hit %d" % i)
	check(world.rules.players.local.iron==80 and world.deposits.size()==1 and not deposit.is_queued_for_deletion(),"deposit remains intact")
	check(world.ZOMBIE_COUNT==10 and world.ZOMBIE_RESPAWN==35.0,"reduced population and respawn")
	print("World 0.13 failures: ",failures)
	quit(1 if failures else 0)
