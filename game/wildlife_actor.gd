extends CharacterBody3D
## Reusable wildlife actor. Model scenes are injected by the spawner.
signal attack_requested(target: Node3D, damage: int)
signal died(animal: Node3D)
const POLICY = preload("res://game/wildlife_policy.gd")
const HARVEST = preload("res://game/wildlife_harvest.gd")
const ECOLOGY = preload("res://game/wildlife_ecology.gd")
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

func available(node: Node3D) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion() and not bool(node.get_meta("wildlife_dead", false))

func configure_visual(model: PackedScene, animation_map: Dictionary) -> void:
	if model == null:
		return
	var visual: Node = model.instantiate()
	add_child(visual)
	animation = find_animation(visual)
	clips = animation_map.duplicate()
	play_clip("idle")

func find_animation(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found: AnimationPlayer = find_animation(child)
		if found != null:
			return found
	return null

func play_clip(key: String) -> void:
	if not is_instance_valid(animation):
		return
	var clip: StringName = StringName(str(clips.get(key, "")))
	if animation.has_animation(clip) and (animation.current_animation != clip or not animation.is_playing()):
		animation.play(clip)

func become_infected() -> void:
	if infected: return
	infected=true
	incubation_left=0.0
	hunt_rest=0.0
	infection_changed.emit(self)

func tick_ecology(delta: float) -> void:
	hunt_rest=maxf(0.0,hunt_rest-delta)
	if incubation_left>0.0:
		incubation_left=maxf(0.0,incubation_left-delta)
		if incubation_left<=0.0: become_infected()

func receive_damage(amount: int, attacker: Node3D = null, infectious: bool=false) -> void:
	if dead or amount<=0: return
	incubation_left=ECOLOGY.bite_incubation(incubation_left,infected,infectious)
	hp=maxi(0,hp-amount)
	provoked=8.0
	if available(attacker):
		attacker_memory=attacker
		target=attacker
	if hp==0:
		# A bitten animal that dies during incubation is already contaminated.
		if incubation_left>0.0: become_infected()
		set_corpse(HARVEST.resources(species,infected,juvenile),HARVEST.CORPSE_SECONDS)
		died.emit(self)

func set_corpse(remaining: Dictionary, seconds: float, restored: bool=false) -> void:
	hp=0
	dead=true
	incubation_left=0.0
	hunt_rest=0.0
	harvest_remaining=remaining.duplicate(true)
	corpse_ground=global_position-Vector3.UP*body_height*0.5
	corpse_time=seconds
	set_meta("wildlife_dead",true)
	velocity=Vector3.ZERO
	collision_layer=0
	collision_mask=0
	play_clip("death")
	if restored and is_instance_valid(animation) and animation.has_animation(StringName(str(clips.get("death","")))):
		var death_clip: StringName=StringName(str(clips["death"]))
		animation.seek(animation.get_animation(death_clip).length,true)
		animation.pause()

func save_record() -> Dictionary:
	var at: Vector3=corpse_ground if dead else global_position-Vector3.UP*body_height*0.5
	return {"id":wildlife_id,"model":model_id,"infected":infected,"juvenile":juvenile,"at":at,"yaw":rotation.y,"hp":hp,"mother_id":mother_id,"dead":dead,"corpse_time":maxf(0.0,corpse_time) if dead else 0.0,"remaining":harvest_remaining.duplicate(true) if dead else {},"incubation":incubation_left,"hunt_rest":hunt_rest}


func _physics_process(delta: float) -> void:
	if dead:
		corpse_time -= delta
		if corpse_time <= 0.0: queue_free()
		return
	tick_ecology(delta)
	attack_clock = maxf(0.0, attack_clock - delta)
	provoked = maxf(0.0, provoked - delta)
	var target_valid: bool = available(target)
	var distance: float = INF
	var direction: Vector3 = Vector3.ZERO
	if target_valid:
		var offset: Vector3 = flat_offset(target.global_position)
		distance = offset.length()
		direction = offset.normalized()
	var mother_valid: bool = available(mother)
	var calf_threatened: bool = false
	if available(calf) and target_valid and not bool(calf.get("infected")):
		calf_threatened = defend_calf or calf.global_position.distance_to(target.global_position) <= ECOLOGY.CALF_DEFENSE_RADIUS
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
					play_clip("attack")
					attack_requested.emit(target, attack_damage)
		POLICY.Intent.FOLLOW_MOTHER:
			var offset: Vector3 = flat_offset(mother.global_position)
			if offset.length() > 2.0:
				motion = offset.normalized() * walk_speed
		_:
			wander_clock -= delta
			if wander_clock <= 0.0:
				wander_clock = randf_range(2.0, 5.0)
				var angle: float = randf() * TAU
				wander_direction = Vector3(sin(angle), 0.0, cos(angle)) if randf() > 0.4 else Vector3.ZERO
			motion = wander_direction * walk_speed
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	if motion.length_squared() > 0.01:
		rotation.y = atan2(-motion.x, -motion.z)
		play_clip("run" if moving_fast else "walk")
	elif attack_clock <= 0.9:
		play_clip("idle")
	move_and_slide()
