extends SceneTree
const RAIN = preload("res://game/sheltered_rain.gd")
const WEATHER = preload("res://game/weather.gd")

func _initialize() -> void:
	call_deferred("run")

func solid(parent: Node3D,at: Vector3,size: Vector3,angle: float=0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position=at
	body.rotation.z=angle
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=size
	col.shape=shape
	body.add_child(col)
	parent.add_child(body)
	return body

func run() -> void:
	var group := Node3D.new()
	root.add_child(group)
	solid(group,Vector3(0,-0.5,0),Vector3(60,1,60))
	var roof := solid(group,Vector3(0,3,0),Vector3(12,0.2,12))
	var tilted := solid(group,Vector3(15,4,0),Vector3(6,0.2,6),deg_to_rad(18.0))
	var rain=WEATHER.make_rain(group)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D=group.get_world_3d().direct_space_state
	assert(is_equal_approx(RAIN.surface_y(space,Vector2.ZERO,16.0),3.1))
	assert(is_zero_approx(RAIN.surface_y(space,Vector2(8,0),16.0)))
	assert(RAIN.surface_y(space,Vector2(15,0),16.0)>4.0)
	assert(is_equal_approx(RAIN.surface_y(space,Vector2(90,90),16.0),RAIN.WATER_Y))
	rain.set_budget(120)
	for i in range(100): rain.step(Vector3(0,1,0),space,1.0,1.0/60.0)
	assert(rain.positions.size()>0 and rain.positions.size()<=120)
	var under_roof: int=0
	var outside: int=0
	for i in range(rain.positions.size()):
		var p: Vector3=rain.positions[i]
		assert(p.y-RAIN.HALF_DROP>=rain.floors[i]-0.001)
		if absf(p.x)<5.8 and absf(p.z)<5.8:
			assert(p.y-RAIN.HALF_DROP>=3.1-0.001)
			under_roof+=1
		else: outside+=1
	assert(under_roof>0 and outside>0)
	rain.step(Vector3.ZERO,space,0.0,0.016)
	assert(rain.positions.is_empty())
	roof.queue_free()
	tilted.queue_free()
	await physics_frame
	await physics_frame
	assert(is_zero_approx(RAIN.surface_y(space,Vector2.ZERO,16.0)))
	group.free()
	print("Sheltered rain 0.69 checks passed")
	quit()
