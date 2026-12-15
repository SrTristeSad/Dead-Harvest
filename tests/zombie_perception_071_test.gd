extends SceneTree
const PERCEPTION = preload("res://game/zombie_perception.gd")
const NAV = preload("res://game/navigation.gd")
const ACTOR = preload("res://game/actor.gd")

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
	check(is_equal_approx(PERCEPTION.audible_radius(8.0,true),3.6) and PERCEPTION.audible_radius(8.0,false)==8.0,"wall dampens noise")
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
	world.free()
	await process_frame
	print("Zombie perception 0.71 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
