extends CharacterBody3D
## Wander -> detect/investigate -> search -> return; existing attack wind-up/recovery retained.
var world
const COMBAT = preload("res://game/combat_zones.gd")
const ZOMBIE_TYPES = preload("res://game/zombie_types.gd")
const PERCEPTION = preload("res://game/zombie_perception.gd")
const ANIMATION_MOTION = preload("res://game/zombie_motion.gd")
const ACTIVITY = preload("res://game/zombie_activity.gd")
var zombie_kind: String = "common"
var attack_damage: int = 9
var barrier_damage: int = 9
var sight_range: float = 18.0
var memory_seconds: float = 4.0
var chase_seconds: float = 14.0
var attack_windup: float = 0.32
var attack_recovery: float = 0.9
var hit_stagger: float = 0.18
var reward_xp: int = 12
var type_label: String = "Comum"
var type_color: Color = Color("69bf63")

func configure_type(kind: String) -> void:
	zombie_kind=kind if ZOMBIE_TYPES.TYPES.has(kind) else "common"
	var spec: Dictionary=ZOMBIE_TYPES.profile(zombie_kind)
	hp=int(spec.hp)
	max_hp=hp
	speed=float(spec.speed)
	attack_damage=int(spec.damage)
	barrier_damage=int(spec.barrier)
	sight_range=float(spec.sight)
	memory_seconds=float(spec.memory)
	chase_seconds=float(spec.chase)
	attack_windup=float(spec.windup)
	attack_recovery=float(spec.recovery)
	hit_stagger=float(spec.stagger)
	reward_xp=int(spec.xp)
	type_label=str(spec.label)
	type_color=Color(str(spec.color))
var body_height := 1.8
var hp := 100
var max_hp := 100
var speed := 2.4
var boss := false
var animation: AnimationPlayer
var animation_motion := ANIMATION_MOTION.new()
var dead := false
var home := Vector3.ZERO
var last_seen := Vector3.ZERO
var memory := 0.0
var chase_elapsed := 0.0
var returning_home := false
var disengage_cooldown := 0.0
var return_stuck := 0.0
var seen_now: bool=false
var direct_route_clear: bool=false
var search_elapsed: float=0.0
var searching: bool=false
var search_points := PackedVector3Array()
var search_index: int=0
var search_goal:=Vector3.INF
var search_revision: int=-1
var path_revision: int=-1
var path_partial: bool=false
var distant_idle: bool=false
var activity := ACTIVITY.new()
var perception_scans: int=0

func leash_radius() -> float:
	return 60.0 if boss else 34.0

func chase_limit() -> float:
	return 24.0 if boss else chase_seconds

func memory_limit() -> float:
	return 6.0 if boss else memory_seconds

func home_distance(point: Vector3) -> float:
	return Vector2(point.x-home.x,point.z-home.z).length()

func abandon_pursuit() -> void:
	prey=null
	seen_now=false
	direct_route_clear=false
	clear_search()
	memory=0.0
	chase_elapsed=0.0
	returning_home=true
	disengage_cooldown=7.0 if boss else 5.0
	return_stuck=0.0
	windup=0.0
	barrier_target=null
	last_seen=home
	repath=0.0
	path_goal=Vector3.INF

func finish_return() -> void:
	returning_home=false
	return_stuck=0.0
	wander_goal=global_position
	wander_time=randf_range(2.0,4.0)
	repath=0.0
	path_goal=Vector3.INF

func can_acquire() -> bool:
	return not returning_home and disengage_cooldown<=0.0

var wander_goal := Vector3.ZERO
var wander_time := 0.0
var repath := 0.0
var path := PackedVector3Array()
var path_index := 0
var windup := 0.0
var raid_target: Node3D
var barrier_target: Node3D
var recovery := 0.0
var stagger := 0.0
var prey: Node3D
var target_scan := 0.0
var voice_clock := -1.0
var voice_hurt_cooldown := 0.0
var path_goal := Vector3.INF
var stuck_time := 0.0
var route_only := 0.0
var hp_bar: MeshInstance3D
var hp_back: MeshInstance3D
var type_tag: Label3D

func flat_delta(p: Vector3) -> Vector3:
	var d := p - global_position
	d.y = 0
	return d

func valid_prey(n: Variant) -> bool:
	if not is_instance_valid(n) or not n is Node3D or n.is_queued_for_deletion(): return false
	if n.is_in_group("wildlife"):
		# Ordinary zombies hunt healthy fauna, never their infected allies.
		return not boss and world.rules.survival_mode and not bool(n.get("dead")) and not bool(n.get("infected"))
	var id: String = "local" if n==world.player else str(n.get("player_id"))
	if world.rules.living(id).is_empty(): return false
	return world.safe<=0 if n==world.player else float(n.get("invulnerable"))<=0

