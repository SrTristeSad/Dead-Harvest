extends SceneTree
## Tests the actual authority ray path in an isolated scene, without a full map.
var failures := 0
var world

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.make_hud()
	world.rules.join("local")
	world.rules.join("peer")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.global_position=Vector3(0,20,0)
	world.spawn_remote("peer",Vector3(0,20,-8),false)
	var remote=world.remote_players["peer"]
	remote.set_physics_process(false)
	remote.invulnerable=0.0
	await physics_frame
	await physics_frame
	var origin: Vector3=world.player.global_position+Vector3(0,0.4,0)
	var hit: Dictionary=world.resolve_attack("local",world.player,origin,Vector3.FORWARD,false)
	check(hit.get("hit",false) and world.rules.players.peer.hp==80,"host damage confirmed on remote human")
	check(world.rules.players.local.clip==11,"one round charged")
	var cooldown: Dictionary=world.resolve_attack("local",world.player,origin,Vector3.FORWARD,false)
	check(cooldown.is_empty() and world.rules.players.local.clip==11,"cooldown rejects shot without charging")
	world.rules.tick(0.5)
	remote.invulnerable=3.0
	hit=world.resolve_attack("local",world.player,origin,Vector3.FORWARD,false)
	check(hit.get("contact",false) and not hit.get("hit",true) and world.rules.players.peer.hp==80,"protected player is not a confirmed hit")
	world.rules.tick(0.5)
	remote.invulnerable=0.0
	var barrier: StaticBody3D=world.collider(world,Vector3(0,20,-4),Vector3(3,3,0.5))
	await physics_frame
	await physics_frame
	hit=world.resolve_attack("local",world.player,origin,Vector3.FORWARD,false)
	check(hit.get("contact",false) and not hit.get("hit",true) and world.rules.players.peer.hp==80,"wall stops shot")
	barrier.queue_free()
	await physics_frame
	await physics_frame
	var remote_origin: Vector3=remote.global_position+Vector3(0,0.4,0)
	world.safe=0.0
	hit=world.resolve_attack("peer",remote,remote_origin,Vector3.BACK,false)
	check(hit.get("hit",false) and world.rules.players.local.hp==80,"remote damage confirmed on host")
	world.rules.tick(0.5)
	world.rules.players.peer.clip=0
	hit=world.resolve_attack("peer",remote,remote_origin,Vector3.BACK,false)
	check(hit.is_empty() and world.rules.players.local.hp==80,"empty magazine does not damage")
	world.client_mode=true
	hit=world.resolve_attack("local",world.player,origin,Vector3.FORWARD,true)
	check(hit.is_empty(),"client cannot use authority path")
	print("Combat authority failures: ",failures)
	quit(1 if failures else 0)
