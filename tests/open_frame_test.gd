extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
const GUIDE = preload("res://game/build_placement.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var w=load("res://game/main.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	w.set_physics_process(false)
	w.set_process(false)
	w.rules.survival_mode=true
	var pack: Dictionary=w.rules.join("local")
	w.make_hud()
	w.make_player()
	var p=w.player
	p.set_physics_process(false)
	pack.wood=200
	var cell:=Vector2i(3,3)
	p.position=Vector3(12,0.9,6)
	var F=w.FRAME
	for kind in [BUILD.POST,BUILD.BEAM,BUILD.HALF_WALL]:
		check(w.build_menu.wheel.KINDS.has(kind) and w.build_menu.piece_buttons.size()>kind,"available in both menus")
		check(BUILD.valid(cell,kind,3,2) and BUILD.supports_material(kind),"all storeys and materials")
	check(not w.try_build_piece(p,"local",cell,BUILD.BEAM,0).contains("construída") and pack.wood==200,"no floating beam or cost")
	check(not w.build_error(p,"local",cell,BUILD.POST,0,1).is_empty(),"no floating post")
	for i in 4:
		check(w.try_build_piece(p,"local",cell,BUILD.POST,i).contains("construída"),"post "+str(i))
		var diagonal:=cell+BUILD.corner(Vector2i.ZERO,i)
		check(BUILD.key(cell,BUILD.POST,i)==BUILD.key(diagonal,BUILD.POST,(i+2)%4),"shared vertex")
	check(w.build_error(p,"local",cell+Vector2i.RIGHT,BUILD.POST,0)=="Encaixe ocupado","one post per vertex")
	check(F.post_count(w,cell,0,0,"visitor",0.0)==0,"owner check")
	var north_west=w.piece_at(BUILD.key(cell,BUILD.POST,0))
	if not is_instance_valid(north_west):
		quit(1)
		return
	var north: Dictionary=F.beam_from_post(w,north_west,north_west.position+Vector3.RIGHT*0.1)
	check(north.get("turn")==0 and north.get("cell")==cell,"direction selects north beam")
	check(F.beam_from_post(w,north_west,north_west.position+Vector3.BACK*0.1).get("turn")==1,"direction selects west beam")
	check(w.try_build_piece(p,"local",cell,BUILD.BEAM,0).contains("construída"),"first beam")
	check(w.try_build_piece(p,"local",cell,BUILD.HALF_WALL,1).contains("construída"),"side guard")
	check(w.roof_supports(cell,"local")==1 and not w.supported(cell,3,0,"local",0),"half wall never supports a deck")
	check(w.try_build_piece(p,"local",cell,BUILD.BEAM,2).contains("construída"),"second beam")
	check(w.try_build_piece(p,"local",cell,3,0).contains("construída"),"covered garage")
	var records: Array=[]
	for piece in w.build_pieces:
		records.append({"cell":piece.cell,"kind":piece.kind,"turn":piece.turn,"level":piece.level})
	check(preload("res://game/starter_guide.gd").shelter_progress(records).done,"open frame counts as covered shelter")
	check(w.try_build_piece(p,"local",cell,BUILD.BEAM,1).contains("construída"),"beam and guard share side")
	check(w.build_error(p,"local",cell,0,2).contains("viga"),"no full wall over beam")
	check(w.try_build_piece(p,"local",cell,BUILD.HALF_WALL,3,1).contains("construída"),"guard on roof deck")
	check(pack.wood==156,"frame and roof charged once")
	var beam=w.piece_at(BUILD.key(cell,BUILD.BEAM,0))
	check(is_instance_valid(beam) and beam.nav_rects().is_empty(),"beam clears navigation")
	check(w.demolition_error(north_west).contains("sustenta"),"loaded post cannot be dismantled")
	await physics_frame
	await physics_frame
	p.camera.look_at(Vector3(12,2.68,10))
	check(w.aimed_build_cell(BUILD.HALF_WALL,2,0)==cell and p.build_turn==0,"aim below beam")
	# Real driving body goes through both end spans without impact.
	w.collider(w,Vector3.DOWN*0.5,Vector3(80,1,80))
	var car=w.spawn_car(Vector3(12,0,4),0)
	car.rotation.y=0
	var size: Vector3=car.get_meta("size")
	p.position=car.position+Vector3.UP*size.y*0.5
	p.rotation.y=PI
	p.car=car
	var shape:=BoxShape3D.new()
	shape.size=size
	p.get_node("BodyCollision").shape=shape
	car.set_meta("driver","local")
	car.set_meta("engine_started",true)
	car.get_meta("parked_body").collision_layer=0
	await physics_frame
	await physics_frame
	for i in 95:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	check(car.position.z>16.5 and int(car.get_meta("integrity"))==100,"car passes two overhead beams")
	w.spawn_build_piece(cell,2,0,"local")
	p.position=Vector3(12,size.y*0.5,4)
	car.position=Vector3(12,0,4)
	p.drive_speed=0.0
	p.velocity=Vector3.ZERO
	await physics_frame
	await physics_frame
	for i in 95:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	check(car.position.z>16.5 and int(car.get_meta("integrity"))==100,"garage threshold "+str(car.position)+" hp="+str(car.get_meta("integrity")))
	# Cross the side of the garage: the same body must stop at the guard.
	p.position=Vector3(4,size.y*0.5,12)
	car.position=Vector3(4,0,12)
	p.rotation.y=-PI/2
	car.rotation.y=PI/2
	p.drive_speed=0.0
	p.velocity=Vector3.ZERO
	await physics_frame
	await physics_frame
	for i in 65:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	check(car.position.x<9.0 and int(car.get_meta("integrity"))<100,"half wall blocks car and takes impact")
	var hp: int=car.get_meta("integrity")
	p.position=Vector3(10,size.y*0.5,4)
	car.position=Vector3(10,0,4)
	p.rotation.y=PI
	car.rotation.y=0
	p.drive_speed=0.0
	p.velocity=Vector3.ZERO
	await physics_frame
	await physics_frame
	for i in 55:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	check(car.position.z<9.0 and int(car.get_meta("integrity"))<hp,"a direct strike on a pillar blocks the car")
	w.destroy_build_piece(north_west)
	check(not beam in w.build_pieces and w.roof_supports(cell,"local")==1,"loss of post breaks both connecting beams")
	check(not is_instance_valid(w.piece_at(BUILD.key(cell,3,0))) and not is_instance_valid(w.piece_at(BUILD.key(cell,BUILD.HALF_WALL,3,1))),"roof and upper rail fall")
	check(is_instance_valid(w.piece_at(BUILD.key(cell,BUILD.HALF_WALL,1))),"independent ground rail survives")
	# A triangular cutout is empty unless a different slab owns that corner.
	var corner_cell:=Vector2i(6,3)
	w.spawn_build_piece(corner_cell,BUILD.TRIANGLE,2,"local")
	check(not F.post_site(w,corner_cell,0,0,"local").error.is_empty(),"no post on the missing corner")
	var adjacent=w.spawn_build_piece(corner_cell+Vector2i.UP,2,0,"local")
	check(F.post_site(w,corner_cell,0,0,"local").error.is_empty(),"adjacent square provides the corner")
	check(not F.post_site(w,corner_cell,0,0,"local",adjacent).error.is_empty(),"excluding adjacent support restores the gap")
	var balcony:=Vector2i(6,6)
	w.spawn_build_piece(balcony,2,0,"local",0,0,1.2)
	for i in 4: w.spawn_build_piece(balcony,BUILD.POST,i,"local")
	for i in [1,3]: w.spawn_build_piece(balcony,BUILD.BEAM,i,"local")
	var deck=w.spawn_build_piece(balcony,2,0,"local",1)
	check(w.supported(balcony,2,0,"local",1) and is_equal_approx(deck.position.y,4.0),"suspended storey at beam height")
	for i in 4: w.spawn_build_piece(balcony,BUILD.POST,i,"local",1)
	for i in [0,2]: w.spawn_build_piece(balcony,BUILD.BEAM,i,"local",1)
	w.spawn_build_piece(balcony,BUILD.HALF_WALL,2,"local",1)
	var cover=w.spawn_build_piece(balcony,BUILD.PITCHED_ROOF,0,"local",1)
	check(w.supported(balcony,BUILD.PITCHED_ROOF,0,"local",1),"upper covered balcony")
	w.destroy_build_piece(w.piece_at(BUILD.key(balcony,2,0)))
	check(not cover in w.build_pieces and not deck in w.build_pieces,"no self-supporting frame after base loss")
	print("Open frame: ",checks," checks, ",failures," failures")
	w.queue_free()
	await process_frame
	quit(1 if failures else 0)
