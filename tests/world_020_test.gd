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
	world.player.position=Vector3(20,1,20)
	world.make_tree(Vector3(20,0,18),4.0,true)
	await physics_frame
	await physics_frame
	var event: Dictionary=world.resolve_attack("local",world.player,Vector3(20,1.5,20),Vector3.FORWARD,true)
	check(event.get("wood_gain",0)==4,"tree still yields wood")
	check(BUILD.decode(BUILD.encode(Vector2i(-29,29)))==Vector2i(-29,29),"cell encoding round trip")
	check(not BUILD.valid(BUILD.decode(-1),0,0),"bad cell rejected")
	var cell := Vector2i(10,10)
	check(BUILD.key(cell,0,0)==BUILD.key(cell+Vector2i(0,-1),1,2),"shared wall edge has canonical key")
	world.player.position=Vector3(40,1,46)
	check(world.try_build_piece(world.player,"local",cell,0,0).contains("Madeira"),"no free building")
	world.rules.players.local.wood=100
	check(world.try_build_piece(world.player,"local",cell,3,0).contains("duas"),"roof requires walls")
	world.mark_solid(Vector3(40,0,38),Vector3.ONE)
	check(world.try_build_piece(world.player,"local",cell,0,0).contains("ocupado"),"terrain collision")
	world.building_bounds.pop_back()
	check(world.try_build_piece(world.player,"local",cell,0,0).contains("construída"),"wall built")
	check(world.try_build_piece(world.player,"local",cell+Vector2i(0,-1),1,2).contains("ocupado"),"duplicate edge blocked")
	check(world.try_build_piece(world.player,"local",cell,1,1).contains("construída"),"doorway built")
	check(world.try_build_piece(world.player,"local",cell,2,0).contains("construída"),"floor built")
	check(world.try_build_piece(world.player,"local",cell,3,0).contains("construída"),"supported roof built")
	check(world.rules.players.local.wood==68,"only valid builds charge wood")
	check(world.build_pieces.size()==4,"four pieces")
	var wall: Node3D=world.piece_at(BUILD.key(cell,0,0))
	wall.hit(150,"local")
	check(world.build_pieces.size()==2,"wall destroyed and unsupported roof collapses")
	check(world.try_build_piece(world.player,"local",Vector2i(28,28),0,0).contains("longe"),"far placement blocked")
	world.remove_owner_pieces("local")
	check(world.build_pieces.is_empty(),"owner cleanup")
	world.client_mode=true
	check(world.try_build_piece(world.player,"local",cell,0,0).contains("indisponível"),"client cannot build locally")
	world.network.sync_entities([[99,"piece",cell,0,0,"p1",60]])
	check(world.build_pieces.size()==1 and world.build_pieces[0].hp==60,"replica health")
	world.network.sync_entities([])
	check(world.build_pieces.is_empty(),"replica removed")
	check(world.network.VERSION>=21,"protocol supports modular construction")
	print("World 0.20 failures: ",failures)
	quit(1 if failures else 0)
