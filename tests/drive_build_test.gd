extends SceneTree
const CONTACT=preload("res://game/vehicle_contact.gd")
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		printerr("FAIL: ",label)
		failures+=1

func _initialize() -> void:
	call_deferred("run")

func walk(actor,frames: int) -> void:
	for step in frames:
		actor.velocity=Vector3(0,-0.2,-3)
		if actor.is_on_floor(): actor.step_onto_building(Vector3(0,0,-0.05))
		actor.move_and_slide()
		await physics_frame

func run() -> void:
	var w=load("res://game/main.tscn").instantiate()
	root.add_child(w)
	w.rules.survival_mode=true
	w.make_hud()
	var pack: Dictionary=w.rules.join("local")
	w.make_player()
	var p=w.player
	p.set_physics_process(false)
	w.safe=0.0
	w.collider(w,Vector3.DOWN*0.5,Vector3(80,1,80))
	var car: Node3D=w.spawn_car(Vector3.ZERO,0)
	car.rotation.y=0
	var size: Vector3=car.get_meta("size")
	p.position=Vector3(0,size.y*0.5,0)
	p.rotation.y=PI
	p.car=car
	var shape:=BoxShape3D.new()
	shape.size=size
	p.get_node("BodyCollision").shape=shape
	car.set_meta("driver","local")
	car.set_meta("engine_started",true)
	car.get_meta("parked_body").collision_layer=0
	w.wildlife=w.WILDLIFE.new()
	w.add_child(w.wildlife)
	w.wildlife.world=w
	var animal=w.wildlife.spawn_animal("deer","Deer",1.25,false,Vector3(0,0,4))
	animal.set_physics_process(false)
	var sample:=preload("res://game/wildlife_actor.gd").new()
	sample.species="fox"
	var small:=CONTACT.impact(10,CONTACT.weight(sample,true,false))
	sample.species="bull"
	var large:=CONTACT.impact(10,CONTACT.weight(sample,true,false))
	sample.juvenile=true
	check(large>small and large>CONTACT.impact(10,CONTACT.weight(sample,true,false)),"adult, juvenile and small animal collisions")
	sample.free()
	var tree:=StaticBody3D.new()
	tree.set_meta("wood_source",true)
	var rock:=StaticBody3D.new()
	rock.set_meta("stone_source",true)
	w.add_child(rock)
	check(CONTACT.impact(10,CONTACT.weight(tree,false,false))>large,"tree damage")
	check(CONTACT.impact(10,CONTACT.weight(rock,false,false))>0,"rock damage")
	check(CONTACT.impact(10,1.9)>CONTACT.impact(4,1.9) and CONTACT.impact(0,1.9)==0,"closing speed")
	tree.free()
	rock.free()
	w.collider(w,Vector3(0,1,11),Vector3(8,2,0.4))
	await physics_frame
	await physics_frame
	for i in 38:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	var hp: int=car.get_meta("integrity")
	check(animal.dead and not animal.harvest_remaining.is_empty(),"moving car hits deer and retains harvest")
	check(hp<100 and hp>0,"animal collision damages car")
	for i in 47:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	var left: int=car.get_meta("integrity")
	check(left<hp and left>0,"solid obstacle damaged car")
	for i in 18:
		w.drive_vehicle(p,0,-1,1.0/60.0,"local")
		await physics_frame
	check(left==car.get_meta("integrity"),"holding accelerator against wall does not repeatedly charge collision")
	var old:=car.position
	car.position.y=w.TERRAIN.WATER_Y-0.25
	check(w.vehicle_engine_running(car),"shallow crossing")
	car.position.y=w.TERRAIN.WATER_Y-1.1
	check(not w.vehicle_engine_running(car),"submerged engine")
	w.drive_vehicle(p,0,-1,1.0/60.0,"local")
	check(not car.get_meta("engine_started"),"engine remains off")
	car.position=old
	car.set_meta("cargo",{"wood":5})
	w.VEHICLE_CONTACT.take_hit(w,car,100)
	check(p.car==null and pack.hp==100 and car.get_meta("cargo").wood==5,"safe exit and cargo")
	check(car.get_meta("integrity")==0 and not w.vehicle_engine_running(car),"vehicle wreck")
	check(car.get_meta("burned",false),"fuel ignites")
	var dry: Node3D=w.spawn_car(Vector3(24,0,0),0)
	dry.set_meta("fuel",0.0)
	var original_count:=dry.get_child_count()
	CONTACT.take_hit(w,dry,101)
	check(not dry.get_meta("burned",false) and dry.get_child_count()==original_count and dry in w.cars and not w.vehicle_engine_running(dry),"empty tank stays broken, no explosion")
	var children:=car.get_child_count()
	w.VEHICLE_CONTACT.take_hit(w,car,100)
	check(car.get_child_count()==children,"explosion once")
	await physics_frame
	p.position=Vector3(12,0.91,4)
	p.rotation.y=0
	var cell:=Vector2i(3,0)
	pack.backpack=true
	pack.backpack_tier=3
	pack.wood=59
	w.RULES.CARRY.sync(pack)
	w.COTTAGE.build(w,cell,2,0)
	check(w.build_pieces.is_empty() and pack.wood==59,"all or nothing payment")
	pack.wood=60
	w.RULES.CARRY.sync(pack)
	var reason: String=w.COTTAGE.build(w,cell,2,0)
	check(w.build_pieces.size()==6 and pack.wood==0,"six parts paid exactly once "+reason)
	if w.build_pieces.size()==6:
		await walk(p,54)
		check(p.position.z>2,"closed door blocks entry")
		w.build_pieces[1].set_door_open(true)
		await walk(p,52)
		check(p.position.z<1.0 and p.position.y>1.0,"no jump at threshold "+str(p.position))
	p.position=Vector3(-12,0.91,3.4)
	w.spawn_build_piece(Vector2i(-3,0),2,0,"local")
	w.spawn_build_piece(Vector2i(-3,0),w.BUILD.STAIRS,0,"local")
	w.spawn_build_piece(Vector2i(-3,-1),3,0,"local")
	await physics_frame
	await walk(p,142)
	check(p.position.z< -2.3 and p.position.y>3.7,"continuous ascent to upper landing "+str(p.position))
	w.free()
	print("Car and building checks: ",checks," failures: ",failures)
	quit(1 if failures else 0)
