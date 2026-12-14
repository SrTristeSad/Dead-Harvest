extends SceneTree
const TARGET = preload("res://game/interaction_target.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func look_at_point(world, point: Vector3) -> void:
	world.player.camera.look_at(point,Vector3.UP)
func run() -> void:
	var bounds := AABB(Vector3(-0.5,-0.5,-3),Vector3(1,1,1))
	check(is_equal_approx(TARGET.segment_distance(bounds,Vector3.ZERO,Vector3.FORWARD,4),2),"nearest face")
	check(is_inf(TARGET.segment_distance(bounds,Vector3.ZERO,Vector3.FORWARD,1)),"finite reach")
	check(is_inf(TARGET.segment_distance(bounds,Vector3.ZERO,Vector3.RIGHT,4)),"off axis")
	check(TARGET.segment_distance(bounds,Vector3(0,0,-2.5),Vector3.FORWARD,4)==0.0,"inside bounds")
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.rules.survival_mode=true
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(0,0.9,0)
	var a: Node3D=world.spawn_loot_crate(Vector3(-0.8,0,-1.6),{"wood":1},0.0,true)
	var b: Node3D=world.spawn_loot_crate(Vector3(0.8,0,-2.0),{"wood":1},0.0,true)
	look_at_point(world,b.global_position+Vector3.UP*0.3)
	await physics_frame
	await physics_frame
	check(world.local_interaction_target().get("node")==b,"aimed crate wins over closer crate")
	world.highlight_candidate=null
	world.refresh_interaction_hint()
	check(world.highlight_candidate==b,"visual target follows actual selection")
	look_at_point(world,a.global_position+Vector3.UP*0.3)
	check(world.local_interaction_target().get("node")==a,"switch aim")
	var blocker: StaticBody3D=world.collider(world,Vector3(-0.4,0.9,-0.8),Vector3(0.8,2,0.2))
	await physics_frame
	await physics_frame
	check(world.local_interaction_target().get("node")==blocker,"solid occlusion")
	world.highlight_candidate=null
	world.refresh_interaction_hint()
	check(world.highlight_candidate==null,"wall suppresses crate highlight")
	check(world.collect_loot(world.player,"local").contains("Nenhum"),"cannot collect through wall")
	blocker.queue_free()
	await physics_frame
	await physics_frame
	world.discard_loot(a)
	world.discard_loot(b)
	# Permanent crafted/manual items are non-solid and use lower aim bounds.
	var drop: Node3D=world.spawn_loot_crate(Vector3(0,0,-1.3),{"equipment":{"kind":"pick","tier":0,"wear":0}},0.0)
	check(world.loose_drop(drop),"permanent manual drop classified as loose")
	check(is_instance_valid(drop.get_node_or_null("LooseDropArt")),"pickaxe rendered directly on ground")
	check(not drop.find_children("*","MeshInstance3D",true,false).is_empty(),"loose tool has visible geometry")
	check(drop.find_children("*","Label3D",true,false).is_empty(),"no floating names on loose items")
	check(drop.find_children("*","CollisionShape3D",true,false).is_empty(),"loose items are non-solid")
	look_at_point(world,drop.global_position+Vector3.UP*0.13)
	await physics_frame
	await physics_frame
	check(world.local_interaction_target().get("node")==drop,"lower item can be aimed at")
	world.refresh_interaction_hint()
	check(world.interaction_hint.text.contains("Item no chão"),"contextual prompt identifies loose item")
	look_at_point(world,drop.global_position+Vector3.UP*0.85)
	check(world.local_interaction_target().get("node")!=drop,"no hovering pickup hitbox above loose item")
	drop.set_meta("loot",{"food":1})
	world.refresh_loot_vest(drop)
	check(is_instance_valid(drop.get_node_or_null("LooseDropArt")) and not drop.find_children("*","MeshInstance3D",true,false).is_empty(),"partially collected drop redraws remaining resource")
	world.discard_loot(drop)
	var car := Node3D.new()
	world.add_child(car)
	car.position=Vector3(0,0,-3)
	var parked: StaticBody3D=world.collider(car,Vector3.UP*0.7,Vector3(1.6,1.4,2))
	car.set_meta("parked_body",parked)
	world.cars.append(car)
	look_at_point(world,car.global_position+Vector3.UP*0.7)
	await physics_frame
	await physics_frame
	check(world.aimed_vehicle(4.0)==car,"aimed vehicle")
	look_at_point(world,Vector3(5,1,0))
	check(world.aimed_vehicle(4.0)==null,"nearby but not aimed")
	look_at_point(world,car.global_position+Vector3.UP*0.7)
	var wall: StaticBody3D=world.collider(world,Vector3(0,1,-1),Vector3(2,2,0.2))
	await physics_frame
	await physics_frame
	check(world.aimed_vehicle(4.0)==null,"vehicle occluded")
	print("Interaction 0.56 failures: ",failures)
	quit(1 if failures else 0)
