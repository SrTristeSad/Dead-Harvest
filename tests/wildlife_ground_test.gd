extends SceneTree
const GROUND = preload("res://game/wildlife_ground.gd")
const TERRAIN = preload("res://game/terrain.gd")
const ACTOR = preload("res://game/wildlife_actor.gd")

class Bank:
	extends RefCounted
	var bridge: bool=false
	func height_at(x: float,_z: float) -> float:
		return -0.12-clampf(x*0.45,0.0,3.0)
	func surface_height_at(x: float,z: float) -> float:
		if bridge and absf(z)<=2.0 and x>=0.0 and x<=8.0: return 0.36
		return height_at(x,z)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var bank=Bank.new()
	var detour: Vector3=GROUND.obstacle_detour(Vector3.RIGHT*4.0,Vector3.LEFT,1.0)
	var opposite: Vector3=GROUND.obstacle_detour(Vector3.RIGHT*4.0,Vector3.LEFT,-1.0)
	assert(is_equal_approx(detour.length(),4.0))
	assert(detour.x<0.0 and opposite.x<0.0 and detour.z*opposite.z<0.0)
	assert(GROUND.obstacle_detour(Vector3.RIGHT,Vector3.UP,1.0)==Vector3.ZERO)
	assert(GROUND.obstacle_detour(Vector3.ZERO,Vector3.LEFT,1.0)==Vector3.ZERO)
	var adult: float=GROUND.depth_limit(1.45)
	var calf: float=GROUND.depth_limit(0.75)
	assert(adult>calf)
	assert(is_equal_approx(GROUND.depth_at(bank,Vector3(-1,-0.12,0)),0.0))
	var dry:=Vector3(-1.0,-0.12,0.0)
	assert(GROUND.steer(bank,dry,Vector3(0,0,2),0.25,calf)==Vector3(0,0,2))
	var turn: Vector3=GROUND.steer(bank,dry,Vector3(5,0,0),0.25,calf)
	assert(turn!=Vector3(5,0,0))
	assert(turn.length_squared()>0.0)
	assert(GROUND.segment_safe(bank,dry,turn.normalized(),2.15,0.25,calf))
	var stranded:=Vector3(4.0,bank.height_at(4.0,0.0),0.0)
	var direction: Vector3=GROUND.escape_direction(bank,stranded,0.25,adult)
	assert(direction.x<0.0)
	assert(GROUND.risk_at(bank,stranded+direction,0.25,adult)<GROUND.risk_at(bank,stranded,0.25,adult))
	assert(GROUND.speed_factor(bank,stranded)<1.0)
	bank.bridge=true
	assert(GROUND.depth_at(bank,Vector3(4.0,0.36,0.0))==0.0)
	assert(GROUND.depth_at(bank,stranded)>1.0)
	assert(GROUND.speed_factor(bank,Vector3(4.0,0.36,0.0))==1.0)
	assert(GROUND.segment_safe(bank,Vector3(2.0,0.36,0.0),Vector3.RIGHT,2.0,0.25,calf))
	var edge:=Vector3(GROUND.LIMIT-0.2,-0.12,0.0)
	assert(not GROUND.segment_safe(bank,edge,Vector3.RIGHT,1.0,0.25,adult))
	var animal=ACTOR.new()
	root.add_child(animal)
	animal.set_physics_process(false)
	animal.terrain=bank
	animal.body_height=1.45
	animal.global_position=stranded+Vector3.UP*animal.body_height*0.5
	assert(animal.terrain_motion(Vector3.ZERO,0.1).x<0.0)
	animal.free()
	var terrain=TERRAIN.new()
	for seed_value in [86,971]:
		terrain.generate(seed_value,false)
		var lake: Vector2=terrain.lake_center
		var feet:=Vector3(lake.x,terrain.height_at(lake.x,lake.y),lake.y)
		assert(GROUND.risk_at(terrain,feet,0.25,adult)>0.0)
		var exit_heading: Vector3=GROUND.escape_direction(terrain,feet,0.25,adult)
		assert(exit_heading.length_squared()>0.5)
	print("Wildlife ground: wading, bank avoidance, escape, bridge and map boundary passed")
	quit()
