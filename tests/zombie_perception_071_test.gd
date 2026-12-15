extends SceneTree
const PERCEPTION = preload("res://game/zombie_perception.gd")
const NAV = preload("res://game/navigation.gd")
const ACTOR = preload("res://game/actor.gd")
const VISIBILITY = preload("res://game/zombie_visibility.gd")
const DISTRACTION = preload("res://game/distraction.gd")
const INTERIOR_LIGHT=preload("res://game/site_lighting.gd")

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
	check(PERCEPTION.within_sight(Vector3.ZERO,Vector3(0,0,12),0,18,"common"),"front visible")
	check(not PERCEPTION.within_sight(Vector3.ZERO,Vector3(0,0,-12),0,18,"common"),"distant rear not acquired")
	check(PERCEPTION.within_sight(Vector3.ZERO,Vector3(0,0,-2),0,18,"common"),"close rear awareness")
	check(PERCEPTION.within_sight(Vector3.ZERO,Vector3(0,0,-12),0,18,"common",true),"tracked enemy may turn")
	check(not PERCEPTION.within_sight(Vector3.ZERO,Vector3(0,9,2),0,18,"common"),"vertical acquisition limit")
	check(PERCEPTION.within_sight(Vector3.ZERO,Vector3(10,0,2),0,29,"hunter"),"hunter wider vision")
	check(not PERCEPTION.within_sight(Vector3.ZERO,Vector3(10,0,2),0,18,"common"),"common narrower vision")
	check(PERCEPTION.within_hearing(Vector3.ZERO,Vector3(0,0,9),8,"hunter"),"hunter better hearing")
	check(not PERCEPTION.within_hearing(Vector3.ZERO,Vector3(0,0,9),8,"brute"),"brute shorter hearing")
	check(PERCEPTION.movement_noise(Vector3.ZERO,true,true)==0.0,"standing still emits no footsteps")
	check(PERCEPTION.movement_noise(Vector3(0,0,2),false,true)==0.0,"airborne motion emits no footsteps")
	check(PERCEPTION.movement_noise(Vector3(0,0,2),true,false)==PERCEPTION.WALK_NOISE,"ordinary walking noise")
	check(PERCEPTION.movement_noise(Vector3(0,0,2),true,true)==PERCEPTION.SPRINT_NOISE,"running louder than walking")
	check(PERCEPTION.movement_noise(Vector3(0,0,2),true,false,1.0)==PERCEPTION.AIM_NOISE,"aimed movement quieter")
	check(PERCEPTION.movement_noise(Vector3(0,0,0.5),true,false)<PERCEPTION.WALK_NOISE,"slow movement reduces noise")
	check(PERCEPTION.movement_noise(Vector3(0,0,2),true,false,0.0,true)==PERCEPTION.CROUCH_NOISE,"crouched footsteps quieter")
	check(PERCEPTION.movement_noise(Vector3.ZERO,true,false,0.0,true)==0.0,"stationary crouch silent")
	check(PERCEPTION.CROUCH_NOISE<PERCEPTION.AIM_NOISE,"crouch quieter than aimed walk")
	var movement=preload("res://game/player_movement.gd")
	check(is_equal_approx(movement.pace(5.0,0.0,true,true),2.4),"crouch overrides sprint")
	check(is_equal_approx(PERCEPTION.audible_radius(8.0,true),3.6) and PERCEPTION.audible_radius(8.0,false)==8.0,"wall dampens noise")
	check(PERCEPTION.search_duration("hunter")>PERCEPTION.search_duration("common"),"hunter searches longer")
	check(PERCEPTION.search_duration("brute")<PERCEPTION.search_duration("common"),"brute searches less")
	var anchor:=Vector3(12,1,-9)
	var local_points: PackedVector3Array=PERCEPTION.search_points(anchor,0.0,"common")
	check(local_points.size()==4,"bounded candidate count")
	for point in local_points:
		check(is_equal_approx(PERCEPTION.planar_distance(point,anchor),2.4) and point.y==anchor.y,"candidate remains around remembered stimulus")
	check(PERCEPTION.search_points(Vector3.INF,0.0,"common").is_empty(),"invalid stimulus does not create points")
	check(PERCEPTION.environment_radius("chest")<PERCEPTION.environment_radius("gate_close"),"chest quieter than door")
	check(PERCEPTION.environment_radius("break")>PERCEPTION.environment_radius("repair"),"collapse louder than repairs")
	check(PERCEPTION.impact_radius("stone")>PERCEPTION.impact_radius("wood"),"mineral impact louder than wood")
	check(PERCEPTION.environment_radius("unknown")==0.0,"unknown cosmetic events silent")
	var inbox: Array[Dictionary]=[]
	check(not PERCEPTION.enqueue_noise(inbox,Vector3.INF,12.0) and not PERCEPTION.enqueue_noise(inbox,Vector3.ZERO,0.0),"reject invalid noise")
	check(PERCEPTION.enqueue_noise(inbox,Vector3.ZERO,3.0),"valid noise queued")
	check(PERCEPTION.enqueue_noise(inbox,Vector3(0.2,0,0),8.0) and inbox.size()==1 and inbox[0].radius==8.0,"merge nearby events and retain loudest")
	check(PERCEPTION.enqueue_noise(inbox,Vector3.ZERO,2.0) and inbox[0].radius==8.0,"quiet duplicates do not replace loud events")
	inbox.clear()
	for i in range(PERCEPTION.MAX_PENDING_NOISE):
		PERCEPTION.enqueue_noise(inbox,Vector3(i*2.0,0,0),3.0)
	check(not PERCEPTION.enqueue_noise(inbox,Vector3(-5,0,0),1.0),"full inbox drops weaker event")
	check(PERCEPTION.enqueue_noise(inbox,Vector3(-5,0,0),18.0) and inbox.size()==PERCEPTION.MAX_PENDING_NOISE and inbox[0].radius==18.0,"full inbox retains louder event without growing")
	check(PERCEPTION.vehicle_noise(false,10.0,13.0,1.0)==0.0,"parked unoccupied car silent")
	check(PERCEPTION.vehicle_noise(true,0.0,13.0,1.0)==0.0,"empty fuel tank silent")
	check(PERCEPTION.vehicle_noise(true,10.0,0.0,0.0)==PERCEPTION.VEHICLE_IDLE_NOISE,"occupied fueled idle engine")
	check(PERCEPTION.vehicle_noise(true,10.0,13.0,1.0)==PERCEPTION.VEHICLE_MAX_NOISE,"fast vehicle emits maximum noise")
	check(PERCEPTION.vehicle_noise(true,10.0,0.0,1.0)>PERCEPTION.VEHICLE_IDLE_NOISE,"engine under load louder even if blocked")
	check(PERCEPTION.vehicle_noise(true,10.0,-13.0,-1.0)==PERCEPTION.VEHICLE_MAX_NOISE,"reversing uses absolute speed and throttle")
	check(PERCEPTION.vehicle_noise(true,NAN,1.0,1.0)==0.0,"invalid fuel rejected")
	check(PERCEPTION.generator_noise({"kind":"generator","fuel_left":12.0})==PERCEPTION.GENERATOR_NOISE,"fueled generator emits noise")
	check(PERCEPTION.generator_noise({"kind":"generator","fuel_left":0.0})==0.0,"empty generator silent")
	check(PERCEPTION.generator_noise({"kind":"lamp","fuel_left":12.0})==0.0,"other furniture does not emit engine noise")
	check(is_equal_approx(VISIBILITY.ambient_exposure(0.0,75),1.0),"clear morning grants full daylight sight")
	check(is_zero_approx(VISIBILITY.ambient_exposure(480.0,75)),"midnight grants no solar exposure")
	check(is_equal_approx(VISIBILITY.effective_range(18.0,"common",0.0),8.1),"ordinary zombie night acquisition range")
	check(is_equal_approx(VISIBILITY.effective_range(29.0,"hunter",0.0),18.85),"hunter retains superior night vision")
	check(is_equal_approx(VISIBILITY.effective_range(18.0,"common",0.0,true),13.5),"confirmed tracking retains longer range")
	check(VISIBILITY.effective_range(18.0,"common",1.0)==18.0,"light never extends nominal daytime sight")
	check(VISIBILITY.effective_range(4.0,"brute",0.0)==3.0,"near awareness preserved")
	check(VISIBILITY.personal_exposure(true,false,480.0)==1.0 and VISIBILITY.personal_exposure(false,false,480.0)==0.0,"carried flashlight advertises presence")
	check(VISIBILITY.personal_exposure(false,true,480.0)==1.0 and VISIBILITY.personal_exposure(true,true,0.0)==0.0,"headlights follow night driving policy")
	check(VISIBILITY.light_strength(0.0,9.0)==1.0 and VISIBILITY.light_strength(9.0,9.0)==0.0 and VISIBILITY.light_strength(4.5,9.0)<1.0,"local light attenuates to zero at range")
	var nav := NAV.new()
	nav.configure([Rect2(-2,-0.2,4,0.4)])
	check(not nav.segment_clear(Vector3(0,1,-4),Vector3(0,1,4)),"solid window sill blocks straight movement")
	check(nav.route(Vector3(0,1,-4),Vector3(0,1,4)).size()>4,"route around barrier")
	var revision: int=nav.revision
	nav.configure([])
	check(nav.revision>revision and nav.segment_clear(Vector3(0,1,-4),Vector3(0,1,4)),"navigation invalidated after obstruction removed")
	# Use actual game world and physical sight/attack rays, not a mocked raycast.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.rules.survival_mode=true
	world.rules.join("local")
	world.safe=0.0
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(0,0.9,10)
	world.collider(world,Vector3(0,-0.5,0),Vector3(80,1,80))
	world.navigation.configure([])
	world.boss_navigation.configure([])
	world.spawn_mob(Vector3.ZERO,false,"common")
	var mob=world.mobs.back()
	mob.set_physics_process(false)
	mob.rotation.y=0.0
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(mob.prey==world.player and mob.seen_now,"actor acquires visible player")
	check(mob.direct_route_clear,"clear ground allows direct pursuit")
	var known: Vector3=mob.last_seen
	var wall: StaticBody3D=world.collider(world,Vector3(0,1.5,5),Vector3(8,3,0.3))
	world.navigation.configure([Rect2(-4,4.85,8,0.3)])
	world.player.position=Vector3(2,0.9,11)
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(not mob.seen_now and not is_instance_valid(mob.prey),"wall breaks sight")
	check(mob.last_seen==known and mob.memory>0.0,"hidden player does not update known position")
	check(not mob.attack_contact(world.player,20.0),"actual ray prevents contact through wall")
	mob.memory=0.0
	mob.chase_elapsed=0.0
	check(not mob.hear_noise(Vector3(0,0.9,7),PERCEPTION.SPRINT_NOISE) and mob.memory==0.0,"solid wall muffles footsteps beyond reduced hearing radius")
	check(mob.hear_noise(Vector3(0,0.9,3),PERCEPTION.WALK_NOISE),"unobstructed walking sound is heard")
	mob.memory=0.0
	mob.chase_elapsed=0.0
	var sound_origin:=Vector3(0,0.9,7)
	world.structure_sound("gate_close",sound_origin)
	check(world.pending_environment_noise.size()==1 and mob.memory==0.0,"door audio schedules gameplay hearing independently of playback")
	world.flush_environment_noise()
	check(world.pending_environment_noise.is_empty() and mob.memory==0.0,"wall attenuates door noise and inbox clears")
	world.structure_sound("break",sound_origin)
	world.flush_environment_noise()
	check(mob.last_seen==sound_origin and mob.memory>0.0 and not is_instance_valid(mob.prey),"loud collapse behind wall triggers investigation of source")
	mob.memory=0.0
	mob.chase_elapsed=0.0
	world.structure_sound("unrecognized",sound_origin)
	check(world.pending_environment_noise.is_empty(),"unsupported cosmetic event never attracts zombies")
	world.rules.survival_mode=false
	check(not world.queue_environment_noise(sound_origin,18.0),"legacy mode unaffected")
	world.rules.survival_mode=true
	world.alert_zombies(Vector3(0,0.9,8),PERCEPTION.SHOT_NOISE)
	check(not is_instance_valid(mob.prey) and mob.last_seen==Vector3(0,0.9,8) and mob.memory>0.0,"sound provides location not target")
	var heard: Vector3=mob.last_seen
	check(not mob.hear_noise(Vector3(0,0.9,60),PERCEPTION.SHOT_NOISE) and mob.last_seen==heard,"far sounds ignored")
	mob.abandon_pursuit()
	check(not mob.hear_noise(Vector3(0,0.9,8),PERCEPTION.SHOT_NOISE),"returning zombie ignores fresh stimulus")
	mob.finish_return()
	check(not mob.can_acquire(),"cooldown preserved after returning")
	mob.disengage_cooldown=0.0
	mob.rotation.y=0.0
	wall.queue_free()
	world.player.position=Vector3(0,0.9,-9)
	world.navigation.configure([])
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(not is_instance_valid(mob.prey),"actor cannot see distant player behind")
	world.player.position=Vector3(0,0.9,-2)
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(mob.prey==world.player and mob.seen_now,"close player behind is noticed")
	# Put the character safely behind a sill; eye ray passes above it, grid does not.
	mob.abandon_pursuit()
	mob.finish_return()
	mob.disengage_cooldown=0.0
	mob.rotation.y=0.0
	world.player.position=Vector3(0,0.9,5)
	world.collider(world,Vector3(0,0.35,2.5),Vector3(6,0.7,0.3))
	world.navigation.configure([Rect2(-3,2.35,6,0.3)])
	await physics_frame
	await physics_frame
	mob.find_prey()
	check(mob.seen_now and not mob.direct_route_clear,"sees over sill but chooses pathfinding")
	# Physical cover hides the lowered camera; collider feet stay at the same height.
	var cover: StaticBody3D=world.collider(world,Vector3(0,0.625,4.3),Vector3(3,1.25,0.2))
	await physics_frame
	await physics_frame
	check(mob.can_see_target(world.player),"standing head visible above low cover")
	check(world.player.set_crouching(true) and world.player.crouching,"player enters crouch")
	var body: CollisionShape3D=world.player.get_node("BodyCollision")
	var short_shape: CapsuleShape3D=body.shape
	check(is_equal_approx(short_shape.height,1.2) and is_equal_approx(body.position.y-short_shape.height*0.5,-0.9),"capsule shrinks without moving feet")
	check(is_equal_approx(world.player.camera.position.y,0.1),"camera lowered with capsule")
	await physics_frame
	await physics_frame
	check(not mob.can_see_target(world.player),"low cover hides crouched head")
	var roof: StaticBody3D=world.collider(world,Vector3(0,1.45,5),Vector3(1.3,0.2,1.3))
	await physics_frame
	await physics_frame
	check(not world.player.set_crouching(false) and world.player.crouching,"overhead obstruction prevents standing")
	roof.queue_free()
	cover.queue_free()
	await physics_frame
	await physics_frame
	check(world.player.set_crouching(false) and not world.player.crouching,"stand after overhead obstruction removed")
	check(body.shape==world.walking_shape and is_zero_approx(body.position.y) and world.player.camera.position==world.player.WALK_CAMERA,"standing shape and camera restored")
	# A real actor investigates only the remembered location, skipping solid cells.
	mob.abandon_pursuit()
	mob.finish_return()
	mob.disengage_cooldown=0.0
	mob.rotation.y=0.0
	var remembered: Vector3=mob.global_position
	mob.remember_position(remembered)
	world.player.position=Vector3(40,0.9,40)
	world.navigation.configure([Rect2(remembered.x-0.4,remembered.z+1.0,0.8,2.0)])
	await physics_frame
	await physics_frame
	mob.begin_search()
	check(mob.searching and mob.search_points.size()==4,"search begins at last known spot")
	check(mob.search_direction(0.1)==Vector3.ZERO,"initial search scans before moving")
	var direction: Vector3=mob.search_direction(0.6)
	check(direction.x>0.5 and absf(direction.z)<0.01,"blocked first candidate skipped in favor of clear one")
	check(mob.search_goal==mob.search_points[1] and mob.search_index==2,"only clear candidate selected")
	var old_search: float=mob.search_elapsed
	check(mob.hear_noise(remembered,PERCEPTION.WALK_NOISE) and mob.search_elapsed==old_search,"same sound cannot restart search")
	mob.find_prey()
	check(mob.searching and mob.last_seen==remembered and not is_instance_valid(mob.prey),"hidden moving target never relocates search")
	# Changing navigation invalidates a search waypoint that is no longer reachable.
	world.navigation.configure([Rect2(remembered.x+1.0,remembered.z-0.4,2.0,0.8)])
	var previous_goal: Vector3=mob.search_goal
	mob.search_direction(0.1)
	check(mob.search_goal!=previous_goal,"new obstruction invalidates waypoint")
	mob.memory=0.0
	var noise_point: Vector3=remembered+Vector3(-1.0,0,0)
	check(mob.hear_noise(noise_point,PERCEPTION.WALK_NOISE) and not mob.searching and mob.last_seen==noise_point and mob.memory>0.0,"fresh audible stimulus redirects investigation")
	mob.begin_search()
	check(mob.search_direction(PERCEPTION.search_duration("common"))==Vector3.ZERO and mob.returning_home and not mob.searching and mob.memory==0.0,"expired search returns home")
	# Selected physical stack pays once; failed throws never spend resources.
	var own: Dictionary=world.rules.living("local")
	own.stone=2
	DISTRACTION.CARRY.sync(own)
	for i in range(DISTRACTION.CARRY.quick_count(own)):
		own.carry_selected=i
		if not DISTRACTION.selected_key(own).is_empty(): break
	var stone_key: String=DISTRACTION.selected_key(own)
	check(not stone_key.is_empty(),"stone available in active physical slot")
	check(not DISTRACTION.consume(own,"invalid") and own.stone==2,"invalid selection cannot consume stone")
	check(DISTRACTION.launch(Vector3.ZERO,Vector3.ZERO,RID()).is_empty(),"invalid throw direction refused")
	# Actual physics: wall interrupts the flight; impact, not player, creates noise.
	mob.finish_return()
	mob.disengage_cooldown=0.0
	mob.position=Vector3(10.5,0.9,-6.0)
	world.player.position=Vector3(8,0.9,-8)
	world.player.rotation.y=PI
	world.player.camera.rotation=Vector3.ZERO
	world.collider(world,Vector3(8,1.5,-4),Vector3(3,3,0.3))
	world.pending_environment_noise.clear()
	await physics_frame
	await physics_frame
	var hp_before: int=mob.hp
	check(world.try_throw_stone(stone_key) and own.stone==1,"real throw consumes exactly one stone")
	check(world.distraction_flights.size()==1 and world.pending_environment_noise.is_empty(),"launch creates flight without noise")
	check(not world.try_throw_stone(stone_key) and own.stone==1,"cooldown refuses second throw without charging")
	world.tick_distractions(0.05)
	check(world.distraction_flights.size()==1 and world.pending_environment_noise.is_empty(),"airborne stone remains silent")
	for i in range(40):
		if world.distraction_flights.is_empty(): break
		world.tick_distractions(0.05)
	check(world.distraction_flights.is_empty() and world.pending_environment_noise.size()==1,"physical impact produces one noise and removes projectile")
	if world.pending_environment_noise.size()==1:
		var impact: Vector3=world.pending_environment_noise[0].point
		check(absf(impact.z+4.27)<0.3 and absf(impact.x-8.0)<0.1,"stone stops at wall instead of passing through")
		check(world.pending_environment_noise[0].radius==DISTRACTION.NOISE_RADIUS,"impact uses distraction radius")
		world.flush_environment_noise()
		check(mob.last_seen.distance_to(impact)<0.01 and mob.memory>0.0 and not is_instance_valid(mob.prey),"zombie investigates actual impact without acquiring player")
	check(mob.hp==hp_before,"distraction does not cause damage")
	world.tick_distractions(1.0)
	check(world.pending_environment_noise.is_empty(),"resolved projectile cannot emit again")
	# Continuous sources use the same physical hearing and bounded inbox.
	mob.abandon_pursuit()
	mob.finish_return()
	mob.disengage_cooldown=0.0
	var machine:=Node3D.new()
	world.add_child(machine)
	machine.position=Vector3(15,0,-6)
	machine.set_meta("driver","local")
	machine.set_meta("fuel",10.0)
	machine.set_meta("size",Vector3(2,1.5,4))
	machine.set_meta("audio_speed",0.0)
	machine.set_meta("audio_throttle",0.0)
	world.cars.append(machine)
	world.machine_noise_clock=0.0
	world.tick_machine_noise(0.2)
	check(world.pending_environment_noise.is_empty(),"machine sampling does not occur every frame")
	world.tick_machine_noise(0.61)
	check(world.pending_environment_noise.size()==1,"one machine noise per sampling interval")
	var engine_source: Vector3=machine.global_position+Vector3.UP*1.5
	world.flush_environment_noise()
	check(mob.last_seen==engine_source and mob.memory>0.0 and not is_instance_valid(mob.prey),"zombie investigates running engine source")
	world.tick_machine_noise(5.0)
	check(world.pending_environment_noise.size()==1,"large delta cannot produce catch-up noise burst")
	world.pending_environment_noise.clear()
	machine.set_meta("fuel",0.0)
	world.tick_machine_noise(1.0)
	check(world.pending_environment_noise.is_empty(),"depleted engine stops broadcasting")
	machine.set_meta("fuel",10.0)
	machine.set_meta("driver","")
	world.tick_machine_noise(1.0)
	check(world.pending_environment_noise.is_empty(),"abandoned vehicle stops broadcasting")
	var generator_at:=Vector3(14,0,-3)
	var generators: Array=[{"kind":"generator","at":generator_at,"fuel_left":10.0},{"kind":"generator","at":Vector3(15,0,-9),"fuel_left":0.0},{"kind":"lamp","at":Vector3(12,0,-7),"fuel_left":10.0}]
	PERCEPTION.collect_machine_noise(world.pending_environment_noise,world.cars,generators)
	check(world.pending_environment_noise.size()==1,"only fueled generators contribute noise")
	world.flush_environment_noise()
	check(mob.last_seen==generator_at+Vector3.UP*0.9 and mob.memory>0.0 and not is_instance_valid(mob.prey),"generator noise redirects investigation")
	generators[0].fuel_left=0.0
	PERCEPTION.collect_machine_noise(world.pending_environment_noise,world.cars,generators)
	check(world.pending_environment_noise.is_empty(),"depleted generator stops broadcasting")
	world.cars.erase(machine)
	machine.free()
	# A real actor uses authoritative time, not rendered light nodes.
	mob.position=Vector3(0,0.9,-20)
	mob.home=mob.position
	mob.abandon_pursuit()
	mob.finish_return()
	mob.disengage_cooldown=0.0
	mob.rotation.y=0.0
	world.player.position=Vector3(0,0.9,-8)
	world.player.velocity=Vector3.ZERO
	world.player.flashlight_enabled=false
	world.rules.time=480.0
	world.navigation.configure([])
	await physics_frame
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(not mob.seen_now and not is_instance_valid(mob.prey),"darkness prevents distant initial acquisition")
	world.player.flashlight_enabled=true
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(mob.seen_now and mob.prey==world.player,"switched-on flashlight exposes survivor at night")
	world.player.flashlight_enabled=false
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(mob.seen_now,"turning off light does not instantly erase confirmed tracking")
	world.player.position=Vector3(0,0.9,-5)
	await physics_frame
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(not mob.seen_now and not is_instance_valid(mob.prey) and mob.memory>0.0,"darkness breaks distant tracking while memory persists")
	world.player.position=Vector3(0,0.9,-17.5)
	await physics_frame
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(mob.seen_now,"nearby player remains visible in darkness")
	world.player.position=Vector3(0,0.9,-8)
	world.player.flashlight_enabled=true
	var light_wall: StaticBody3D=world.collider(world,Vector3(0,1.5,-14),Vector3(4,3,0.3))
	await physics_frame
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(not mob.seen_now,"flashlight never bypasses a wall")
	light_wall.queue_free()
	world.player.flashlight_enabled=false
	world.rules.time=0.0
	await physics_frame
	await physics_frame
	world.sight_sample_frame=-1
	mob.find_prey()
	check(mob.seen_now,"daylight restores ordinary acquisition")
	# Furniture power and ray occlusion, without requiring a rendered Light3D.
	var lamp:=Node3D.new()
	world.add_child(lamp)
	lamp.position=Vector3(2,0,-8)
	var lamp_body: StaticBody3D=world.collider(lamp,Vector3(0,1.1,0),Vector3(0.38,2.2,0.38))
	var lights: Array=[{"kind":"lamp","at":lamp.global_position,"enabled":true,"node":lamp,"body":lamp_body},{"kind":"generator","at":Vector3(5,0,-8),"fuel_left":10.0}]
	var sample_target: Vector3=world.player.camera.global_position
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
	check(VISIBILITY.furniture_exposure(sample_target,lights,space)>0.7,"powered lamp increases nearby exposure")
	lights[1].fuel_left=0.0
	check(VISIBILITY.furniture_exposure(sample_target,lights,space)==0.0,"unpowered lamp has no exposure")
	lights[1].fuel_left=10.0
	lights[0].enabled=false
	check(VISIBILITY.furniture_exposure(sample_target,lights,space)==0.0,"switched-off lamp has no exposure")
	lights[0].enabled=true
	var shade: StaticBody3D=world.collider(world,Vector3(1,1.5,-8),Vector3(0.2,3,2))
	await physics_frame
	await physics_frame
	check(VISIBILITY.furniture_exposure(sample_target,lights,world.get_world_3d().direct_space_state)==0.0,"solid wall blocks lamp influence")
	shade.queue_free()
	var torch:=Node3D.new()
	world.add_child(torch)
	torch.position=Vector3(-2,0,-8)
	var torches: Array=[{"kind":"torch","at":torch.global_position,"enabled":true,"fuel_left":10.0,"node":torch}]
	await physics_frame
	await physics_frame
	check(VISIBILITY.furniture_exposure(sample_target,torches,world.get_world_3d().direct_space_state)>0.5,"burning torch lights survivor")
	torches[0].fuel_left=0.0
	check(VISIBILITY.furniture_exposure(sample_target,torches,world.get_world_3d().direct_space_state)==0.0,"exhausted torch stops affecting exposure")
	# A controlled light_room uses real collision rays, not a rendering quality flag.
	var chamber:=Node3D.new()
	world.add_child(chamber)
	chamber.position=Vector3(30,0,30)
	var chamber_sites: Array=[{"id":0,"at":chamber.global_position}]
	var eye: Vector3=chamber.global_position+Vector3(0.35,1.55,0)
	var light_room: Dictionary=INTERIOR_LIGHT.room_at(chamber_sites,8,eye)
	check(not light_room.is_empty() and INTERIOR_LIGHT.room_at(chamber_sites,8,eye+Vector3.UP*3).is_empty(),"only eyes inside the authored light_room qualify")
	check(INTERIOR_LIGHT.room_at(chamber_sites,8,eye+Vector3(0,0,8)).is_empty(),"outdoor camera never qualifies as indoors")
	check(INTERIOR_LIGHT.sample(light_room,eye,world.get_world_3d().direct_space_state)==0.0,"unroofed space receives full ambient exposure")
	world.collider(chamber,Vector3(0,2.92,0),Vector3(6.4,0.24,5.4))
	await physics_frame
	await physics_frame
	var canopy: float=INTERIOR_LIGHT.sample(light_room,eye,world.get_world_3d().direct_space_state)
	check(is_equal_approx(canopy,0.2),"roof alone provides mild shade")
	world.collider(chamber,Vector3(0,1.4,-2.5),Vector3(6,2.8,0.22))
	for side in [-1.0,1.0]:
		world.collider(chamber,Vector3(side*2.9,1.4,0),Vector3(0.22,2.8,5))
		world.collider(chamber,Vector3(side*2.1,1.4,2.5),Vector3(1.8,2.8,0.22))
	var aperture: StaticBody3D=world.collider(chamber,Vector3(0,1.06,2.5),Vector3(2.4,2.12,0.12))
	await physics_frame
	await physics_frame
	var closed_shelter: float=INTERIOR_LIGHT.sample(light_room,eye,world.get_world_3d().direct_space_state)
	check(closed_shelter>canopy and closed_shelter<=1.0,"enclosed roofed light_room is darker than canopy")
	aperture.collision_layer=0
	await physics_frame
	await physics_frame
	var open_shelter: float=INTERIOR_LIGHT.sample(light_room,eye,world.get_world_3d().direct_space_state)
	check(open_shelter<closed_shelter,"actual opened entrance increases ambient access")
	check(INTERIOR_LIGHT.ambient_factor(closed_shelter,0.0)<INTERIOR_LIGHT.ambient_factor(open_shelter,0.0),"night interior responds to opening")
	check(INTERIOR_LIGHT.ambient_factor(1.0,0.0)<INTERIOR_LIGHT.ambient_factor(1.0,1.12),"same enclosed light_room darker at night")
	check(INTERIOR_LIGHT.ambient_factor(0.0,0.0)==1.0 and INTERIOR_LIGHT.sight_factor(0.0)==1.0,"outdoor ambient and acquisition unchanged")
	check(INTERIOR_LIGHT.sight_factor(closed_shelter)<INTERIOR_LIGHT.sight_factor(open_shelter),"physical shelter also reduces daytime exposure")
	var middle: float=INTERIOR_LIGHT.blend(0.0,1.0,0.1)
	check(middle>0.0 and middle<1.0 and INTERIOR_LIGHT.blend(middle,1.0,0.1)>middle,"interior transition is gradual")
	chamber.free()
	# Closed doors are physical barriers, not knowledge of the hidden survivor.
	var door=preload("res://game/site_door.gd").new()
	world.add_child(door)
	door.position=Vector3(-15,0,-12)
	door.configure(world,2.4)
	door.apply_open(false)
	mob.position=Vector3(-15.75,0.9,-12.75)
	mob.home=mob.position
	world.player.position=Vector3(-15.75,0.9,-9)
	mob.abandon_pursuit()
	mob.finish_return()
	mob.disengage_cooldown=0.0
	mob.rotation.y=0.0
	world.navigation.configure(door.nav_rects())
	await physics_frame
	await physics_frame
	var leaf: Node3D=world.pursuit_barrier(mob,world.player.position,1.65)
	check(is_instance_valid(leaf) and leaf.get_meta("site_door")==door,"closed site door detected by physical pursuit ray")
	check(not mob.can_see_target(world.player),"closed entry blocks visual acquisition")
	check(world.navigation.route(mob.position,world.player.position).size()>0,"open alternative route around isolated entry")
	var enclosure: Array=[Rect2(-17,-12.1,4,0.2),Rect2(-17,-12,0.2,4),Rect2(-13.2,-12,0.2,4),Rect2(-17,-8.2,4,0.2)]
	world.navigation.configure(enclosure)
	var sealed_goal:=Vector3(-15.75,0.9,-9)
	check(world.navigation.route(mob.position,sealed_goal).is_empty(),"sealed room has no complete route")
	var approach: PackedVector3Array=world.navigation.route(Vector3(-15.75,0.9,-16.5),sealed_goal,true)
	var room_rect:=Rect2(-17,-12,4,4)
	var outside: bool=not approach.is_empty()
	for waypoint in approach:
		if room_rect.has_point(Vector2(waypoint.x,waypoint.z)): outside=false
	check(outside and approach[-1].distance_to(sealed_goal)<Vector3(-15.75,0.9,-16.5).distance_to(sealed_goal),"partial route approaches reachable boundary without entering sealed room")
	check(world.strike_barrier(mob,leaf,2.0,9) and door.hp==63,"zombie strike damages shared door durability")
	door.apply_open(true)
	check(not world.strike_barrier(mob,leaf,2.0,9) and door.hp==63,"opening door cancels pending barrier damage")
	door.apply_open(false)
	await physics_frame
	await physics_frame
	check(door.record()=={"open":false,"hp":63},"damaged door save record")
	check(door.valid_record(true) and door.valid_record(false) and not door.valid_record({"open":false,"hp":0}),"legacy boolean and invalid broken record handling")
	check(world.strike_barrier(mob,leaf,2.0,63) and door.hp==0 and door.open,"door collapses at zero durability")
	check(door.nav_rects().is_empty() and door.leaves[0].collision_layer==0 and not door.leaves[0].visible,"destroyed entrance removes physical and navigation obstruction")
	check(door.toggle()=="Porta destruída" and not world.strike_barrier(mob,leaf,2.0,9),"destroyed door cannot close or take repeated damage")
	await physics_frame
	await physics_frame
	check(mob.can_see_target(world.player),"breached doorway permits line of sight")
	var broken: Variant=door.record()
	door.restore(false)
	check(door.hp==door.MAX_HP and not door.open and door.leaves[0].collision_layer==1,"legacy closed door restores full durability")
	door.restore(broken)
	check(door.hp==0 and door.open and door.nav_rects().is_empty(),"broken door remains destroyed after restoration")
	# Authored tables retain the original fixture identity but provide a physical cavity.
	var room:=Node3D.new()
	world.add_child(room)
	room.position=Vector3(-22,0,-22)
	var interiors=preload("res://game/site_interiors.gd")
	interiors.render_items(world,room,[interiors.entry("table.glb",0.0,0.0,Vector3(1.65,0.75,0.9))])
	var table: StaticBody3D=room.get_node("SiteFixture_0")
	check(table.get_meta("crawl_cover",false) and table.get_meta("site_fixture_index")==0,"table cavity retains fixture identity")
	check(table.find_children("*","CollisionShape3D",false,false).size()==5,"tabletop and four legs have physical collision")
	world.player.position=Vector3(-22,0.9,-22)
	world.player.restore_posture("crawl")
	mob.position=Vector3(-22,0.9,-23)
	mob.home=mob.position
	mob.rotation.y=0.0
	await physics_frame
	await physics_frame
	var crawl_body: CollisionShape3D=world.player.get_node("BodyCollision")
	var crawl_capsule: CapsuleShape3D=crawl_body.shape
	check(world.player.crawling and world.player.crouching and world.player.posture()=="crawl","restored low posture remains active")
	check(is_equal_approx(crawl_capsule.height,0.5) and is_equal_approx(crawl_capsule.radius,0.22) and is_equal_approx(crawl_body.position.y-crawl_capsule.height*0.5,-0.9),"crawl shrinks capsule without moving feet")
	var low_query:=PhysicsShapeQueryParameters3D.new()
	low_query.shape=crawl_capsule
	low_query.transform=Transform3D(Basis.IDENTITY,world.player.global_position+Vector3(0,crawl_body.position.y+0.035,0))
	low_query.collision_mask=1
	low_query.exclude=[world.player.get_rid()]
	check(world.get_world_3d().direct_space_state.intersect_shape(low_query,1).is_empty(),"low capsule fits beneath tabletop")
	check(not world.player.set_crawling(false) and world.player.crawling,"cannot stand through tabletop")
	check(not world.clear_shot(mob,world.player,true),"solid tabletop occludes lowered camera from close standing zombie")
	check(is_equal_approx(world.combat_aim(world.player).y,world.player.global_position.y+crawl_body.position.y),"combat aims at real low body center")
	check(PERCEPTION.movement_noise(Vector3(0,0,2),true,false,0.0,true,true)==0.8,"crawl movement quieter than normal crouch")
	check(is_equal_approx(movement.pace(5.0,0.0,true,true,true),1.25),"crawl speed overrides sprint")
	world.player.position=Vector3(-20,0.9,-22)
	await physics_frame
	await physics_frame
	check(world.player.set_crawling(false) and world.player.posture()=="stand" and crawl_body.shape==world.walking_shape,"standing restored outside furniture")
	# Raised beds use the original art but have a real unobstructed lower volume.
	var bedroom:=Node3D.new()
	world.add_child(bedroom)
	bedroom.position=Vector3(-28,0,-22)
	interiors.render_items(world,bedroom,[interiors.entry("bedSingle.glb",0.0,0.0,Vector3(1.35,0.8,2.15))])
	var bed: StaticBody3D=bedroom.get_node("SiteFixture_0")
	check(bed.get_meta("crawl_cover",false) and is_equal_approx(float(bed.get_meta("crawl_clearance",0.0)),interiors.BED_CLEARANCE),"raised original bed declares physical clearance")
	check(bed.find_children("*","CollisionShape3D",false,false).size()==6,"bed deck, headboard and four supports are physical")
	world.player.position=Vector3(-28,0.9,-22)
	world.player.restore_posture("crawl")
	await physics_frame
	await physics_frame
	low_query.transform=Transform3D(Basis.IDENTITY,world.player.global_position+Vector3(0,crawl_body.position.y+0.035,0))
	check(world.get_world_3d().direct_space_state.intersect_shape(low_query,1).is_empty(),"crawl capsule fits beneath raised bed")
	check(not world.player.set_crawling(false),"bed deck blocks standing")
	var shape_before: Shape3D=crawl_body.shape
	var camera_before: Vector3=world.player.camera.position
	var position_before: Vector3=world.player.position
	world.player.update_crawl_visual(0.25,0.0)
	check(is_instance_valid(world.player.crawl_rig) and world.player.crawl_rig.visible,"crawl arms visible during low posture")
	var phase_before: float=world.player.crawl_phase
	var hand_before: Vector3=world.player.crawl_rig.right_hand.position
	world.player.update_crawl_visual(0.25,1.0)
	check(world.player.crawl_phase!=phase_before and world.player.crawl_rig.right_hand.position!=hand_before,"measured movement animates crawl hands")
	phase_before=world.player.crawl_phase
	world.player.update_crawl_visual(0.25,0.0)
	check(world.player.crawl_phase==phase_before and world.player.crawl_effort==0.0,"stationary crawl animation stops advancing")
	check(crawl_body.shape==shape_before and world.player.camera.position==camera_before and world.player.position==position_before,"cosmetic crawl pose does not alter physics or camera")
	world.player.position=Vector3(-26,0.9,-22)
	await physics_frame
	await physics_frame
	check(world.player.set_crawling(false) and not world.player.crawl_rig.visible,"standing outside bed hides crawl arms")
	# Walk-in wardrobes use real shell, overlapping leaves and ordinary collision.
	var wardrobe=preload("res://game/site_wardrobe.gd")
	var cabinet: Node3D=wardrobe.attach(world,world,Vector3(-32,0,-22))
	var cabinet_center: Vector3=cabinet.get_parent().global_position
	world.player.position=cabinet_center+Vector3(0,0.9,2.4)
	mob.position=cabinet_center+Vector3(0,0.9,5)
	mob.home=mob.position
	await physics_frame
	await physics_frame
	check(not cabinet.open and cabinet.label=="Armário","new wardrobe starts closed with contextual identity")
	var closed_pose: Transform3D=cabinet.leaves[0].transform
	check(cabinet.toggle()=="Abrindo: Armário" and cabinet.moving and not cabinet.open,"wardrobe begins physical opening from outside")
	check(cabinet.leaves[0].transform==closed_pose,"opening does not teleport physical leaf")
	cabinet.tick_motion(0.05)
	check(cabinet.amount>0.0 and cabinet.amount<1.0 and cabinet.leaves[0].transform==cabinet.leaf_transform(0,cabinet.amount),"intermediate physical leaf follows hinge")
	var saved_motion: Variant=cabinet.record()
	check(cabinet.valid_record(saved_motion) and saved_motion.has("motion"),"partial door motion is saveable")
	cabinet.apply_open(false)
	cabinet.restore(saved_motion)
	check(cabinet.moving and is_equal_approx(cabinet.amount,float(saved_motion.motion[0])),"motion and collision restored at exact intermediate angle")
	check(not cabinet.valid_record({"open":false,"hp":72,"motion":[NAN,1.0]}) and not cabinet.valid_record({"open":false,"hp":72,"motion":[0.5,0.0]}),"invalid motion record rejected")
	for step in range(12): cabinet.tick_motion(0.05)
	check(cabinet.open and not cabinet.moving and is_equal_approx(cabinet.amount,1.0),"wardrobe reaches open endpoint")
	await physics_frame
	await physics_frame
	var inside: Vector3=cabinet_center+Vector3(0,0.9,0)
	var clearance:=PhysicsShapeQueryParameters3D.new()
	clearance.shape=world.walking_shape
	clearance.transform=Transform3D(Basis.IDENTITY,inside+Vector3.UP*0.035)
	clearance.collision_mask=1
	clearance.exclude=[world.player.get_rid()]
	check(world.get_world_3d().direct_space_state.intersect_shape(clearance,1).is_empty(),"standing body fits inside wardrobe")
	var walking_motion:=PhysicsShapeQueryParameters3D.new()
	walking_motion.shape=world.walking_shape
	walking_motion.transform=Transform3D(Basis.IDENTITY,cabinet_center+Vector3(0,0.935,2.0))
	walking_motion.motion=Vector3(0,0,-2.0)
	walking_motion.collision_mask=1
	walking_motion.exclude=[world.player.get_rid()]
	var fraction: PackedFloat32Array=world.get_world_3d().direct_space_state.cast_motion(walking_motion)
	check(fraction.size()==2 and fraction[0]>0.99,"open wardrobe has a clear walk-in route")
	world.player.position=inside
	await physics_frame
	await physics_frame
	check(cabinet.toggle()=="Fechando: Armário" and cabinet.moving,"survivor can start closing door from inside")
	mob.position=cabinet_center+Vector3(0,0.9,0.97)
	await physics_frame
	await physics_frame
	for step in range(12):
		cabinet.tick_motion(0.05)
		if cabinet.blocked: break
	check(cabinet.moving and cabinet.blocked,"character entering swing pauses closing")
	var stopped_amount: float=cabinet.amount
	cabinet.tick_motion(0.05)
	check(is_equal_approx(cabinet.amount,stopped_amount),"blocked door cannot advance through occupant")
	mob.position=cabinet_center+Vector3(0,0.9,5)
	await physics_frame
	await physics_frame
	for step in range(12): cabinet.tick_motion(0.05)
	check(not cabinet.moving and not cabinet.open and not cabinet.blocked,"door resumes and closes when sweep is clear")
	mob.position=cabinet_center+Vector3(0,0.9,1.55)
	mob.home=mob.position
	mob.rotation.y=PI
	await physics_frame
	await physics_frame
	check(not world.clear_shot(mob,world.player,true),"closed overlapping wardrobe leaves block center sight")
	check(not world.clear_shot(mob,world.player),"closed wardrobe blocks direct contact ray")
	var cabinet_leaf: Node3D=world.pursuit_barrier(mob,inside,1.65)
	check(is_instance_valid(cabinet_leaf) and cabinet_leaf.get_meta("site_door")==cabinet,"remembered target can lead infected to wardrobe front")
	check(world.strike_barrier(mob,cabinet_leaf,2.0,27) and cabinet.hp==45,"wardrobe uses same physical barrier damage")
	check(cabinet.record()=={"open":false,"hp":45},"wardrobe condition can be saved")
	check(cabinet.wear_marks[0].visible and not cabinet.wear_marks[1].visible,"first visual crack tier follows real door HP")
	check(world.strike_barrier(mob,cabinet_leaf,2.0,24) and cabinet.hp==21 and cabinet.wear_marks[1].visible,"heavy damage reveals second crack tier")
	check(world.strike_barrier(mob,cabinet_leaf,2.0,45) and cabinet.hp==0,"infected can destroy hiding door")
	await physics_frame
	await physics_frame
	check(world.clear_shot(mob,world.player,true),"destroyed wardrobe no longer conceals player")
	cabinet.restore(false)
	check(cabinet.hp==cabinet.MAX_HP and not cabinet.open,"legacy or missing wardrobe state restores intact closed door")
	check(not cabinet.wear_marks[0].visible and not cabinet.wear_marks[1].visible,"restoring intact door clears wear marks")
	world.free()
	await process_frame
	print("Zombie perception 0.71 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
