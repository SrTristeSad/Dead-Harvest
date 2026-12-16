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

const S=preload("res://game/build_stability.gd")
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
	pack.wood=100
	var room:=Vector2i(3,3)
	var balcony:=room+Vector2i.RIGHT
	var far:=balcony+Vector2i.RIGHT
	actor.position=Vector3(16,0.9,7)
	var wall=w.spawn_build_piece(room,0,1,"local")
	var back=w.spawn_build_piece(room,0,2,"local")
	check(S.rating(w,balcony,2,0,"local",1,0)==0,"walls without deck cannot extend")
	check(S.rating(w,room,3,0,"local",0,0)==100,"direct support")
	var deck=w.spawn_build_piece(room,3,0,"local")
	check(S.rating(w,balcony,2,0,"local",1,0)==50,"one overhang")
	check(S.rating(w,balcony,3,0,"local",0,0)==50,"flat ceiling works as floor")
	check(S.rating(w,balcony,BUILD.PITCHED_ROOF,0,"local",0,0)==0,"pitched roof still needs walls")
	check(S.rating(w,balcony,2,0,"local",1,0.4)==0,"no height mismatch")
	check(S.rating(w,balcony,2,0,"visitor",1,0)==0,"ownership enforced")
	check(S.rating(w,balcony+Vector2i.UP,2,0,"local",1,0)==0,"no corner-only connection")
	check(w.try_build_piece(actor,"local",balcony,2,0,1).contains("construída"),"build balcony in survival")
	var extension=w.piece_at(BUILD.key(balcony,2,0,1))
	check(pack.wood==94 and is_instance_valid(extension),"one payment")
	check(w.demolition_error(deck).contains("sustenta piso"),"dependent floor named before demolition")
	actor.position=Vector3(16,0.9,8)
	check(w.structure_menu.open(extension) and w.structure_menu.condition.text.contains("50%"),"inspect stability in renovation")
	w.structure_menu.close()
	for percent in [50,75,100]:
		w.update_build_guide(balcony,2,0,1,true,percent)
		check(w.build_guide_material.albedo_color.is_equal_approx(S.tint(percent)),"guide color "+str(percent))
		var label:=GUIDE.preview_text(2,1,pack,0,true,"",0,false,S.summary(percent))
		check(label.contains(str(percent)+"%") and not label.contains("0/2"),"accurate stability label")
	w.update_build_guide(balcony,2,0,1,false,100)
	check(w.build_guide_material.albedo_color==GUIDE.INVALID_COLOR,"rejected placement stays red")
	check(w.demolition_error(wall).contains("sustenta"),"wall protected")
	check(not w.try_build_piece(actor,"local",far,2,0,1).contains("construída") and pack.wood==94,"no infinite overhang or charge")
	var extra=w.spawn_build_piece(balcony,0,2,"local")
	check(S.rating(w,balcony,2,0,"local",1,0)==75,"one additional wall")
	var second=w.spawn_build_piece(balcony,0,0,"local")
	check(S.rating(w,balcony,2,0,"local",1,0)==100,"reinforced with walls")
	check(w.demolition_error(deck).is_empty(),"independent when reinforced")
	check(w.try_build_piece(actor,"local",far,3,0,0).contains("construída"),"extend from reinforced room")
	check(w.demolition_error(second).contains("sustenta"),"indirect support protected")
	w.destroy_build_piece(second)
	check(not is_instance_valid(w.piece_at(BUILD.key(far,2,0,1))) and extension in w.build_pieces,"second extension falls, first survives")
	w.destroy_build_piece(extra)
	w.destroy_build_piece(back)
	check(not deck in w.build_pieces and not extension in w.build_pieces,"two unsupported decks cannot form loop")
	w.remove_owner_pieces("local")
	# A diagonal cut cannot support a deck on a missing side.
	w.spawn_build_piece(room,BUILD.TRIANGLE,0,"local")
	w.spawn_build_piece(room,0,0,"local")
	w.spawn_build_piece(room,0,1,"local")
	w.spawn_build_piece(room,BUILD.TRIANGLE,0,"local",1)
	check(S.rating(w,balcony,2,0,"local",1,0)==0,"no load on the missing edge of a triangle")
	check(S.rating(w,room+Vector2i.UP,2,0,"local",1,0)==75,"full edge can carry a deck")
	w.remove_owner_pieces("local")
	# An upper storey extending downhill retains its elevation.
	var terrain=w.terrain
	terrain.heights.resize(terrain.SIDE*terrain.SIDE)
	for z in terrain.SIDE:
		for x in terrain.SIDE:
			terrain.heights[z*terrain.SIDE+x]=5.0-(x*terrain.STEP-terrain.EDGE-10.0)*0.15
	actor.position=Vector3(16,5.9,7)
	for i in [2,0,1,3]:
		check(w.try_build_piece(actor,"local",room,i,1 if i==1 else 0).contains("construída"),"slope room "+str(i))
	check(w.try_build_piece(actor,"local",balcony,2,0,1).contains("construída"),"downhill overhang")
	var raised=w.piece_at(BUILD.key(balcony,2,0,1))
	check(is_instance_valid(raised) and is_equal_approx(raised.position.y,5.0+BUILD.HEIGHT),"matching foundation height")
	check(w.SITE.floor_at(w,BUILD.center(balcony)+Vector3.UP*8.88)==1,"floor above slope")
	check(w.try_build_piece(actor,"local",balcony,0,0,1).contains("construída"),"wall on elevated balcony")
	var front=w.piece_at(BUILD.key(balcony,0,0,1))
	check(is_instance_valid(front) and front.position.y==raised.position.y,"wall aligned")
	print("Deck support checks: ",checks," failures: ",failures)
	w.queue_free()
	await process_frame
	quit(1 if failures else 0)
