extends CharacterBody3D
## Physical resident locomotion. Social state and persistence stay in social.gd.
var world
var animation: AnimationPlayer
var route := PackedVector3Array()
var route_index := 0
var route_goal := Vector3.INF
var repath := 0.0
var stuck := 0.0
var mode := "trabalho"
var threat: Node3D
var scan := 0.0
var last_threat := Vector3.INF
var panic := 0.0
var defend_cooldown := 0.0
var escape_goal := Vector3.INF
var escape_time := 0.0
var help_cooldown := 0.0

static func flat(origin: Vector3, destination: Vector3) -> Vector3:
	return Vector3(destination.x-origin.x,0,destination.z-origin.z)

func play_anim(name_value: String, restart: bool=false) -> void:
	if not is_instance_valid(animation): return
	for key in animation.get_animation_list():
		if str(key).get_file()==name_value:
			if restart or animation.current_animation!=key or not animation.is_playing(): animation.play(key,0.12)
			return

func face(direction: Vector3, dt: float) -> void:
	if direction.length_squared()>0.01:
		rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.z),minf(dt*10.0,1.0))

func direction_to(goal: Vector3, dt: float) -> Vector3:
	if goal==Vector3.INF or flat(global_position,goal).length()<0.65: return Vector3.ZERO
	repath-=dt
	if repath<=0 or route_goal==Vector3.INF or flat(route_goal,goal).length()>0.65:
		route=world.navigation.route(global_position,goal)
		route_index=0
		route_goal=goal
		repath=1.1
	while route_index<route.size() and flat(global_position,route[route_index]).length()<0.32:
		route_index+=1
	if route_index<route.size(): return flat(global_position,route[route_index]).normalized()
	# No route through a closed fence or wall; never teleport or phase through it.
	return Vector3.ZERO

func perceive(dt: float) -> void:
	panic=maxf(0,panic-dt)
	defend_cooldown=maxf(0,defend_cooldown-dt)
	help_cooldown=maxf(0,help_cooldown-dt)
	escape_time=maxf(0,escape_time-dt)
	scan-=dt
	if scan>0: return
	scan=0.3
	threat=null
	var best := 12.0
	for mob in world.mobs:
		if not is_instance_valid(mob) or mob.dead: continue
		var distance: float=global_position.distance_to(mob.global_position)
		if distance<best and world.clear_shot(self,mob):
			best=distance
			threat=mob
	if is_instance_valid(threat):
		last_threat=threat.global_position
		panic=3.0

func flee_goal(preferred: Vector3) -> Vector3:
	if last_threat==Vector3.INF: return preferred
	if escape_time>0 and escape_goal!=Vector3.INF and flat(global_position,escape_goal).length()>1.0: return escape_goal
	var away := flat(last_threat,global_position).normalized()
	if away.length_squared()<0.01: away=Vector3.FORWARD
	var candidates: Array[Vector3]=[]
	if flat(last_threat,preferred).length()>flat(last_threat,global_position).length()+3.0: candidates.append(preferred)
	for angle in [0.0,0.65,-0.65,1.25,-1.25]:
		var p := global_position+away.rotated(Vector3.UP,angle)*8.0
		p.x=clampf(p.x,-world.MAP_EDGE+3,world.MAP_EDGE-3)
		p.z=clampf(p.z,-world.MAP_EDGE+3,world.MAP_EDGE-3)
		candidates.append(p)
	escape_goal=global_position
	var best := -INF
	for p in candidates:
		if world.terrain.water_depth(p.x,p.z)>0.35: continue
		var path: PackedVector3Array=world.navigation.route(global_position,p)
		if path.is_empty(): continue
		var endpoint: Vector3=path[path.size()-1]
		if flat(endpoint,p).length()>1.6: continue
		var gain := flat(last_threat,endpoint).length()-flat(last_threat,global_position).length()
		if gain<2.0: continue
		var score := gain-float(path.size())*0.12
		if score>best:
			best=score
			escape_goal=endpoint
	escape_time=1.5
	return escape_goal

func defend(dt: float) -> bool:
	if not is_instance_valid(threat) or threat.dead or defend_cooldown>0: return false
	if global_position.distance_to(threat.global_position)>1.65 or not world.clear_shot(self,threat): return false
	face(flat(global_position,threat.global_position),dt)
	play_anim("Punch",true)
	defend_cooldown=1.15
	# NPC kills never grant the player XP, loot credit or a legendary weapon.
	threat.hit(12,"resident:"+str(get_meta("resident_id")))
	return true

func move_to(goal: Vector3, dt: float, running: bool=false, hold: bool=false) -> void:
	var direction := Vector3.ZERO if hold else direction_to(goal,dt)
	var speed: float = (3.35 if running else 2.1)*world.terrain.movement_factor(global_position,0.9)
	if direction.length_squared()>0.01:
		face(direction,dt)
		if defend_cooldown<0.75: play_anim("Run" if running else "Walk")
	elif defend_cooldown<0.75: play_anim("Idle")
	velocity.x=move_toward(velocity.x,direction.x*speed,dt*18.0)
	velocity.z=move_toward(velocity.z,direction.z*speed,dt*18.0)
	velocity.y=0.0 if is_on_floor() else velocity.y-18.0*dt
	var before := global_position
	move_and_slide()
	if direction.length_squared()>0.01 and flat(before,global_position).length()<speed*dt*0.2:
		stuck+=dt
		if stuck>0.4:
			repath=0.0
			escape_time=0.0
			stuck=0.0
	else: stuck=0.0
