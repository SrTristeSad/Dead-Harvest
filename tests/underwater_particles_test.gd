extends SceneTree
const EFFECT = preload("res://game/underwater_particles.gd")
const TERRAIN = preload("res://game/terrain.gd")
const AQUATIC = preload("res://game/aquatic_movement.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.map_seed=86
	world.terrain.generate(86,false)
	world.make_daylight()
	world.make_water_surface()
	var fx=world.underwater_particles
	assert(is_instance_valid(fx) and fx.get_child_count()==2)
	assert(fx.find_children("*","CollisionObject3D",true,false).is_empty())
	var center: Vector2=world.terrain.lake_center
	var bed: float=world.terrain.height_at(center.x,center.y)
	var eye:=Vector3(center.x,lerpf(bed,TERRAIN.WATER_Y,0.45),center.y)
	assert(fx.valid_point(eye,0.01))
	var breath=AQUATIC.new()
	breath.air=17.0
	var before: int=world.layout.rng.state
	world.graphics_quality=2
	world.apply_graphics()
	var seen_bubbles: bool=false
	for i in range(180):
		fx.step(0.05,eye,Vector3.FORWARD,true,0,0.8)
		assert(fx.motes.size()<=EFFECT.MOTE_BUDGET[2])
		assert(fx.bubbles.size()<=EFFECT.BUBBLE_BUDGET[2])
		for entries in [fx.motes,fx.bubbles]:
			for item in entries:
				assert(fx.valid_point(item.at,item.size))
				assert(item.age<item.life)
		if not fx.bubbles.is_empty(): seen_bubbles=true
	assert(seen_bubbles and fx.motes.size()>0)
	assert(fx.visible)
	assert(fx.mote_batch.multimesh.visible_instance_count==fx.motes.size())
	assert(fx.bubble_batch.multimesh.visible_instance_count==fx.bubbles.size())
	assert(fx.mote_batch.multimesh.instance_count==EFFECT.MOTE_BUDGET[2])
	assert(world.layout.rng.state==before and breath.air==17.0)
	# Surface transition removes all visual effects immediately.
	world.update_underwater_view(false)
	assert(not fx.visible and fx.motes.is_empty() and fx.bubbles.is_empty())
	assert(fx.bubble_batch.multimesh.visible_instance_count==0)
	for i in range(50): fx.step(0.05,eye,Vector3.FORWARD,true,0)
	assert(not fx.motes.is_empty())
	fx.step(0.0,eye,Vector3.FORWARD,true,1)
	assert(fx.motes.is_empty() and fx.bubbles.is_empty())
	for i in range(40): fx.step(0.05,eye,Vector3.FORWARD,true,1)
	fx.step(0.05,Vector3(0,0,0),Vector3.FORWARD,true,1)
	assert(not fx.visible and fx.motes.is_empty())
	world.graphics_quality=0
	world.apply_graphics()
	fx.step(0.1,eye,Vector3.FORWARD,true,2)
	assert(not fx.visible and fx.mote_batch.multimesh.visible_instance_count==0)
	world.graphics_quality=1
	world.apply_graphics()
	for i in range(100): fx.step(0.05,eye,Vector3.FORWARD,true,2)
	assert(fx.motes.size()>0 and fx.motes.size()<=EFFECT.MOTE_BUDGET[1])
	assert(fx.bubbles.size()<=EFFECT.BUBBLE_BUDGET[1])
	fx.step(0.05,eye,Vector3.FORWARD,false,2)
	assert(not fx.visible and fx.motes.is_empty())
	world.free()
	print("Underwater particles: bounded pools, submerged placement, quality, reset and independent presentation passed")
	quit()
