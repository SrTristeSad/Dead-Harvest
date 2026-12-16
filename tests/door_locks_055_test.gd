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
	for kind in [BUILD.DOOR,BUILD.REINFORCED_DOOR,6]:
		var piece=PIECE.new()
		piece.configure(cell,kind,0,"local")
		check(not piece.locked and piece.can_lock(),"closed default is unlocked")
		check(piece.set_locked(true) and piece.locked,"lock closed piece")
		var record: Array=piece.save_record()
		check(record.size()==8 and record[6]==[] and record[7]==true,"save lock without motion")
		piece.set_locked(false)
		piece.restore_lock(record)
		check(piece.locked,"restore lock")
		piece.restore_lock(record.slice(0,6))
		check(not piece.locked,"legacy record defaults unlocked")
		if kind==6: piece.set_gate_open(true)
		else: piece.set_door_open(true)
		check(not piece.set_locked(true),"open piece cannot lock")
		piece.restore_lock(record)
		check(not piece.locked,"reject inconsistent record")
		if kind!=6:
			piece.set_door_open(false)
			piece.begin_door_motion(true)
			check(not piece.set_locked(true),"moving door cannot lock")
			check(piece.save_record().size()==7,"legacy motion field retained")
			piece.set_door_open(false)
			piece.set_locked(true)
			piece.begin_door_motion(true)
			check(not piece.door_moving,"locked door rejects motion")
		piece.free()
	var wall=PIECE.new()
	wall.configure(cell,0,0,"local")
	check(not wall.set_locked(true),"wall cannot lock")
	wall.free()
	var ghost=PIECE.new()
	ghost.configure(cell,BUILD.DOOR,0,"local",true)
	check(not ghost.set_locked(true),"preview cannot lock")
	ghost.free()
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(40,1,35.5)
	var door=world.spawn_build_piece(cell,BUILD.DOOR,0,"local")
	check(world.maintain_piece(world.player,"local",door,"lock_piece")=="Trancada","owner locks")
	check(world.maintain_piece(world.player,"local",door,"edit_piece")=="Trancada • B → Reformar → Destrancar","locked door rejects interaction")
	check(not door.door_moving,"locked interaction leaves door still")
	var initial_hp: int=door.hp
	door.hit(5)
	check(door.hp==initial_hp-5 and door.locked,"lock does not stop damage")
	check(world.maintain_piece(world.player,"local",door,"lock_piece")=="Destrancada","owner unlocks")
	door.builder_id="other"
	check(world.maintain_piece(world.player,"local",door,"lock_piece")=="Esta estrutura não é sua","ownership enforced")
	door.builder_id="local"
	world.player.position=Vector3(500,1,500)
	check(world.maintain_piece(world.player,"local",door,"lock_piece")=="Muito longe","reach enforced")
	print("Door locks 0.55 failures: ",failures)
	quit(1 if failures else 0)