func can_see_target(n: Variant) -> bool:
	return valid_prey(n) and world.clear_shot(self,n,true)

func clear_search() -> void:
	searching=false
	search_elapsed=0.0
	search_points.clear()
	search_index=0
	search_goal=Vector3.INF
	search_revision=-1

func remember_position(point: Vector3) -> void:
	wake_activity()
	clear_search()
	last_seen=point
	memory=memory_limit()

func begin_search() -> void:
	clear_search()
	searching=true
	search_points=PERCEPTION.search_points(last_seen,rotation.y,zombie_kind)
	repath=0.0
	path_goal=Vector3.INF

func search_direction(dt: float) -> Vector3:
	search_elapsed+=dt
	if search_elapsed>=PERCEPTION.search_duration(zombie_kind):
		abandon_pursuit()
		return Vector3.ZERO
	if search_elapsed<PERCEPTION.SEARCH_SCAN:
		rotation.y+=dt*2.6
		return Vector3.ZERO
	var nav=world.boss_navigation if boss else world.navigation
	if search_revision!=nav.revision:
		search_revision=nav.revision
		if search_goal!=Vector3.INF and not nav.segment_clear(global_position,search_goal):
			search_goal=Vector3.INF
	if search_goal!=Vector3.INF and flat_delta(search_goal).length()<0.65:
		search_goal=Vector3.INF
	while search_goal==Vector3.INF and search_index<search_points.size():
		var point: Vector3=search_points[search_index]
		search_index+=1
		if home_distance(point)>leash_radius() or flat_delta(point).length()<0.65: continue
		if not nav.segment_clear(global_position,point): continue
		search_goal=point
	if search_goal!=Vector3.INF:
		return flat_delta(search_goal).normalized()*0.65
	# If local paths are blocked, look around instead of walking through walls.
	rotation.y+=dt*2.6
	return Vector3.ZERO

# Hearing provides an investigation point, never a live target or permission to hit.
func hear_noise(point: Vector3,radius: float) -> bool:
	if dead or not can_acquire() or seen_now or home_distance(point)>leash_radius(): return false
	if not PERCEPTION.within_hearing(global_position,point,radius,zombie_kind): return false
	# Test solid geometry only after the cheap distance/height rejection.
	var start: Vector3=global_position+Vector3(0,0.45,0)
	var finish: Vector3=point+Vector3(0,0.45,0)
	if start.distance_squared_to(finish)>0.0001:
		var query:=PhysicsRayQueryParameters3D.create(start,finish,1,[get_rid()])
		var blocked: bool=not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
		if not PERCEPTION.within_hearing(global_position,point,PERCEPTION.audible_radius(radius,blocked),zombie_kind): return false
	# Repeated sounds at the same remembered spot must not restart the search budget.
	if searching and PERCEPTION.planar_distance(point,last_seen)<0.75 and absf(point.y-last_seen.y)<0.75: return true
	if memory<=0.0 and not searching:
		chase_elapsed=0.0
		voice_event("alert")
	if flat_delta(point).length()>1.1 and point.distance_to(last_seen)>0.75: repath=0.0
	remember_position(point)
	return true

func attack_contact(n: Variant,reach: float) -> bool:
	if not valid_prey(n): return false
	if n==world.player and is_instance_valid(n.car):
		return world.VEHICLE_CONTACT.gap(n.car,global_position)<=(1.05 if boss else 0.65) and world.clear_shot(self,n)
	return flat_delta(n.global_position).length()<=reach and absf(n.global_position.y-global_position.y)<2.0 and world.clear_shot(self,n)

func wildlife_candidates() -> Array:
	if boss or not world.rules.survival_mode or not is_instance_valid(world.wildlife): return []
	return world.wildlife.get("animals")

func strike_prey(n: Variant,reach: float) -> bool:
	if not attack_contact(n,reach): return false
	if n.is_in_group("wildlife"):
		n.call("receive_damage",attack_damage,self,true)
	elif n==world.player and world.rules.survival_mode:
		world.hurt_player(attack_damage,"",true,"melee")
	else:
		world.hurt_competitor("local" if n==world.player else str(n.get("player_id")),attack_damage)
	return true

