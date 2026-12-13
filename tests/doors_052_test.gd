extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
const PIECE = preload("res://game/build_piece.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var cell := Vector2i(10,10)
	check(BUILD.valid(cell,BUILD.DOOR,0,2),"door allowed on upper floors")
	check(not BUILD.valid(cell,6,0,2),"gate still ground only")
	check(BUILD.key(cell,BUILD.DOOR,0)==BUILD.key(cell,1,0),"same shared edge")
	check(BUILD.LEVEL_STRIDE>=BUILD.NAMES.size()*4,"unique preview keys")
	check(BUILD.parts(1)==BUILD.parts(BUILD.DOOR),"legacy frame unchanged")
	var ghost=PIECE.new()
	ghost.configure(cell,BUILD.DOOR,0,"local",true)
	root.add_child(ghost)
	check(ghost.door_panel!=null and ghost.door_collision==null,"preview has no collision")
	ghost.free()
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(40,1,35.5)
	world.rules.players.local.wood=20
	var door=world.spawn_build_piece(cell,BUILD.DOOR,0,"local")
	world.spawn_build_piece(cell,0,1,"local")
	check(world.roof_supports(cell,"local")==2,"door supports roof")
	check(not door.gate_open and door.door_collision!=null,"closed door collision")
	var closed: Transform3D=door.door_collision.transform
	var closed_nav: Array=door.nav_rects()
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Abrindo porta","open via maintenance")
	for i in range(12): door.tick_door(0.05)
	check(door.gate_open and door.door_collision.transform.is_equal_approx(door.door_panel.transform),"open leaf collision follows model")
	check(not door.door_collision.transform.is_equal_approx(closed) and door.nav_rects()!=closed_nav,"open changes collision and navigation")
	check(world.rules.players.local.wood==20,"opening costs nothing")
	world.player.position=Vector3(40,1,38.6)
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Porta bloqueada" and door.gate_open,"occupied sweep blocks closing")
	world.player.position=Vector3(40,1,35.5)
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Fechando porta","close clear door")
	for i in range(12): door.tick_door(0.05)
	check(not door.gate_open and door.door_collision.transform.is_equal_approx(closed),"closed collision restored")
	check(world.rules.players.local.wood==20,"closing costs nothing")
	door.set_health(75)
	door.set_door_open(true)
	check(door.hp==75,"opening preserves health")
	var upper=world.spawn_build_piece(cell,BUILD.DOOR,2,"local",1)
	check(upper.nav_rects().is_empty(),"upper floor not projected onto ground")
	print("Doors 0.52 failures: ",failures)
	quit(1 if failures else 0)
