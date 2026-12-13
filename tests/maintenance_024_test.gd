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
	world.player.position=Vector3(40,1,41)
	world.rules.players.local.wood=20
	var cell := Vector2i(10,10)
	var key := BUILD.key(cell,0,0)
	var wall: Node3D=world.spawn_build_piece(cell,0,0,"local")
	world.spawn_build_piece(cell,0,1,"local")
	var roof: Node3D=world.spawn_build_piece(cell,3,0,"local")
	wall.set_health(75)
	check(BUILD.repair_cost(0,150)==0 and BUILD.repair_cost(0,75)==3,"repair rounding")
	await physics_frame
	await physics_frame
	check(world.maintain_aimed_piece(world.player,"local","edit_piece").contains("editada"),"aimed wall edit")
	var entry: Node3D=world.piece_at(key)
	check(entry.kind==1 and entry.hp==60 and entry!=wall,"same edge and damage ratio")
	check(world.rules.players.local.wood==18 and world.build_pieces.has(roof),"cost and roof preserved")
	world.player.position=Vector3(40,1,38)
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",entry,"edit_piece").contains("ocupada"),"cannot close on a player")
	check(world.rules.players.local.wood==18,"blocked edit costs nothing")
	world.player.position=Vector3(40,1,41)
	await physics_frame
	await physics_frame
	check(world.maintain_piece(world.player,"local",entry,"edit_piece").contains("editada"),"clear opening can be closed")
	wall=world.piece_at(key)
	check(wall.kind==0 and wall.hp==75,"roundtrip preserves damage")
	check(world.rules.players.local.wood==16 and world.build_pieces.has(roof),"second edit cost and support")
	world.rules.join("p2")
	check(world.maintain_piece(world.player,"p2",wall,"repair_piece").contains("não é sua"),"ownership checked")
	world.player.position=Vector3(40,1,55)
	check(world.maintain_piece(world.player,"local",wall,"repair_piece").contains("longe"),"distance checked")
	world.player.position=Vector3(40,1,41)
	check(world.maintain_piece(world.player,"local",wall,"repair_piece").contains("Reparada"),"repair succeeds")
	check(wall.hp==150 and world.rules.players.local.wood==13,"repair charged once")
	check(world.maintain_piece(world.player,"local",wall,"repair_piece").contains("intacta"),"no charge for full HP")
	check(world.rules.players.local.wood==13,"intact free")
	wall.set_health(1)
	world.rules.players.local.wood=0
	check(world.maintain_piece(world.player,"local",wall,"repair_piece").contains("insuficiente") and wall.hp==1,"no free repair")
	world.remove_owner_pieces("local")
	world.client_mode=true
	world.network.sync_entities([[101,"piece",cell,0,0,"p1",75,0]])
	var replica: Node3D=world.build_pieces[0]
	check(world.maintain_piece(world.player,"local",replica,"repair_piece").contains("indisponível"),"client cannot alter authority")
	world.network.sync_entities([[102,"piece",cell,1,0,"p1",60,0]])
	check(world.build_pieces.size()==1 and world.build_pieces[0].kind==1 and world.build_pieces[0].hp==60,"replacement replicated without duplicate")
	world.network.sync_entities([[102,"piece",cell,1,0,"p1",120,0]])
	check(world.build_pieces[0].hp==120,"repair replicated")
	world.network.sync_entities([])
	print("Maintenance 0.24 failures: ",failures)
	quit(1 if failures else 0)
