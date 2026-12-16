extends CharacterBody3D
## Reusable wildlife actor. Model scenes are injected by the spawner.
signal parked_impact(car: Node3D,source: Node3D)
signal attack_requested(target: Node3D, damage: int)
signal died(animal: Node3D)
signal wildlife_sound(event: String, animal: Node3D)
const WILDLIFE_AUDIO = preload("res://game/wildlife_audio.gd")
var step_distance: float=0.0
signal blood_trace(point: Vector3, contaminated: bool)
const TRACE_SECONDS := 24.0
var trace_left: float = 0.0
var trace_last: Vector3 = Vector3.ZERO
const POLICY = preload("res://game/wildlife_policy.gd")
const HARVEST = preload("res://game/wildlife_harvest.gd")
const ECOLOGY = preload("res://game/wildlife_ecology.gd")
const BREEDING = preload("res://game/wildlife_breeding.gd")
const HUSBANDRY = preload("res://game/wildlife_husbandry.gd")
const NEEDS = preload("res://game/wildlife_needs.gd")
const GROUND = preload("res://game/wildlife_ground.gd")
const INFECTED_GAIT = preload("res://game/wildlife_infected.gd")
var gait_phase: float = 0.0
var terrain
var escape_heading: Vector3 = Vector3.ZERO
var escape_clock: float = 0.0
var blocked_time: float = 0.0
var detour_left: float = 0.0
var detour_heading: Vector3 = Vector3.ZERO
var satiety: float = 100.0
var hydration: float = 100.0
var deprivation: float = 0.0
var seeking_supply: bool = false
var supply_direction: Vector3 = Vector3.ZERO
var trust: int = 0
var feed_rest: float = 0.0
var guide_left: float = 0.0
var following: bool = false
var guide_direction: Vector3 = Vector3.ZERO
var pen_cells: Dictionary = {}
var milk_rest: float = 0.0
var growth_age: float = 0.0
var gestation: float = 0.0
var breed_rest: float = 0.0
var body_collider: CollisionShape3D
signal infection_changed(animal: Node3D)
var incubation_left: float = 0.0
var hunt_rest: float = 0.0
var attacker_memory: Node3D
var visual_root: Node3D
var defend_calf: bool = false
var wildlife_id: int = 0
var model_id: String = ""
var mother_id: int = 0
var body_height: float = 1.0
var harvest_remaining: Dictionary = {}
var corpse_ground: Vector3 = Vector3.ZERO
var corpse_size: Vector3 = Vector3.ONE
var corpse_time: float = 0.0
var species: String = "deer"
var infected: bool = false
var juvenile: bool = false
var mother: Node3D
var calf: Node3D
var target: Node3D
var hp: int = 60
var dead: bool = false
var walk_speed: float = 1.4
var run_speed: float = 4.0
var detection_radius: float = 12.0
var attack_range: float = 1.8
var attack_damage: int = 10
var attack_clock: float = 0.0
var attack_pose_left: float = 0.0
var provoked: float = 0.0
var wander_clock: float = 0.0
var wander_direction: Vector3 = Vector3.ZERO
var animation: AnimationPlayer
var clips: Dictionary = {}
var gravity: float = 9.8

func _ready() -> void:
	gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	add_to_group("wildlife")

func flat_offset(point: Vector3) -> Vector3:
	var offset: Vector3 = point - global_position
	offset.y = 0.0
	return offset

func available(node: Variant) -> bool:
	if not is_instance_valid(node) or not node is Node3D or node.is_queued_for_deletion() or bool(node.get_meta("wildlife_dead",false)): return false
	if node.is_in_group("zombie_human") and bool(node.get("dead")): return false
	return true

func configure_visual(model: PackedScene, animation_map: Dictionary) -> void:
	if model == null:
		return
	var visual: Node = model.instantiate()
	add_child(visual)
	animation = find_animation(visual)
	configure_clips(animation_map)
	play_clip("idle")

