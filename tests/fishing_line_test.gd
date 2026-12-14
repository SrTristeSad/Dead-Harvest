extends SceneTree
const LINE = preload("res://game/fishing_line.gd")
const MOTION = preload("res://game/fishing_motion.gd")
const SURVIVAL = preload("res://game/survival.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var tip:=Vector3(0.35,1.75,-1.0)
	var cast:=Vector3(2.0,TERRAIN.WATER_Y+0.05,-7.5)
	assert(LINE.sample(tip,cast,0.0,0.0,0.0,0.0,0.0).is_empty())
	assert(LINE.sample(tip,Vector3.INF,0.0,8.0,0.0,0.0,0.0).is_empty())
	assert(LINE.sample(tip,cast,MOTION.CAST_TIME,8.0,0.0,0.0,0.0).is_empty())
	var launch: Dictionary=LINE.sample(tip,cast,MOTION.CAST_TIME*0.35,8.0,0.0,0.0,0.0)
	assert(launch.bobber.y>tip.lerp(cast,0.5).y)
	var wait: Dictionary=LINE.sample(tip,cast,0.0,5.0,0.0,0.0,0.0)
	assert(wait.bobber.is_equal_approx(cast))
	var bite: Dictionary=LINE.sample(tip,cast,0.0,0.0,2.0,0.0,0.0)
	assert(bite.bobber.y<wait.bobber.y and bite.slack<wait.slack)
	var reel: Dictionary=LINE.sample(tip,cast,0.0,0.0,0.0,MOTION.REEL_TIME*0.25,0.0)
	assert(reel.bobber.distance_to(tip)<tip.distance_to(cast)*0.35)
	assert(LINE.line_point(tip,cast,0.0,0.2).is_equal_approx(tip))
	assert(LINE.line_point(tip,cast,1.0,0.2).is_equal_approx(cast))
	assert(LINE.line_point(tip,cast,0.5,0.2).y<tip.lerp(cast,0.5).y)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.rules.survival_mode=true
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.survival=SURVIVAL.new()
	world.survival.world=world
	world.survival.homestead.survival=world.survival
	world.survival.homestead.rod=true
	world.player.tool_mode=true
	world.player.empty_hand=false
	world.player.current_model="rod_0"
	world.player.viewmodel.show()
	var rod: Node3D=world.make_fishing_rod(world.player.viewmodel)
	var marker: Marker3D=rod.get_node("LineTip")
	var homestead=world.survival.homestead
	homestead.cast_at=cast
	homestead.fishing_rod=0
	homestead.fishing=5.0
	var air: float=world.player.aquatic.air
	world.update_fishing_line()
	var fx=world.fishing_line
	assert(is_instance_valid(fx) and fx.visible)
	assert(fx.global_position.is_equal_approx(marker.global_position))
	assert(fx.bobber.global_position.distance_to(cast)<0.02)
	assert(fx.find_children("*","CollisionObject3D",true,false).is_empty())
	var multi: MultiMesh=fx.line.multimesh
	assert(multi.instance_count==LINE.MAX_SEGMENTS and multi.visible_instance_count==LINE.SEGMENTS)
	assert(fx.segment_transforms.size()==LINE.SEGMENTS)
	var last_end: Vector3=Vector3.ZERO
	for i in range(LINE.SEGMENTS):
		# Dummy rendering servers may not implement transform readback.
		var tr: Transform3D=fx.segment_transforms[i]
		if DisplayServer.get_name()!="headless": assert(multi.get_instance_transform(i).is_equal_approx(tr))
		var a: Vector3=tr.origin-tr.basis.y*0.5
		var b: Vector3=tr.origin+tr.basis.y*0.5
		assert(tr.is_finite() and a.distance_to(last_end)<0.0001)
		last_end=b
	assert(last_end.distance_to(fx.bobber.position)<0.0001)
	world.player.viewmodel.rotation.x=0.24
	world.update_fishing_line()
	assert(world.fishing_line==fx)
	assert(fx.global_position.is_equal_approx(marker.global_position))
	assert(fx.bobber.global_position.distance_to(cast)<0.02)
	assert(world.player.aquatic.air==air and homestead.fishing==5.0)
	world.player.swimming=true
	world.update_fishing_line()
	assert(not fx.visible and multi.visible_instance_count==0)
	world.player.swimming=false
	world.update_fishing_line()
	assert(fx.visible)
	homestead.cancel_fishing()
	world.update_fishing_line()
	assert(not fx.visible and homestead.cast_at==Vector3.INF)
	world.survival.free()
	world.survival=null
	world.free()
	print("Fishing line: cast arc, stable float, bite, reel, real rod marker, continuous segments and cancellation passed")
	quit()
