extends SceneTree
## Run after importing assets: godot --headless --path . --script tests/network_smoke.gd
## Starts a real separate dedicated process on localhost and joins as a human peer.
var server_pid := -1
var world
var failures := 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	server_pid=OS.create_process(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"--","--server","--port=24561","--seed=103"])
	check(server_pid>0,"dedicated process starts")
	if server_pid<=0:
		quit(1)
		return
	await create_timer(3.0).timeout
	world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.network.nickname.text="SmokeHuman"
	world.network.address.text="127.0.0.1"
	world.network.port_field.value=24561
	world.network.start("client")
	for i in range(160):
		await create_timer(0.1).timeout
		if world.network.client_ready and not world.network.replicas.is_empty(): break
	check(world.network.client_ready,"client receives handshake")
	if world.network.client_ready:
		check(world.map_seed==103,"shared map seed")
		check(world.rules.time>0.0,"authoritative clock received")
		check(absf(world.daylight_elapsed-world.rules.time)<0.5,"daylight follows server time")
		check(world.rules.leaderboard().size()==1,"dedicated ranking contains only the joined player")
		check(world.remote_players.is_empty(),"no simulated players or server avatar")
		check(world.deposits.is_empty(),"retired deposits stay absent")
		check(world.loot_crates.size()>0,"supply crates replicate")
		check(world.mobs.size()>0,"zombie snapshot arrives")
		check(world.cars.size()==world.CAR_COUNT,"vehicle snapshot arrives")
		world.network.request_action.rpc_id(1,"craft")
		await create_timer(0.3).timeout
		check(world.rules.snapshot("local").ammo==24,"server rejects craft without iron")
		# A press shorter than the 25 Hz input interval still reaches the server once.
		world.player.set_physics_process(false)
		var initial: int=world.rules.snapshot("local").clip
		for i in range(5):
			world.network.input_state.rpc_id(1,Vector2.ZERO,0.0,1.4,false,false,false,1,true)
			await create_timer(0.08).timeout
		await create_timer(0.4).timeout
		check(world.rules.snapshot("local").clip==initial-1,"repeated tap serial consumes exactly one round")
		check(world.network.confirmed_flashlight,"server echoes enabled flashlight")
		world.network.input_state.rpc_id(1,Vector2.ZERO,0.0,1.4,false,false,false,2,false)
		await create_timer(0.35).timeout
		check(world.rules.snapshot("local").clip==initial-2,"new tap serial fires after cooldown")
		check(not world.network.confirmed_flashlight,"server echoes disabled flashlight")
	var peer:=world.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer!=null: peer.close()
	OS.kill(server_pid)
	print("Network smoke failures: ",failures)
	quit(1 if failures else 0)
