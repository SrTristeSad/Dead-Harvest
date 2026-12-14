extends SceneTree
const APPEARANCE = preload("res://game/zombie_appearance.gd")
const MOTION = preload("res://game/zombie_motion.gd")
const WEAPON = preload("res://game/weapon_motion.gd")
const UPGRADE = preload("res://game/visual_upgrade.gd")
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
	# New art can be installed separately. The old models remain functional
	# until imported resources pass the same animation compatibility contract.
	var candidates: Dictionary={}
	for kind in UPGRADE.ZOMBIES:
		var location := Vector3(14,0,27)
		check(UPGRADE.zombie_path(kind,location)==UPGRADE.zombie_path(kind,location),"new appearance choice deterministic")
		for file in UPGRADE.ZOMBIES[kind]: candidates[str(file)]=true
	check(candidates.size()==8,"eight new infected outfits configured")
	var pack_installed: bool=FileAccess.file_exists("res://assets/visual_upgrade/manifest.json")
	check(UPGRADE.expected_asset_paths().size()==13,"all manifest models enumerated once")
	if pack_installed:
		var errors: PackedStringArray=UPGRADE.manifest_errors()
		check(errors.is_empty(),"installed asset hashes and sizes: "+", ".join(errors))
	else:
		check(not UPGRADE.manifest_errors().is_empty(),"missing pack reported by explicit validation")
	var imported: int=0
	for file in candidates:
		var path: String=UPGRADE.CHAR_ROOT+str(file)+".glb"
		if not ResourceLoader.exists(path):
			check(not pack_installed,"installed pack has imported infected: "+str(file))
			continue
		var model: Node3D=load(path).instantiate()
		root.add_child(model)
		check(UPGRADE.has_zombie_clips(model),"new infected has all required clips: "+str(file))
		check(not model.find_children("*","MeshInstance3D",true,false).is_empty(),"new infected has skinned geometry")
		imported+=1
		model.free()
	check(not pack_installed or imported==8,"all eight installed infected import")
	print("Optional upgraded infected imported: ",imported,"/8")
	check(UPGRADE.car_path(2).ends_with("/pickup.fbx") and UPGRADE.car_path(3).is_empty(),"saved car index compatibility")
	var vehicle := Node3D.new()
	root.add_child(vehicle)
	var model_root := Node3D.new()
	vehicle.add_child(model_root)
	for end in ["front","rear"]:
		for side in [-1.0,1.0]:
			var wheel := MeshInstance3D.new()
			wheel.name="test_wheel_"+end+("_left" if side>0.0 else "_right")
			var shape := BoxMesh.new()
			shape.size=Vector3(0.2,0.6,0.6)
			wheel.mesh=shape
			model_root.add_child(wheel)
			wheel.position=Vector3(side,0.3,-1.2 if end=="front" else 1.2)
	var wheels: Array[Node3D]=UPGRADE.vehicle_wheels(vehicle)
	check(wheels.size()==4,"vehicle wheels recognized without prefix dependency")
	check(UPGRADE.normalize_vehicle_facing(vehicle,wheels),"vehicle facing normalized")
	for wheel in wheels:
		if "front" in str(wheel.name): check(vehicle.to_local(wheel.global_position).z>0.0,"front wheels point in game forward direction")
	check(is_equal_approx(UPGRADE.wheel_radius(vehicle,wheels),0.3),"radius derived from model bounds")
	# Reparent rotated/scaled mesh under an identity axle without disturbing the art.
	var original: Array[Transform3D]=[]
	var centers: Array[Vector3]=[]
	for wheel in wheels:
		wheel.rotation.x=-PI/2.0
		wheel.scale=Vector3.ONE*1.1
		original.append(wheel.global_transform)
		centers.append(UPGRADE.wheel_center(vehicle,wheel))
	var pivots: Array[Node3D]=UPGRADE.wheel_pivots(vehicle,wheels)
	check(pivots.size()==4,"four dedicated axle pivots")
	for i in range(pivots.size()):
		check(pivots[i].basis.is_equal_approx(Basis.IDENTITY),"axle axes independent of FBX rotation")
		check(pivots[i].position.is_equal_approx(centers[i]),"axle centered on tire geometry")
		check(wheels[i].global_transform.is_equal_approx(original[i]),"reparent retains imported mesh transform")
		pivots[i].rotate_x(0.8)
		check(UPGRADE.wheel_center(vehicle,wheels[i]).is_equal_approx(centers[i]),"rotation retains tire center")
	vehicle.free()
	var painter := UPGRADE.new()
	var car_art := Node3D.new()
	root.add_child(car_art)
	var original_paint := StandardMaterial3D.new()
	original_paint.resource_name="body dark yellow"
	original_paint.albedo_color=Color.YELLOW
	var glass := StandardMaterial3D.new()
	glass.resource_name="windows"
	glass.albedo_color=Color("304050")
	for i in range(3):
		var part := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.material=glass if i==2 else original_paint
		part.mesh=shape
		car_art.add_child(part)
	check(UPGRADE.paint_index(0,0)!=UPGRADE.paint_index(1,0),"different cars receive different paint")
	check(UPGRADE.paint_index(12,1)==UPGRADE.paint_index(12,1),"paint stable for saved ordinal")
	check(painter.finish_car(car_art,2)==2,"only body paint modified")
	var painted: StandardMaterial3D=car_art.get_child(0).get_active_material(0)
	check(painted!=original_paint and painted.albedo_color==UPGRADE.PAINTS[2],"muted color applied privately")
	check(car_art.get_child(1).get_active_material(0)==painted,"matching paint materials reused")
	check(car_art.get_child(2).get_active_material(0)==glass and original_paint.albedo_color==Color.YELLOW,"glass and source unchanged")
	car_art.free()
	# When the ZIP is installed, test the real imported models rather than
	# treating missing resources as a successful optional fallback.
	if pack_installed:
		for i in range(3):
			var path: String=UPGRADE.car_path(i)
			check(ResourceLoader.exists(path),"installed car imports: "+path)
			if not ResourceLoader.exists(path): continue
			var art := Node3D.new()
			root.add_child(art)
			var scene: PackedScene=load(path)
			art.add_child(scene.instantiate())
			var actual_wheels: Array[Node3D]=UPGRADE.vehicle_wheels(art)
			check(actual_wheels.size()==4,"real FBX has four separate wheels")
			check(UPGRADE.normalize_vehicle_facing(art,actual_wheels),"real FBX facing valid")
			check(painter.finish_car(art,i)>0,"real FBX named finish materials available")
			if actual_wheels.size()==4:
				check(UPGRADE.wheel_pivots(art,actual_wheels).size()==4,"real FBX axle pivots")
			art.free()
		for filename in ["survivor_m.glb","survivor_f.glb"]:
			var path: String=UPGRADE.CHAR_ROOT+filename
			check(ResourceLoader.exists(path),"installed survivor imports: "+filename)
			if not ResourceLoader.exists(path): continue
			var art: Node3D=load(path).instantiate()
			root.add_child(art)
			check(not art.find_children("*","AnimationPlayer",true,false).is_empty(),"survivor has animation player")
			var pack_meshes: int=UPGRADE.show_survivor_pack(art,0)
			if filename=="survivor_m.glb": check(pack_meshes>0,"male model contains separate backpack")
			for child in art.find_children("*","MeshInstance3D",true,false):
				if str(child.name).to_lower().contains("backpack"): check(not child.visible,"real backpack hidden when unequipped")
			UPGRADE.show_survivor_pack(art,1)
			for child in art.find_children("*","MeshInstance3D",true,false):
				if str(child.name).to_lower().contains("backpack"): check(child.visible,"real backpack visible when equipped")
			art.free()
	var sample := Node3D.new()
	root.add_child(sample)
	var pack := MeshInstance3D.new()
	pack.name="Backpack"
	sample.add_child(pack)
	check(UPGRADE.show_survivor_pack(sample,0)==1 and not pack.visible,"portrait hides backpack without inventory upgrade")
	check(UPGRADE.show_survivor_pack(sample,1)==1 and pack.visible,"portrait shows owned backpack")
	sample.free()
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
