extends SceneTree
## Real vehicle meshes, entry query and CharacterBody3D on an isolated hill.
var failures := 0
var samples := 0
var worst_gap := 0.0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func measure(world,car: Node3D) -> void:
	var visual: Node3D=car.get_meta("visual")
	var radius: float=car.get_meta("wheel_radius")
	for wheel in car.get_meta("wheels"):
		var center: Vector3=wheel.global_position
		if wheel is MeshInstance3D: center=wheel.global_transform*wheel.get_aabb().get_center()
		var bottom: Vector3=center-visual.global_basis.y*radius
		var gap: float=bottom.y-world.terrain.surface_height_at(bottom.x,bottom.z)
		worst_gap=maxf(worst_gap,absf(gap))
		samples+=1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world.set_process(false)
	world.rules.survival_mode=true
	world.rules.join("tester")
	world.walking_shape=CapsuleShape3D.new()
	var terrain=world.terrain
	terrain.generate(26026)
	for row in terrain.SIDE:
		for col in terrain.SIDE:
			var x: float=col*terrain.STEP-terrain.EDGE
			var z: float=row*terrain.STEP-terrain.EDGE
			terrain.heights[row*terrain.SIDE+col]=10.0+0.25*x-0.5*absf(z)
	var ground:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	collision.shape=terrain.make_mesh().create_trimesh_shape()
	ground.add_child(collision)
	world.add_child(ground)
	world.spawn_remote("tester",Vector3.ZERO,false)
	var driver=world.remote_players.tester
	driver.set_physics_process(false)
	for kind in range(3):
		var start: Vector3=terrain.grounded(Vector3(0,0,-7))
		var car: Node3D=world.spawn_car(start,kind)
		for yaw in [0.0,PI*0.5,PI,-0.65]:
			car.rotation.y=yaw
			car.position=start
			world.update_vehicle_suspension(car,0.0,true)
			measure(world,car)
		car.rotation.y=0.0
		car.position=start+Vector3.UP*1.1
		world.update_vehicle_suspension(car,0.0,true)
		measure(world,car)
		driver.position=start+Vector3(2,1.5,0)
		await physics_frame
		await physics_frame
		var message: String=world.toggle_vehicle(driver,"tester")
		check(driver.car==car,"enter on slope: "+message)
		if driver.car!=car: break
		await physics_frame
		await physics_frame
		for frame in range(120):
			world.drive_vehicle(driver,0.0,-1.0,1.0/60.0,"tester")
			measure(world,car)
			await physics_frame
		check(car.position.z>1.0,"cross crest and drive downhill")
		check(world.release_vehicle(driver,false),"park on slope")
		measure(world,car)
		await physics_frame
		check(driver.get_node("BodyCollision").transform.is_equal_approx(Transform3D.IDENTITY),"walking collider restored")
		world.cars.erase(car)
		car.free()
	check(samples==1512,"four tires on all three vehicles")
	print("Crest crossing samples ",samples,", maximum error (m) ",worst_gap)
	ground.free()
	# Reuse the production height grid across seeds for parked cars.
	for kind in range(3):
		var car: Node3D=world.spawn_car(Vector3.ZERO,kind)
		for map_seed in [17,68,26026,90117,1]:
			terrain.generate(map_seed)
			for hill in terrain.hills:
				for yaw in [0.0,PI*0.25,PI*0.5,PI,-PI*0.25]:
					for offset in [0.0,0.25,0.5,0.75]:
						var p: Vector2=Vector2(hill.x,hill.y)+Vector2.from_angle(yaw)*hill.z*offset
						if not terrain.dry_area(p,3.0): continue
						car.position=terrain.grounded(Vector3(p.x,0,p.y))
						car.rotation.y=yaw
						world.update_vehicle_suspension(car,0.0,true)
						measure(world,car)
	check(samples>10000,"sample generated hills")
	check(worst_gap<0.045,"tire contact error below 4.5 cm")
	print("Slope samples ",samples,", max absolute error (m) ",worst_gap,", failures ",failures)
	world.free()
	quit(1 if failures else 0)
