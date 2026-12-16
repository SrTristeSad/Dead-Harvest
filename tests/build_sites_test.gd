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

func probe(w,at: Vector3) -> Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.5,at-Vector3.UP*2,1)
	return w.get_world_3d().direct_space_state.intersect_ray(ray)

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
	var actor=w.player
	actor.set_physics_process(false)
	pack.wood=200
	var cell:=Vector2i(3,3)
	var center:=BUILD.center(cell)
	var t=w.terrain
	t.heights.resize(t.SIDE*t.SIDE)
	for z in range(t.SIDE):
		for x in range(t.SIDE):
			t.heights[z*t.SIDE+x]=4.0-(x*t.STEP-t.EDGE-10.0)*0.17
	actor.position=Vector3(12,4.9,6)
	await physics_frame
	check(w.SITE.floor_at(w,actor.position)==0,"hill is not an extra storey")
	check(not w.build_error(actor,"local",cell,0,1).is_empty(),"no unanchored wall")
	check(w.try_build_piece(actor,"local",cell,2,0).contains("construída"),"foundation on slope")
	var floor_piece=w.piece_at(BUILD.key(cell,2,0))
	if not is_instance_valid(floor_piece):
		quit(1)
		return
	check(is_equal_approx(floor_piece.position.y,4.0) and is_equal_approx(floor_piece.footing_depth,0.68),"level footing extends to lowest point")
	var before: int=pack.wood
	check(w.try_build_piece(actor,"local",cell+Vector2i.LEFT,2,0).contains("mais alta") and pack.wood==before,"uphill intrusion rejected without cost")
	check(w.try_build_piece(actor,"local",cell+Vector2i.RIGHT,2,0).contains("construída"),"extend downhill")
	var next=w.piece_at(BUILD.key(cell+Vector2i.RIGHT,2,0))
	check(is_instance_valid(next) and is_equal_approx(next.base_y,floor_piece.base_y),"floors align")
	actor.position=Vector3(18,4.9,6)
	check(w.build_error(actor,"local",cell+Vector2i.RIGHT*2,2,0).contains("1,60"),"too steep")
	actor.position=Vector3(14,4.9,6)
	for base in [cell,cell+Vector2i.RIGHT]:
		for side in [0,2]:
			check(w.try_build_piece(actor,"local",base,0,side).contains("construída"),"wall inherits foundation")
		check(w.try_build_piece(actor,"local",base,BUILD.PITCHED_ROOF,0 if base==cell else 1).contains("construída"),"roof placed")
	var roof=w.piece_at(BUILD.key(cell,BUILD.PITCHED_ROOF,0))
	var other=w.piece_at(BUILD.key(cell+Vector2i.RIGHT,BUILD.PITCHED_ROOF,0))
	if not is_instance_valid(roof) or not is_instance_valid(other):
		quit(1)
		return
	check(roof.turn==other.turn and roof.position.y==4.0,"ridge auto aligned above slope")
	check(not roof.gable_ends[1][0].visible and roof.gable_ends[1][1].disabled and not other.gable_ends[-1][0].visible,"seam hides both internal ends and collision")
	check(roof.gable_ends[-1][0].visible and not roof.gable_ends[-1][1].disabled,"outer end retained")
	check(w.demolition_error(floor_piece).contains("sustenta"),"cannot dismantle a supporting base")
	check(w.COTTAGE.roof_direction(w,cell+Vector2i.RIGHT*2,0)==0,"cottage aligns roof without turning its entrance")
	check(w.SITE.roof_turn(w,cell+Vector2i.RIGHT*2,0,6.0,1)==1,"separate heights are independent")
	w.destroy_build_piece(other)
	check(roof.gable_ends[1][0].visible and not roof.gable_ends[1][1].disabled,"roof closed after removal")
	check(w.try_build_piece(actor,"local",cell+Vector2i.RIGHT,BUILD.PITCHED_ROOF,1,0,0,false).contains("construída"),"manual roof placed")
	check(roof.gable_ends[1][0].visible and w.piece_at(BUILD.key(cell+Vector2i.RIGHT,3,0)).turn==1,"manual perpendicular roof does not open the gable")
	w.destroy_build_piece(floor_piece)
	check(not roof in w.build_pieces,"unsupported elevated walls and roof collapse")
	for turn in 4:
		var tile:=Vector2i(3,6+turn*2)
		var at:=BUILD.center(tile)
		actor.position=at+Vector3(0,4.9,-5)
		check(w.try_build_piece(actor,"local",tile,BUILD.TRIANGLE,turn).contains("construída"),"build corner "+str(turn))
		var tri=w.piece_at(BUILD.key(tile,2,0))
		if not is_instance_valid(tri): continue
		check(tri.kind==BUILD.TRIANGLE and tri.save_record()[9]==tri.base_y,"shape and elevation persisted")
		check(w.build_error(actor,"local",tile,2,0)=="Encaixe ocupado","prevent square overlap")
		await physics_frame
		await physics_frame
		var offset:=Vector3(-1,0,-1).rotated(Vector3.UP,turn*PI/2)
		check(probe(w,tri.position+offset).get("collider")==tri,"solid half supports")
		check(probe(w,tri.position-offset).is_empty(),"other half is empty")
		check(w.build_error(actor,"local",tile,0,(turn+2)%4).contains("diagonal"),"empty side cannot support a wall")
		actor.camera.look_at(tri.position+offset+Vector3.UP*0.18)
		check(w.aimed_build_cell(BUILD.DIAGONAL,0,0)==tile and actor.build_turn==turn,"diagonal auto rotation from physical hit")
		check(w.try_build_piece(actor,"local",tile,0,turn).contains("construída"),"solid side supports a wall")
		check(w.try_build_piece(actor,"local",tile,BUILD.DIAGONAL,turn).contains("construída"),"diagonal wall")
		check(w.try_build_piece(actor,"local",tile,BUILD.TRIANGLE,turn,1).contains("construída"),"matched upper slab")
		var upper=w.piece_at(BUILD.key(tile,2,0,1))
		check(is_instance_valid(upper) and is_equal_approx(upper.position.y,tri.position.y+BUILD.HEIGHT),"relative storey height")
	print("Building sites: ",checks," checks, ",failures," failures")
	w.queue_free()
	await process_frame
	quit(1 if failures else 0)