func find_prey() -> void:
	if not can_acquire(): return
	perception_scans+=1
	var previous: Node3D=prey if is_instance_valid(prey) else null
	var was_visible: bool=seen_now
	seen_now=false
	direct_route_clear=false
	var best: float=INF
	var selected: Node3D
	var candidates: Array[Node3D]=[]
	for id in world.rules.players:
		var competitor: Node3D=world.competitor_node(id)
		if is_instance_valid(competitor): candidates.append(competitor)
	for animal in wildlife_candidates():
		if is_instance_valid(animal): candidates.append(animal)
	for n in candidates:
		if not valid_prey(n) or home_distance(n.global_position)>leash_radius(): continue
		var distance: float=flat_delta(n.global_position).length()
		var weighted: float=distance*(0.85 if n==previous else 1.0)
		# Slightly prefer human survivors at comparable distances.
		if n.is_in_group("wildlife"): weighted*=1.2
		if weighted>=best: continue
		var tracking: bool=was_visible and n==previous
		if not PERCEPTION.within_sight(global_position,n.global_position,rotation.y,sight_range,zombie_kind,tracking): continue
		if n==world.player and world.rules.survival_mode and distance>world.player_sight_range(sight_range,zombie_kind,tracking): continue
		if not can_see_target(n): continue
		best=weighted
		selected=n
	if is_instance_valid(selected):
		if memory<=0.0 and not was_visible and not searching:
			chase_elapsed=0.0
			voice_event("alert")
		if selected!=previous: repath=0.0
		prey=selected
		seen_now=true
		remember_position(selected.global_position)
		var nav=world.boss_navigation if boss else world.navigation
		direct_route_clear=nav.segment_clear(global_position,last_seen)
		return
	# Do not read a hidden target's current position for pursuit or barrier selection.
	prey=null
	if valid_prey(world.player) and world.rules.survival_mode and not is_instance_valid(world.player.car) and not world.player.swimming:
		var noise: float=PERCEPTION.movement_noise(world.player.velocity,world.player.is_on_floor(),world.player.sprinting,world.player.aim_blend,world.player.crouching,world.player.crawling)
		if noise>0.0: hear_noise(world.player.global_position,noise)

func face(direction: Vector3, dt: float) -> void:
	if direction.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), minf(dt * 10.0, 1.0))

func path_direction(goal: Vector3, dt: float, allow_partial: bool=false) -> Vector3:
	var nav=world.boss_navigation if boss else world.navigation
	repath -= dt
	if repath <= 0.0 or path_goal==Vector3.INF or goal.distance_to(path_goal)>2.0 or path_revision!=nav.revision or path_partial!=allow_partial:
		path_partial=allow_partial
		path=nav.route(global_position,goal,allow_partial)
		path_revision=nav.revision
		path_goal=goal
		path_index = 0
		repath = (ACTIVITY.IDLE_REPATH if distant_idle else 0.65) + randf_range(0.0, 0.2)
	while path_index < path.size() and flat_delta(path[path_index]).length() < 0.38:
		path_index += 1
	if path_index < path.size():
		return flat_delta(path[path_index]).normalized()
	return Vector3.ZERO

func voice_event(event: String) -> void:
	if is_instance_valid(world) and world.has_method("zombie_sound"):
		world.zombie_sound(event,zombie_kind,global_position+Vector3(0,body_height*0.30,0))

func update_voice(dt: float) -> void:
	# Deterministic stagger, without touching the simulation random stream.
	if voice_clock<0.0: voice_clock=2.0+float(get_instance_id()%41)*0.15
	voice_clock-=dt
	voice_hurt_cooldown=maxf(0.0,voice_hurt_cooldown-dt)
	if voice_clock<=0.0:
		voice_clock=6.0+float(get_instance_id()%31)*0.13
		if windup<=0.0 and recovery<=0.0 and stagger<=0.0:
			voice_event("idle")

func wake_activity() -> void:
	if not distant_idle: return
	distant_idle=false
	target_scan=0.0
	repath=0.0
	activity.wake(animation)

func update_activity() -> void:
	# Never economize active encounters, bosses or network/legacy simulation.
	var engaged: bool=boss or returning_home or searching or memory>0.0 or chase_elapsed>0.0 or seen_now or is_instance_valid(prey) or is_instance_valid(raid_target) or is_instance_valid(barrier_target) or windup>0.0 or recovery>0.0 or stagger>0.0
	var solo: bool=world.rules.survival_mode and not world.client_mode and not world.network.dedicated and world.remote_players.is_empty()
	if engaged or not solo or not is_instance_valid(world.player):
		wake_activity()
		return
	var offset: Vector3=world.player.global_position-global_position
	var far: bool=ACTIVITY.far_idle(distant_idle,Vector2(offset.x,offset.z).length_squared(),sight_range,false)
	if far:
		for animal in wildlife_candidates():
			if not valid_prey(animal): continue
			var distance: float=flat_delta(animal.global_position).length_squared()
			if distance<=pow(sight_range+4.0,2.0) and home_distance(animal.global_position)<=leash_radius():
				far=false
				break
	if far: distant_idle=true
	else: wake_activity()

