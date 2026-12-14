extends SceneTree
const APPEARANCE = preload("res://game/zombie_appearance.gd")
const MOTION = preload("res://game/zombie_motion.gd")
const WEAPON = preload("res://game/weapon_motion.gd")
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
	check(MOTION.gait_for("common",0.1,2.4,"walk")=="idle","blocked movement idles")
	check(MOTION.gait_for("common",0.19,2.4,"idle")=="idle","idle hysteresis")
	check(MOTION.gait_for("runner",3.6,4.2,"walk")=="run","runner gait")
	check(MOTION.gait_for("runner",3.0,4.2,"run")=="run","run hysteresis")
	check(MOTION.gait_for("runner",2.0,4.2,"run")=="walk","runner slows")
	check(MOTION.gait_for("brute",1.65,1.65,"walk")=="walk","brute walks")
	check(MOTION.gait_for("boss",2.4,2.4,"walk")=="walk","boss walks")
	check(MOTION.playback_rate("walk",2.0,1.8)>MOTION.playback_rate("walk",1.0,1.8),"stride follows speed")
	check(MOTION.playback_rate("walk",2.0,3.2)<MOTION.playback_rate("walk",2.0,1.8),"large stride")
	check(is_equal_approx(MOTION.timed_rate(1.5,1.2),1.25),"attack interval")
	var appearance := APPEARANCE.new()
	check(APPEARANCE.variant_at("common",Vector3(1,0,2))==APPEARANCE.variant_at("common",Vector3(1,0,2)),"stable cosmetic variant")
	for model_name in ["Zombie_Basic","Zombie_Chubby"]:
		var scene: PackedScene=load("res://assets/characters/"+model_name+".gltf")
		var model: Node3D=scene.instantiate()
		root.add_child(model)
		var meshes: Array=model.find_children("*","MeshInstance3D",true,false)
		var originals: Array=[]
		for node in meshes:
			for surface in range(node.mesh.get_surface_count()):
				var mat: Material=node.get_active_material(surface)
				if mat is StandardMaterial3D:
					originals.append([node,surface,mat,mat.albedo_color,mat.albedo_texture])
		check(not originals.is_empty(),"imported atlas materials available")
		check(appearance.apply(model,"hunter",1)==originals.size(),"all atlas surfaces tinted")
		for entry in originals:
			var finish: StandardMaterial3D=entry[0].get_active_material(entry[1])
			check(finish!=entry[2] and finish.albedo_texture==entry[4],"private variant preserves atlas")
			check(entry[2].albedo_color==entry[3],"source material unchanged")
		var players: Array=model.find_children("*","AnimationPlayer",true,false)
		check(not players.is_empty(),model_name+" has animator")
		if players.is_empty():
			model.free()
			continue
		var animator: AnimationPlayer=players[0]
		var motion := MOTION.new()
		motion.bind_player(animator)
		for clip in ["Idle","Walk","Run","Run_Arms","Idle_Attack","Punch","HitReact","Death"]:
			check(motion.clips.has(clip),model_name+" imported "+clip)
		check(motion.state=="idle" and animator.get_animation(motion.find_clip("Idle")).loop_mode==Animation.LOOP_LINEAR,"idle loop")
		for i in range(30): motion.locomotion("runner",4.2,4.2,1.8,0.016,false)
		check(motion.state=="run" and animator.current_animation==motion.find_clip("Run_Arms"),"runner clip")
		animator.advance(0.1)
		var pos: float=animator.current_animation_position
		motion.locomotion("runner",4.2,4.2,1.8,0.016,false)
		check(is_equal_approx(animator.current_animation_position,pos),"no restart on repeated update")
		motion.attack("runner",0.26,0.65)
		check(motion.state=="attack" and animator.current_animation==motion.find_clip("Punch"),"runner attack")
		for i in range(10): motion.locomotion("runner",4.2,4.2,1.8,0.016,true)
		check(motion.state=="attack","attack locked")
		for i in range(60): motion.locomotion("runner",0.0,4.2,1.8,0.016,false)
		check(motion.state=="idle","idle after attack")
		motion.hit_react(0.22)
		check(motion.state=="hit" and animator.current_animation==motion.find_clip("HitReact"),"hit reaction")
		motion.locomotion("runner",1.5,4.2,1.8,0.016,true)
		check(motion.state=="hit","stagger keeps clip")
		motion.die()
		check(motion.state=="death" and animator.current_animation==motion.find_clip("Death"),"death selected")
		check(animator.get_animation(motion.find_clip("Death")).loop_mode==Animation.LOOP_NONE,"death non-loop")
		motion.locomotion("runner",4.2,4.2,1.8,0.016,false)
		motion.attack("runner",0.26,0.65)
		check(motion.state=="death","death cannot be interrupted")
		model.free()
	check(is_zero_approx(WEAPON.landing_impulse(2.0)) and WEAPON.landing_impulse(12.0)==1.0,"landing bounds")
	var neutral: Dictionary=WEAPON.travel_pose(0,0,0,0)
	var sprint: Dictionary=WEAPON.travel_pose(1,0,0,0)
	var air: Dictionary=WEAPON.travel_pose(0,1,0,0)
	var land: Dictionary=WEAPON.travel_pose(0,0,1,0)
	var aimed: Dictionary=WEAPON.travel_pose(1,0,0,1)
	check(neutral.position==Vector3.ZERO and neutral.rotation==Vector3.ZERO,"neutral pose")
	check(sprint.position.y<0 and sprint.rotation.x<0,"sprint lowers hands")
	check(air.position.y<0 and land.position.y<air.position.y,"air and landing differ")
	check(aimed.position.length()<sprint.position.length(),"aim dampens travel")
	await process_frame
	print("Character animation 0.72 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
