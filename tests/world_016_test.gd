extends SceneTree
const LAYOUT = preload("res://game/map_layout.gd")
const NAV = preload("res://game/navigation.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var layout := LAYOUT.new()
	layout.generate(19)
	check(layout.EDGE==120.0 and layout.lots.size()==36,"expanded map")
	var nav := NAV.new()
	nav.configure([Rect2(94,-3,4,6)])
	var route := nav.route(Vector3(88,1,0),Vector3(108,1,0))
	check(not route.is_empty() and route[-1].distance_to(Vector3(108,1,0))<NAV.CELL,"navigation beyond old boundary")
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(0,1,8)
	world.spawn_mob(Vector3(4,0,8),false)
	var zombie=world.mobs.back()
	zombie.set_physics_process(false)
	var car := Node3D.new()
	world.add_child(car)
	world.runover(car,zombie,"local",2.0)
	check(zombie.hp==60,"low speed does not kill")
	world.runover(car,zombie,"local",7.0)
	check(zombie.dead and world.rules.players.local.food==1,"lethal hit awards food once")
	world.spawn_mob(Vector3(8,0,8),true)
	var boss=world.mobs.back()
	boss.set_physics_process(false)
	world.runover(car,boss,"local",7.0)
	world.runover(car,boss,"local",7.0)
	check(boss.hp==600,"boss impact damage and cooldown")
	world.rules.join("peer")
	world.spawn_remote("peer",Vector3(10,1,8),false)
	var peer=world.remote_players.peer
	peer.set_physics_process(false)
	peer.invulnerable=0.0
	world.runover(car,peer,"local",7.0)
	check(peer.pose_epoch==1 and world.rules.players.local.score>=62,"lethal PvP contact awards score")
	print("World 0.16 failures: ",failures)
	quit(1 if failures else 0)