func _physics_process(dt: float) -> void:
	if dead:
		return
	update_activity()
	update_voice(dt)
	# The cooldown starts after arriving home, rather than expiring on the way.
	if not returning_home: disengage_cooldown=maxf(0.0,disengage_cooldown-dt)
	if distant_idle:
		target_scan=0.0
	else:
		target_scan-=dt
		if target_scan<=0.0 and windup<=0.0:
			find_prey()
			target_scan=0.20+randf_range(0.0,0.12)
	var target: Vector3=last_seen
	var delta := flat_delta(target)
	var distance := delta.length()
	var reach := 2.6 if boss else 1.65
	var visible: bool=can_acquire() and seen_now and valid_prey(prey)
	memory=maxf(0.0,memory-dt)
	if seen_now and not valid_prey(prey):
		seen_now=false
		direct_route_clear=false
		prey=null
		visible=false
	if (is_instance_valid(prey) or searching or memory>0.0 or chase_elapsed>0.0) and not returning_home:
		chase_elapsed+=dt
		if chase_elapsed>=chase_limit() or home_distance(global_position)>=leash_radius() or home_distance(target)>leash_radius() or (not visible and memory<=0.0 and not searching):
			abandon_pursuit()
			visible=false
	var direction := Vector3.ZERO
	route_only=maxf(0,route_only-dt)
	recovery = maxf(0, recovery - dt)
	stagger = maxf(0, stagger - dt)
	if returning_home:
		if flat_delta(home).length()<1.5:
			finish_return()
		else:
			direction=path_direction(home,dt)*0.75
			if direction.length_squared()<0.01:
				return_stuck+=dt
				# If a new player structure blocks every route, stop at a safe reachable location.
				if return_stuck>=3.0:
					home=global_position
					finish_return()
	elif windup > 0:
		face(flat_delta(barrier_target.global_position) if is_instance_valid(barrier_target) else delta, dt)
		windup -= dt
		if windup <= 0:
			windup = 0.0
			# No hits through walls, or if the player dodges during the animation.
			if is_instance_valid(barrier_target):
				world.strike_barrier(self,barrier_target,reach+0.35,barrier_damage)
				barrier_target=null
			else:
				strike_prey(prey,reach+0.25)
			recovery = attack_recovery
	elif stagger > 0 or recovery > 0:
		face(delta, dt)
	elif is_instance_valid(raid_target) and not raid_target.is_queued_for_deletion() and not ((raid_target.kind==6 or world.BUILD.is_door(raid_target.kind)) and raid_target.gate_open) and not visible:
		var raid_delta := flat_delta(raid_target.global_position)
		var obstruction: Node3D=world.pursuit_barrier(self,raid_target.global_position,reach)
		if is_instance_valid(obstruction):
			barrier_target=obstruction
		elif raid_delta.length()<=reach and world.clear_shot(self,raid_target):
			barrier_target=raid_target
		if is_instance_valid(barrier_target):
			face(flat_delta(barrier_target.global_position),dt)
			windup=attack_windup
			play_anim("Idle_Attack",true)
			voice_event("attack")
		else:
			direction=path_direction(raid_target.global_position,dt)
			if direction.length_squared()<0.01: direction=raid_delta.normalized()
	elif visible and attack_contact(prey,reach):
		face(delta, dt)
		windup = attack_windup
		play_anim("Idle_Attack", true)
		voice_event("attack")
	elif searching and not visible:
		direction=search_direction(dt)
	elif memory > 0:
		var obstruction: Node3D=world.pursuit_barrier(self,last_seen,reach) if not visible and distance>0.45 else null
		# Site entrances prefer a reachable detour; a partial route brings the
		# infected to the last accessible point when the room is sealed.
		var planned: Vector3=Vector3.ZERO
		if not visible or not direct_route_clear or route_only>0 or is_on_wall():
			planned=path_direction(last_seen,dt,not visible)
		var blocked: bool=stuck_time>0.15 or route_only>0 or distance<1.1
		if is_instance_valid(obstruction) and obstruction.has_meta("site_door"):
			blocked=planned.length_squared()<0.01 or route_only>0
		if is_instance_valid(obstruction) and blocked:
			barrier_target=obstruction
			face(flat_delta(obstruction.global_position),dt)
			windup=attack_windup
			play_anim("Idle_Attack",true)
			voice_event("attack")
		elif not visible and distance<1.1:
			begin_search()
			direction=search_direction(dt)
		elif visible and direct_route_clear and route_only<=0 and not is_on_wall():
			direction=delta.normalized()
		else:
			direction=planned
	else:
		wander_time -= dt
		if wander_time <= 0:
			wander_time = randf_range(6.0, 10.0)
			wander_goal = home + Vector3(randf_range(-12, 12), 0, randf_range(-12, 12))
			wander_goal.x=clampf(wander_goal.x,-world.MAP_EDGE+2,world.MAP_EDGE-2)
			wander_goal.z=clampf(wander_goal.z,-world.MAP_EDGE+2,world.MAP_EDGE-2)
			repath = 0.0
		direction = path_direction(wander_goal, dt) * 0.45
	if direction.length_squared() > 0.01:
		face(direction, dt)
	var surface_speed: float=speed*world.terrain.movement_factor(global_position,body_height/2.0)
	velocity.x = move_toward(velocity.x, direction.x * surface_speed, dt * 14)
	velocity.z = move_toward(velocity.z, direction.z * surface_speed, dt * 14)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 18.0 * dt
	var old_position := global_position
	move_and_slide()
	var measured_speed: float=flat_delta(old_position).length()/maxf(dt,0.001)
	animation_motion.locomotion(zombie_kind,measured_speed,speed,body_height,dt,windup>0.0 or recovery>0.0 or stagger>0.0)
	activity.step(animation,distant_idle,dt)
	# Re-route if a visible target is behind a window, a corner or a physical obstacle.
	if direction.length_squared()>0.04 and flat_delta(old_position).length()<surface_speed*dt*0.25:
		stuck_time+=dt
		if stuck_time>0.35:
			route_only=2.0
			repath=0.0
			stuck_time=0.0
			if searching: search_goal=Vector3.INF
			if returning_home:
				return_stuck+=0.35
				if return_stuck>=3.0:
					home=global_position
					finish_return()
			elif memory<=0: wander_time=0.0
	else:
		stuck_time=0.0
		if returning_home and flat_delta(old_position).length()>surface_speed*dt*0.25:
			return_stuck=0.0

