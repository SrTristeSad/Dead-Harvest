extends SceneTree
const CONTACT=preload("res://game/vehicle_contact.gd")
var failures:=0
var count:=0

func check(ok: bool,label: String) -> void:
	count+=1
	if not ok:
		printerr("FAIL: ",label)
		failures+=1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var w=load("res://game/main.tscn").instantiate()
	root.add_child(w)
	w.rules.survival_mode=true
	w.make_hud()
	var state: Dictionary=w.rules.join("local")
	w.make_player()
	var driver=w.player
	driver.set_physics_process(false)
	w.safe=0.0
	w.collider(w,Vector3.DOWN*0.5,Vector3(80,1,80))
	var car: Node3D=w.spawn_car(Vector3.ZERO,0)
	car.rotation.y=0.0
	var size: Vector3=car.get_meta("size")
	driver.position=Vector3(0,size.y*0.5,0)
	driver.rotation.y=PI
	driver.car=car
	var box:=BoxShape3D.new()
	box.size=size
	driver.get_node("BodyCollision").shape=box
	car.set_meta("driver","local")
	car.set_meta("engine_started",true)
	car.get_meta("parked_body").collision_layer=0
	var mob=w.spawn_mob(Vector3(0,0,size.z*0.5+0.44),false)
	mob.set_physics_process(false)
	await physics_frame
	await physics_frame
	var hp: int=state.hp
	check(mob.strike_prey(driver,1.65),"bumper in reach")
	check(state.hp==hp and car.get_meta("components").engine<100.0,"vehicle absorbs damage")
	var integrity: int=car.get_meta("integrity")
	var start:=car.position
	for i in range(29):
		w.drive_vehicle(driver,0.0,-1.0,1.0/60.0,"local")
		await physics_frame
	check(car.position.z-start.z>0.7 and driver.drive_speed>w.RUNOVER_SPEED,"accelerates against a zombie from rest")
	check(car.get_meta("integrity")<integrity,"zombie contact damages car")
	check(mob.dead,"existing speed threshold still works")
	w.collider(w,Vector3(0,1,7),Vector3(10,2,0.4))
	for i in range(45):
		w.drive_vehicle(driver,0.0,-1.0,1.0/60.0,"local")
		await physics_frame
	check(car.position.z<6.9-size.z*0.5 and driver.drive_speed<2.0,"wall still stops car")
	var herd: Array=[]
	for i in range(5):
		var other=w.spawn_mob(car.position+Vector3(size.x*0.5+0.44,0,(i-2)*0.9),false)
		other.set_physics_process(false)
		herd.append(other)
		var push:=CONTACT.pressure(car,herd)
		check(push.x< -0.3 if i==4 else push==Vector3.ZERO,"pressure threshold "+str(i+1))
	var lateral: float=car.position.x
	CONTACT.step(w,1.0/60.0)
	w.drive_vehicle(driver,0.0,0.0,1.0/60.0,"local")
	check(car.position.x<lateral,"five nearby zombies actually move the car")
	herd.back().dead=true
	check(CONTACT.pressure(car,herd)==Vector3.ZERO,"dead actors excluded")
	for other in herd: other.queue_free()
	await physics_frame
	var bull:=preload("res://game/wildlife_actor.gd").new()
	w.add_child(bull)
	bull.set_physics_process(false)
	bull.species="bull"
	bull.global_position=car.global_position+Vector3(2,0.9,0)
	CONTACT.bull_impact(w,car,bull)
	check(car.get_meta("push_velocity").x<0 and car.get_meta("rolled")==0,"bull pushes")
	w.rules.time+=1.5
	CONTACT.bull_impact(w,car,bull)
	check(car.get_meta("rolled")!=0 and not w.vehicle_engine_running(car),"second side hit overturns car")
	check(w.release_car(true),"exit a rolled car")
	await physics_frame
	driver.position=Vector3(-6,1,-4)
	await physics_frame
	check(CONTACT.roll(w,car,0) and car.get_meta("size")==size,"recover upright")
	var parked_at:=car.position
	car.set_meta("push_velocity",Vector3.LEFT*3.0)
	CONTACT.step(w,1.0/60.0)
	check(car.position.x<parked_at.x,"parked car can be pushed")
	w.hurt_player(7,"",true,"melee")
	check(state.hp<hp,"outside vehicle normal damage")
	w.free()
	print("Vehicle contact checks: ",count," failures: ",failures)
	quit(1 if failures else 0)
