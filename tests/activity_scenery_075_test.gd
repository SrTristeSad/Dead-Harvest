extends SceneTree
const ACTIVITY = preload("res://game/zombie_activity.gd")
const NATURE = preload("res://game/nature_mesh_cache.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	check(ACTIVITY.far_idle(false,60.0*60.0,29.0,false),"far idle hunter")
	check(not ACTIVITY.far_idle(false,50.0*50.0,29.0,false),"near state hysteresis")
	check(ACTIVITY.far_idle(true,50.0*50.0,29.0,false),"far state hysteresis")
	check(not ACTIVITY.far_idle(true,40.0*40.0,29.0,false),"wake outside sight")
	check(not ACTIVITY.far_idle(true,10000.0,29.0,true),"engaged never distant")
	check(not ACTIVITY.far_idle(true,60.0*60.0,50.0,false),"future larger sight range guarded")
	var animator := AnimationPlayer.new()
	root.add_child(animator)
	var library := AnimationLibrary.new()
	var clip := Animation.new()
	clip.length=4.0
	clip.loop_mode=Animation.LOOP_LINEAR
	library.add_animation("Walk",clip)
	animator.add_animation_library("",library)
	animator.play("Walk")
	animator.advance(0.0)
	var initial: int=animator.callback_mode_process
	var activity := ACTIVITY.new()
	for i in range(60): activity.step(animator,true,1.0/60.0)
	check(activity.manual and animator.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,"manual animation for distant idle")
	check(activity.advances==12,"12 pose updates per 60 ticks")
	check(is_equal_approx(animator.current_animation_position,1.0),"elapsed animation time preserved")
	activity.step(animator,true,0.025)
	activity.wake(animator)
	check(not activity.manual and animator.callback_mode_process==initial,"normal animation restored")
	check(is_equal_approx(animator.current_animation_position,1.025),"fractional visual time preserved")
	animator.free()
	var cache := NATURE.new()
	for key in ["trunk","pine0","pine1","pine2","crown","stone","shrub","mineral"]:
		var first: PrimitiveMesh=cache.mesh_for(key)
		check(first!=null and first==cache.mesh_for(key),"shared "+key+" mesh")
	check(cache.meshes.size()==8,"bounded natural mesh catalogue")
	check(cache.mesh_for("unknown")==null,"unknown mesh rejected")
	check(cache.material_for(Color.RED)==cache.material_for(Color.RED),"share same color material")
	check(cache.material_for(Color.RED)!=cache.material_for(Color.GREEN),"different palette materials")
	var trunk: CylinderMesh=cache.mesh_for("trunk")
	check(is_equal_approx(trunk.height*4.5,4.5*0.73) and is_equal_approx(trunk.bottom_radius,0.27),"trunk geometry preserved")
	var crown: SphereMesh=cache.mesh_for("crown")
	check(is_equal_approx(crown.radius*5.0,1.2) and is_equal_approx(crown.height*5.0,2.5),"scaled crown dimensions")
	var stone: SphereMesh=cache.mesh_for("stone")
	check(is_equal_approx(stone.radius*1.2,0.816) and is_equal_approx(stone.height*1.2,1.2),"scaled stone dimensions")
	# Real actor: verify the gate does not disable body simulation or combat.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.rules.survival_mode=true
	world.rules.join("local")
	world.safe=0.0
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(0,0.9,80)
	world.collider(world,Vector3(0,-0.5,0),Vector3(200,1,200))
	world.terrain.generate(75,false)
	world.navigation.configure([])
	world.boss_navigation.configure([])
	world.spawn_mob(Vector3.ZERO,false,"common")
	var mob=world.mobs.back()
	mob.set_physics_process(false)
	await physics_frame
	await physics_frame
	mob.update_activity()
	check(mob.distant_idle,"real actor uses distant idle")
	mob.target_scan=0.0
	var scans: int=mob.perception_scans
	mob._physics_process(1.0/60.0)
	check(mob.perception_scans==scans,"far actor skips acquisition scan")
	check(mob.activity.manual,"far actor uses visual cadence")
	world.player.position=Vector3(0,0.9,12)
	mob.update_activity()
	check(not mob.distant_idle and not mob.activity.manual and mob.target_scan==0.0,"approach wakes immediately")
	mob.rotation.y=0.0
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(mob.seen_now and mob.prey==world.player,"near perception preserved")
	mob.prey=null
	mob.seen_now=false
	mob.memory=0.0
	mob.chase_elapsed=0.0
	world.player.position=Vector3(0,0.9,80)
	mob.update_activity()
	check(mob.distant_idle,"idle actor returns to cheap state")
	check(mob.hear_noise(mob.global_position+Vector3(0,0,5),26.0),"noise still detected")
	check(not mob.distant_idle and mob.memory>0.0,"noise wakes investigation")
	mob.update_activity()
	check(not mob.distant_idle,"investigating actor stays active")
	world.free()
	await process_frame
	print("Activity and scenery 0.75 checks: ",checks,"; failures: ",failures,"; distant animation advances/60 ticks: ",activity.advances)
	quit(1 if failures else 0)