func bind_animation(value: AnimationPlayer) -> void:
	animation=value
	animation_motion.bind_player(value)

func play_anim(anim_name: String, restart: bool=false) -> void:
	if not is_instance_valid(animation): return
	match anim_name:
		"Idle_Attack": animation_motion.attack(zombie_kind,attack_windup,attack_recovery)
		"HitReact": animation_motion.hit_react(hit_stagger)
		"Death": animation_motion.die()
		"Idle": animation_motion.play_state("idle","Idle",0.12,1.0,restart)
		"Walk": animation_motion.play_state("walk","Walk",0.12,1.0,restart)
		"Run": animation_motion.play_state("run","Run",0.12,1.0,restart)

func pick_hit(point: Vector3, attacker: String = "local") -> bool:
	if dead: return false
	var local_y := to_local(point).y
	var head := not boss and COMBAT.is_head(local_y,body_height)
	hit(COMBAT.pick_damage(local_y,body_height,hp,boss),attacker)
	return head

func hit(amount: int, attacker: String = "local", attacker_body: Node3D = null) -> void:
	if dead or amount <= 0:
		return
	wake_activity()
	hp = maxi(0, hp - amount)
	if hp_bar != null:
		hp_bar.scale.x = maxf(0.001, float(hp) / max_hp)
	if hp <= 0:
		dead = true
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
		if hp_back != null: hp_back.hide()
		if hp_bar != null: hp_bar.hide()
		if is_instance_valid(type_tag): type_tag.hide()
		play_anim("Death", true)
		voice_event("death")
		world.mob_dead(self, attacker)
		if is_in_group("zombie_corpse"): return
		await get_tree().create_timer(1.4).timeout
		queue_free()
	else:
		if voice_hurt_cooldown<=0.0:
			voice_hurt_cooldown=0.6
			voice_event("hurt")
		var attacker_node: Node3D=attacker_body if is_instance_valid(attacker_body) else world.competitor_node(attacker)
		if can_acquire() and valid_prey(attacker_node) and home_distance(attacker_node.global_position)<=leash_radius():
			if not is_instance_valid(prey): chase_elapsed=0.0
			prey=attacker_node
			seen_now=false
			direct_route_clear=false
			remember_position(attacker_node.global_position)
			target_scan=0.0
			repath=0.0
		if windup <= 0 and not boss:
			stagger = hit_stagger
			play_anim("HitReact", true)
