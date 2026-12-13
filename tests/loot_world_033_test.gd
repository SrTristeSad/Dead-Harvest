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
	world.player.position=Vector3(0,0.9,0)
	var crate: Node3D=world.spawn_loot_crate(Vector3(0,0,-1.8),{"iron":8,"wood":12,"food":1},0.0,true)
	var wall: StaticBody3D=world.collider(world,Vector3(0,1,-0.9),Vector3(2,2,0.2))
	await physics_frame
	await physics_frame
	check(world.collect_loot(world.player,"local").contains("Nenhum"),"wall blocks pickup")
	wall.queue_free()
	await physics_frame
	await physics_frame
	world.player.position=Vector3(0,0.9,8)
	check(world.collect_loot(world.player,"local").contains("Nenhum"),"range enforced")
	world.player.position=Vector3(0,0.9,0)
	check(world.collect_loot(world.player,"local").begins_with("+"),"pickup succeeds")
	check(world.rules.players.local.iron==8 and world.loot_crates.is_empty(),"crate consumed and inventory updated")
	check(world.collect_loot(world.player,"local").contains("Nenhum"),"second request cannot duplicate")
	check(world.rules.hurt("local",100),"death")
	world.drop_death_loot("local",Vector3(3,1,2))
	check(world.loot_crates.size()==1,"death creates crate")
	world.drop_death_loot("local",Vector3(3,1,2))
	check(world.loot_crates.size()==1,"duplicate death does not create crate")
	world.rules.tick(180.0)
	world.expire_loot()
	check(world.loot_crates.is_empty(),"death crate expires")
	world.client_mode=true
	world.network.sync_entities([[33001,"loot",Vector3(4,0,2),{"food":3},0.0,true]])
	check(world.loot_crates.size()==1,"replica appears")
	world.network.sync_entities([[33001,"loot",Vector3(4,0,2),{"food":3},0.0,true]])
	check(world.loot_crates.size()==1,"repeated snapshot has no duplicate")
	world.network.sync_entities([])
	check(world.loot_crates.is_empty(),"replica disappears")
	print("Loot world 0.33 failures: ",failures)
	quit(1 if failures else 0)