func find_animation(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found: AnimationPlayer = find_animation(child)
		if found != null:
			return found
	return null

func configure_clips(animation_map: Dictionary) -> void:
	clips={}
	if not is_instance_valid(animation): return
	var names: PackedStringArray=animation.get_animation_list()
	for key in animation_map:
		var wanted: String=str(animation_map[key])
		var chosen: String=""
		if animation.has_animation(wanted): chosen=wanted
		else:
			for candidate in names:
				# Godot can prefix imported clips with an animation library name.
				if str(candidate).get_file().to_lower()==wanted.to_lower():
					chosen=str(candidate)
					break
		if chosen.is_empty(): continue
		clips[key]=chosen
		animation.get_animation(chosen).loop_mode=Animation.LOOP_LINEAR if key in ["idle","walk","run"] else Animation.LOOP_NONE

func play_clip(key: String, restart: bool = false) -> void:
	if not is_instance_valid(animation): return
	var clip: StringName = StringName(str(clips.get(key, "")))
	if not animation.has_animation(clip): return
	if restart or animation.current_animation != clip or not animation.is_playing():
		animation.speed_scale=1.0
		if key=="attack":
			var duration: float=animation.get_animation(clip).length
			# Preserve the existing 1.4s attack cadence. Long clips are
			# sped up only enough to finish before the next strike.
			attack_pose_left=minf(duration,1.4)
			animation.speed_scale=maxf(1.0,duration/1.4)
		animation.play(clip)
		if restart: animation.seek(0.0, true)

func become_infected() -> void:
	if infected: return
	infected=true
	incubation_left=0.0
	hunt_rest=0.0
	gestation=0.0
	breed_rest=0.0
	milk_rest=0.0
	trust=0
	feed_rest=0.0
	guide_left=0.0
	following=false
	guide_direction=Vector3.ZERO
	deprivation=0.0
	seeking_supply=false
	infection_changed.emit(self)

func tick_ecology(delta: float) -> void:
	hunt_rest=maxf(0.0,hunt_rest-delta)
	if incubation_left>0.0:
		incubation_left=maxf(0.0,incubation_left-delta)
		if incubation_left<=0.0: become_infected()

func nutrition_ready() -> bool:
	return satiety>=NEEDS.MIN_PRODUCTION and hydration>=NEEDS.MIN_PRODUCTION

func tick_needs(delta: float) -> void:
	if dead or infected or not NEEDS.cattle(model_id): return
	var confined: bool=not pen_cells.is_empty()
	satiety=NEEDS.level(satiety,delta,confined,false)
	hydration=NEEDS.level(hydration,delta,confined,true)
	if satiety<=0.0 or hydration<=0.0:
		deprivation+=delta
		if deprivation>=NEEDS.DAMAGE_INTERVAL:
			deprivation=0.0
			receive_damage(2)
	else:
		deprivation=0.0

func tick_breeding(delta: float) -> void:
	if dead or infected: return
	milk_rest=maxf(0.0,milk_rest-delta)
	feed_rest=maxf(0.0,feed_rest-delta)
	guide_left=maxf(0.0,guide_left-delta)
	if trust<HUSBANDRY.TRUST_MAX and guide_left<=0.0: following=false
	breed_rest=maxf(0.0,breed_rest-delta)
	if incubation_left>0.0:
		gestation=0.0
		return
	if not nutrition_ready(): return
	if juvenile:
		growth_age=BREEDING.tick_progress(growth_age,delta,BREEDING.MATURITY_SECONDS)
	elif gestation>0.0:
		gestation=BREEDING.tick_progress(gestation,delta,BREEDING.GESTATION_SECONDS)

func mature(height: float, max_health: int) -> bool:
	if dead or infected or not juvenile or growth_age<BREEDING.MATURITY_SECONDS or height<=body_height: return false
	var ratio: float=height/body_height
	var old_mother: Node3D=mother
	if is_instance_valid(old_mother) and old_mother.get("calf")==self: old_mother.set("calf",null)
	mother=null
	mother_id=0
	juvenile=false
	growth_age=0.0
	gestation=0.0
	breed_rest=BREEDING.REST_SECONDS if model_id=="Cow" else 0.0
	if is_instance_valid(visual_root):
		visual_root.scale*=ratio
		visual_root.position.y=-height*0.5
	if is_instance_valid(body_collider) and body_collider.shape is BoxShape3D:
		var new_shape: BoxShape3D=body_collider.shape.duplicate() as BoxShape3D
		new_shape.size*=ratio
		body_collider.shape=new_shape
		corpse_size=new_shape.size
	global_position.y+=(height-body_height)*0.5
	body_height=height
	# Preserve the fraction of health rather than healing injuries at maturity.
	hp=clampi(roundi(float(hp)*float(max_health)/30.0),1,max_health)
	walk_speed=1.3
	run_speed=4.0
	attack_damage=roundi(7.0+height*6.0)
	attack_range=maxf(1.7,corpse_size.z*0.55+0.85)
	return true

func receive_damage(amount: int, attacker: Node3D = null, infectious: bool=false) -> void:
	if dead or amount<=0: return
	incubation_left=ECOLOGY.bite_incubation(incubation_left,infected,infectious)
	if incubation_left>0.0:
		gestation=0.0
		milk_rest=0.0
		trust=0
		feed_rest=0.0
		guide_left=0.0
		following=false
		guide_direction=Vector3.ZERO
	hp=maxi(0,hp-amount)
	wildlife_sound.emit("death" if hp==0 else "hurt",self)
	if available(attacker):
		trace_left=TRACE_SECONDS
		trace_last=global_position
		blood_trace.emit(global_position-Vector3.UP*body_height*0.5,infected or incubation_left>0.0)
	provoked=8.0
	if available(attacker):
		attacker_memory=attacker
		target=attacker
		defend_calf=false
	if hp==0:
		# A bitten animal that dies during incubation is already contaminated.
		if incubation_left>0.0: become_infected()
		set_corpse(HARVEST.resources(species,infected,juvenile),HARVEST.CORPSE_SECONDS)
		died.emit(self)

func set_corpse(remaining: Dictionary, seconds: float, restored: bool=false) -> void:
	hp=0
	dead=true
	reset_infected_pose()
	trace_left=0.0
	incubation_left=0.0
	hunt_rest=0.0
	gestation=0.0
	breed_rest=0.0
	growth_age=0.0
	milk_rest=0.0
	trust=0
	feed_rest=0.0
	guide_left=0.0
	following=false
	guide_direction=Vector3.ZERO
	deprivation=0.0
	seeking_supply=false
	harvest_remaining=remaining.duplicate(true)
	corpse_ground=global_position-Vector3.UP*body_height*0.5
	corpse_time=seconds
	set_meta("wildlife_dead",true)
	velocity=Vector3.ZERO
	attack_pose_left=0.0
	collision_layer=0
	collision_mask=0
	play_clip("death")
	if restored and is_instance_valid(animation) and animation.has_animation(StringName(str(clips.get("death","")))):
		var death_clip: StringName=StringName(str(clips["death"]))
		animation.seek(animation.get_animation(death_clip).length,true)
		animation.pause()

func save_record() -> Dictionary:
	var at: Vector3=corpse_ground if dead else global_position-Vector3.UP*body_height*0.5
	return {"id":wildlife_id,"model":model_id,"infected":infected,"juvenile":juvenile,"at":at,"yaw":rotation.y,"hp":hp,"mother_id":mother_id,"dead":dead,"corpse_time":maxf(0.0,corpse_time) if dead else 0.0,"remaining":harvest_remaining.duplicate(true) if dead else {},"incubation":incubation_left,"hunt_rest":hunt_rest,"growth_age":growth_age,"gestation":gestation,"breed_rest":breed_rest,"milk_rest":milk_rest,"trust":trust,"feed_rest":feed_rest,"satiety":satiety,"hydration":hydration,"deprivation":deprivation}


func terrain_motion(motion: Vector3,delta: float) -> Vector3:
	if terrain==null: return motion
	var feet: Vector3=global_position-Vector3.UP*body_height*0.5
	var radius: float=clampf(maxf(corpse_size.x,corpse_size.z)*0.32,0.16,0.70)
	var limit: float=GROUND.depth_limit(body_height)
	var risk: float=GROUND.risk_at(terrain,feet,radius,limit)
	var factor: float=GROUND.speed_factor(terrain,feet)
	if risk>GROUND.TOLERANCE:
		escape_clock-=delta
		# Refresh the longer shoreline search periodically, not on every physics frame.
		if escape_clock<=0.0 or (escape_heading!=Vector3.ZERO and GROUND.risk_at(terrain,feet+escape_heading*0.6,radius,limit)>risk+0.025):
			escape_heading=GROUND.escape_direction(terrain,feet,radius,limit)
			escape_clock=0.6
		return escape_heading*walk_speed*factor
	escape_heading=Vector3.ZERO
	escape_clock=0.0
	return GROUND.steer(terrain,feet,motion,radius,limit,1.0 if wildlife_id%2==0 else -1.0)*factor

func _physics_process(delta: float) -> void:
	if dead:
		corpse_time -= delta
		if corpse_time <= 0.0: queue_free()
		return
	tick_ecology(delta)
	tick_needs(delta)
	if dead: return
	tick_breeding(delta)
	attack_clock = maxf(0.0, attack_clock - delta)
	attack_pose_left=maxf(0.0,attack_pose_left-delta)
	provoked = maxf(0.0, provoked - delta)
	if provoked <= 0.0 or not available(attacker_memory):
		attacker_memory = null
	var target_valid: bool = available(target)
	var distance: float = INF
	var direction: Vector3 = Vector3.ZERO
	if target_valid:
		var offset: Vector3 = flat_offset(target.global_position)
		distance = offset.length()
		if target.get("car") is Node3D:
			distance=preload("res://game/vehicle_contact.gd").gap(target.get("car"),global_position)
		direction = offset.normalized()
	var mother_valid: bool = available(mother) and not bool(mother.get("infected"))
	var calf_threatened: bool = false
	if available(calf) and target_valid and not bool(calf.get("infected")):
		calf_threatened = defend_calf
	var intent: int = POLICY.decide(species, infected, distance <= detection_radius, provoked > 0.0 and target_valid and target==attacker_memory, calf_threatened, juvenile, mother_valid)
	var motion: Vector3 = Vector3.ZERO
	var moving_fast: bool = false
	match intent:
		POLICY.Intent.FLEE:
			motion = -direction * run_speed
			moving_fast = true
		POLICY.Intent.ATTACK:
			if target_valid:
				if distance > attack_range:
					motion = direction * run_speed
					moving_fast = true
				elif attack_clock <= 0.0 and absf(target.global_position.y - global_position.y) < 1.5:
					if direction.length_squared() > 0.01:
						rotation.y = atan2(-direction.x, -direction.z)
					attack_clock = 1.4
					play_clip("attack", true)
					wildlife_sound.emit("attack",self)
					attack_requested.emit(target, attack_damage)
		POLICY.Intent.FOLLOW_MOTHER:
			var offset: Vector3 = flat_offset(mother.global_position)
			if offset.length() > 2.0:
				motion = offset.normalized() * walk_speed
		_:
			if following and not infected and not juvenile:
				motion=guide_direction*run_speed*0.8
				moving_fast=guide_direction.length_squared()>0.01
			else:
				wander_clock -= delta
				if wander_clock <= 0.0:
					wander_clock = randf_range(2.0, 5.0)
					var angle: float = randf() * TAU
					wander_direction = Vector3(sin(angle), 0.0, cos(angle)) if randf() > 0.4 else Vector3.ZERO
				motion = wander_direction * walk_speed
	if seeking_supply and not infected and not following and intent in [POLICY.Intent.IDLE,POLICY.Intent.FOLLOW_MOTHER]:
		motion=supply_direction*walk_speed
		moving_fast=false
	detour_left=maxf(0.0,detour_left-delta)
	if motion.length_squared()<0.01:
		detour_left=0.0
	elif detour_left>0.0:
		motion=detour_heading*motion.length()
	if infected:
		gait_phase=fmod(gait_phase+delta,TAU*10.0)
		motion*=INFECTED_GAIT.gait_factor(gait_phase,moving_fast)
	motion=terrain_motion(motion,delta)
	if escape_heading!=Vector3.ZERO: moving_fast=false
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	if motion.length_squared() > 0.01:
		rotation.y = atan2(-motion.x, -motion.z)
		# Urgent locomotion may interrupt the strike; do not slide an attack
		# pose across the terrain. Stationary attacks play the full clip.
		attack_pose_left=0.0
		play_clip("run" if moving_fast else "walk")
	elif attack_pose_left<=0.0:
		play_clip("idle")
	update_infected_pose(delta,motion.length_squared()>0.01,moving_fast)
	var before: Vector3=global_position
	move_and_slide()
	if species=="bull" and not juvenile and moving_fast and motion.length_squared()>1.0:
		for i in get_slide_collision_count():
			var obstacle=get_slide_collision(i).get_collider()
			if is_instance_valid(obstacle) and obstacle.has_meta("parked_car"):
				parked_impact.emit(obstacle.get_meta("parked_car"),self)
	tick_blood_trace(delta)
	var displacement: Vector3=global_position-before
	displacement.y=0.0
	if is_on_floor():
		step_distance+=displacement.length()
		if step_distance>=WILDLIFE_AUDIO.footstep_spacing(body_height):
			step_distance=0.0
			var feet: Vector3=global_position-Vector3.UP*body_height*0.5
			var wet: bool=terrain!=null and GROUND.speed_factor(terrain,feet)<0.95
			wildlife_sound.emit("water" if wet else "step",self)
	if motion.length_squared()>0.01 and displacement.length()<motion.length()*delta*0.2:
		blocked_time+=delta
		if blocked_time>0.65:
			wander_clock=0.0
			escape_clock=0.0
			for index in range(get_slide_collision_count()):
				var normal: Vector3=get_slide_collision(index).get_normal()
				if absf(normal.y)>0.5: continue
				var bypass: Vector3=GROUND.obstacle_detour(motion,normal,1.0 if wildlife_id%2==0 else -1.0)
				if bypass.length_squared()>0.01:
					detour_heading=bypass.normalized()
					detour_left=1.2
					break
			blocked_time=0.0
	else:
		blocked_time=0.0

func tick_blood_trace(delta: float) -> void:
	if dead or trace_left<=0.0: return
	trace_left=maxf(0.0,trace_left-delta)
	if trace_left<=0.0 or not is_on_floor(): return
	var distance: Vector3=global_position-trace_last
	distance.y=0.0
	if distance.length()<2.5: return
	trace_last=global_position
	blood_trace.emit(global_position-Vector3.UP*body_height*0.5,infected or incubation_left>0.0)

func reset_infected_pose() -> void:
	if infected and is_instance_valid(visual_root):
		visual_root.rotation.x=0.0
		visual_root.rotation.z=0.0

func update_infected_pose(delta: float, moving: bool, chasing: bool) -> void:
	if not infected or dead or not is_instance_valid(visual_root): return
	var lean: Vector2=Vector2.ZERO if attack_pose_left>0.0 else INFECTED_GAIT.gait_lean(gait_phase,moving)
	var blend: float=1.0-exp(-delta*9.0)
	visual_root.rotation.x=lerpf(visual_root.rotation.x,lean.x,blend)
	visual_root.rotation.z=lerpf(visual_root.rotation.z,lean.y,blend)
	if moving and attack_pose_left<=0.0 and is_instance_valid(animation):
		animation.speed_scale=INFECTED_GAIT.gait_factor(gait_phase,chasing)
	elif attack_pose_left<=0.0 and is_instance_valid(animation):
		animation.speed_scale=1.0
