extends Node3D
## A finite, persistent population distributed through the actual terrain water.
## Simulation does not depend on the optional original fish meshes.
const MAX_SLOTS := 32
const MIN_DEPTH := 0.42
const RESPAWN_SECONDS := 240.0
const CAST_RANGE := 12.0
const HOOK_RANGE := 8.0
const ROOT := "res://assets/fish/"
const FISH_BAIT = preload("res://game/fishing_bait.gd")
const RIVER_SPECIES := ["Tetra","ArmoredCatfish","Koi"]
const LAKE_SPECIES := ["Koi","Goldfish","Betta","FlowerHorn","Tetra","ArmoredCatfish"]
const LENGTHS := {"Koi":0.48,"Tetra":0.22,"ArmoredCatfish":0.38,"Goldfish":0.30,"Betta":0.22,"FlowerHorn":0.38}
const BODY_CLEARANCE := 0.26
const SCHOOL_OFFSET := -0.60
const ALERT_HOLD := 2.4
const ALERT_MULTIPLIER := 2.45
const ALERT_ACCELERATION := 2.8
var world
var terrain
var slots: Dictionary = {}
var visuals: Dictionary = {}
var model_paths: Array[String] = []
var named_models: Dictionary={}
# Driver routes are deterministic; alarm and velocity are transient.
var schools: Dictionary={}
var startled: Dictionary={}
var phase_rates: Dictionary={}
var displayed_fish: int=-1

static func valid_record(data: Variant) -> bool:
	if not data is Dictionary or data.get("version")!=1 or not data.get("slots") is Array: return false
	if data.slots.size()>MAX_SLOTS: return false
	var ids: Dictionary={}
	for row in data.slots:
		if not row is Array or row.size()!=3: return false
		if not row[0] is int or row[0]<0 or row[0]>=MAX_SLOTS or ids.has(row[0]): return false
		for i in [1,2]:
			if not (row[i] is float or row[i] is int) or not is_finite(float(row[i])): return false
		if float(row[1])<0.0 or float(row[1])>RESPAWN_SECONDS or float(row[2])<0.0 or float(row[2])>=TAU: return false
		ids[row[0]]=true
	return true

func initialize(terrain_value,seed_value: int,saved: Dictionary={}) -> void:
	terrain=terrain_value
	clear_fishing_visual()
	for node in visuals.values():
		if is_instance_valid(node): node.queue_free()
	slots.clear()
	visuals.clear()
	schools.clear()
	startled.clear()
	phase_rates.clear()
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value ^ 908127
	# River slots use different reaches; lake slots stay within casting distance of banks.
	for id in range(MAX_SLOTS):
		var anchor: Vector2
		if id<24:
			var z: float=-108.0+float(id)*216.0/23.0
			anchor=Vector2(terrain.river_x(z)+rng.randf_range(-1.0,1.0),z)
		else:
			var angle: float=float(id-24)*TAU/8.0
			anchor=terrain.lake_center+Vector2(cos(angle),sin(angle))*terrain.lake_radius*0.66
			if terrain.water_depth(anchor.x,anchor.y)<MIN_DEPTH:
				anchor=anchor.lerp(terrain.lake_center,0.25)
		if terrain.water_depth(anchor.x,anchor.y)<MIN_DEPTH: continue
		slots[id]={"anchor":anchor,"phase":rng.randf_range(0.0,TAU-0.000001),"cooldown":0.0,"species":species_for(id),"patrol":safe_patrol(anchor,id<24),"driver":id,"school_offset":0.0}
	configure_schools()
	if valid_record(saved):
		for row in saved.slots:
			if slots.has(int(row[0])):
				slots[int(row[0])].cooldown=float(row[1])
				slots[int(row[0])].phase=float(row[2])
	if is_instance_valid(world):
		find_models()
		for id in slots:
			if alive(int(id)): create_visual(int(id))

static func species_for(id: int) -> String:
	var choices: Array=RIVER_SPECIES if id<24 else LAKE_SPECIES
	return str(choices[posmod(id if id<24 else id-24,choices.size())])

func configure_schools() -> void:
	# Pair existing river tetra slots. Keep every other anchor untouched.
	# The driver remains a route reference even when that fish is caught.
	for follower in [3,9,15,21]:
		var leader: int=int(follower)-3
		if not slots.has(leader) or not slots.has(follower): continue
		var route: Dictionary=slots[leader]
		var radii: Vector2=route.patrol
		if radii.x<0.45 or radii.y<1.0: continue
		var valid: bool=true
		for i in range(32):
			var phase: float=TAU*float(i)/32.0
			var a: Vector2=patrol_point(route.anchor,radii,phase,true)
			var b: Vector2=patrol_point(route.anchor,radii,phase+SCHOOL_OFFSET,true)
			var separation: float=a.distance_to(b)
			if separation<0.25 or separation>1.85 or not wet_footprint(b):
				valid=false
				break
		if not valid: continue
		slots[follower].driver=leader
		slots[follower].school_offset=SCHOOL_OFFSET
	for id in slots:
		var driver: int=int(slots[id].driver)
		if not schools.has(driver):
			schools[driver]=[]
			phase_rates[driver]=base_rate(driver)
		schools[driver].append(int(id))

static func base_rate(id: int) -> float:
	return 0.38+float(id%5)*0.06

func find_models() -> void:
	model_paths.clear()
	named_models.clear()
	# Prefer the exact freshwater models from the original CC0 pack.
	for species in LENGTHS:
		for ext in ["fbx","glb","gltf"]:
			var path: String=ROOT+str(species)+"."+ext
			if ResourceLoader.exists(path):
				named_models[species]=path
				break
	# Older optional numbered meshes remain supported.
	for i in range(1,9):
		for ext in ["glb","gltf","fbx"]:
			var path: String=ROOT+"Fish_%02d." % i+ext
			if ResourceLoader.exists(path):
				model_paths.append(path)
				break

func visual_spec(id: int) -> Dictionary:
	var species: String=species_for(id)
	if named_models.has(species):
		return {"path":named_models[species],"length":float(LENGTHS[species]),"yaw":PI,"species":species}
	if not named_models.is_empty():
		# Never depict a different named species when its own model is missing.
		return {}
	if not model_paths.is_empty():
		return {"path":model_paths[posmod(id,model_paths.size())],"length":0.48,"yaw":0.0,"species":species}
	return {}

static func swim_clip(clips: PackedStringArray) -> String:
	var fallback: String=""
	for clip in clips:
		var lower: String=clip.to_lower()
		if not lower.contains("swim"): continue
		if lower.contains("normal"): return clip
		if not lower.contains("impulse") and not lower.contains("fast"): fallback=clip
	return fallback

static func fast_swim_clip(clips: PackedStringArray) -> String:
	for clip in clips:
		var lower: String=clip.to_lower()
		if lower.contains("swim") and lower.contains("fast"): return clip
	return ""

func update_swim_animation(body: Node3D,id: int,tempo: float,fast: bool) -> void:
	for animator in body.get_meta("swim_animators",[]):
		if not is_instance_valid(animator): continue
		var normal: String=swim_clip(animator.get_animation_list())
		var quick: String=fast_swim_clip(animator.get_animation_list()) if fast else ""
		var chosen: String=quick if not quick.is_empty() else normal
		if not chosen.is_empty() and animator.current_animation!=chosen:
			animator.get_animation(chosen).loop_mode=Animation.LOOP_LINEAR
			animator.play(chosen,0.15)
		animator.speed_scale=(0.85+float(id%5)*0.075)*tempo
	body.set_meta("swim_fast",fast)

func safe_patrol(anchor: Vector2,river: bool) -> Vector2:
	var requested:=Vector2(0.75,2.35) if river else Vector2(1.55,1.85)
	# The entire local route must remain in water. Shrink rather than jump
	# back to the anchor when an individual sample reaches a bank.
	for factor in [1.0,0.75,0.50,0.25,0.10]:
		var radii: Vector2=requested*float(factor)
		var clear: bool=true
		for i in range(32):
			var phase: float=TAU*float(i)/32.0
			var point: Vector2=patrol_point(anchor,radii,phase,river)
			if not wet_footprint(point):
				clear=false
				break
		if clear: return radii
	return Vector2.ZERO

func patrol_point(anchor: Vector2,radii: Vector2,phase: float,river: bool) -> Vector2:
	var point: Vector2=anchor+Vector2(cos(phase)*radii.x,sin(phase)*radii.y)
	if river: point.x+=terrain.river_x(point.y)-terrain.river_x(anchor.y)
	return point

func wet_footprint(point: Vector2) -> bool:
	if terrain.water_depth(point.x,point.y)<MIN_DEPTH: return false
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var sample: Vector2=point+offset*BODY_CLEARANCE
		if terrain.water_depth(sample.x,sample.y)<0.30: return false
	return true

func alive(id: int) -> bool:
	return slots.has(id) and float(slots[id].cooldown)<=0.0

func record() -> Dictionary:
	var rows: Array=[]
	for id in slots:
		rows.append([int(id),float(slots[id].cooldown),float(slots[id].phase)])
	return {"version":1,"slots":rows}

func position_for(id: int) -> Vector3:
	if not slots.has(id): return Vector3.INF
	var driver: int=int(slots[id].driver)
	return route_position(id,float(slots[driver].phase))

func route_position(id: int,driver_phase: float) -> Vector3:
	var entry: Dictionary=slots[id]
	var driver: int=int(entry.driver)
	var route: Dictionary=slots[driver]
	var anchor: Vector2=route.anchor
	var phase: float=driver_phase+float(entry.school_offset)
	var radii: Vector2=route.patrol
	var point: Vector2=patrol_point(anchor,radii,phase,driver<24)
	var depth: float=terrain.water_depth(point.x,point.y)
	# Bottom-dwelling catfish stay near the bed; other freshwater fish
	# cruise at different depths with small periodic vertical movement.
	var species: String=str(entry.species)
	var fraction: float=0.74 if species=="ArmoredCatfish" else (0.34 if species=="Koi" or species=="Goldfish" else 0.48)
	var below_surface: float=clampf(depth*fraction+sin(phase*2.0+float(id))*0.07,0.16,maxf(0.16,depth-0.16))
	return Vector3(point.x,terrain.WATER_Y-below_surface,point.y)

func species_at(id: int) -> String:
	return str(slots[id].species) if slots.has(id) else ""

func nearest_fish(at: Vector3,radius: float=HOOK_RANGE) -> int:
	var best: float=radius
	var selected: int=-1
	for id in slots:
		if not alive(int(id)): continue
		var p: Vector3=position_for(int(id))
		var distance: float=Vector2(p.x-at.x,p.z-at.z).length()
		if distance<=best:
			selected=int(id)
			best=distance
	return selected

func bait_target(at: Vector3,bait_kind: String,radius: float=HOOK_RANGE) -> int:
	if not at.is_finite(): return -1
	if bait_kind.is_empty(): return nearest_fish(at,radius)
	var best: float=INF
	var selected: int=-1
	for id in slots:
		if not alive(int(id)): continue
		var p: Vector3=position_for(int(id))
		var distance: float=Vector2(p.x-at.x,p.z-at.z).length()
		if distance>radius: continue
		var score: float=FISH_BAIT.preference_score(bait_kind,species_at(int(id)),distance)
		if score<best:
			best=score
			selected=int(id)
	return selected

func catchable(id: int,at: Vector3) -> bool:
	if not alive(id): return false
	var p: Vector3=position_for(id)
	return Vector2(p.x-at.x,p.z-at.z).length()<=HOOK_RANGE+2.4

func catch_fish(id: int,at: Vector3) -> bool:
	if not catchable(id,at): return false
	slots[id].cooldown=RESPAWN_SECONDS
	if visuals.has(id) and is_instance_valid(visuals[id]): visuals[id].hide()
	return true

func create_visual(id: int) -> void:
	if not alive(id) or visuals.has(id): return
	var spec: Dictionary=visual_spec(id)
	if spec.is_empty(): return
	var body:=Node3D.new()
	add_child(body)
	var art: Node3D=world.model(body,str(spec.path),Vector3.ZERO,0.22,float(spec.length))
	if not is_instance_valid(art):
		body.queue_free()
		return
	var dimensions: Vector3=art.get_meta("model_size",Vector3(0.48,0.22,0.2))
	art.position.y=-dimensions.y*0.5
	art.rotation.y=float(spec.yaw)
	var players: Array=art.find_children("*","AnimationPlayer",true,false)
	var animators: Array[AnimationPlayer]=[]
	for item in players:
		var player: AnimationPlayer=item
		var clip: String=swim_clip(player.get_animation_list())
		if not clip.is_empty():
			player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
			player.play(clip)
			player.speed_scale=0.85+float(id%5)*0.075
			animators.append(player)
	body.set_meta("swim_animators",animators)
	body.set_meta("swim_fast",false)
	body.global_position=position_for(id)
	body.set_meta("fish_species",str(spec.species))
	visuals[id]=body

func clear_fishing_visual() -> void:
	var id: int=displayed_fish
	displayed_fish=-1
	if not visuals.has(id) or not is_instance_valid(visuals[id]): return
	var body: Node3D=visuals[id]
	body.rotation.x=0.0
	body.rotation.z=0.0
	if alive(id):
		body.global_position=position_for(id)
		body.show()
	else: body.hide()
	update_swim_animation(body,id,1.0,false)

func show_fishing_visual(id: int,at: Vector3,phase: float,reeling: bool,strength: float=1.0,tempo: float=1.0) -> void:
	if not at.is_finite() or not slots.has(id) or alive(id)==reeling or not visuals.has(id) or not is_instance_valid(visuals[id]):
		clear_fishing_visual()
		return
	if displayed_fish!=id:
		clear_fishing_visual()
		displayed_fish=id
	var body: Node3D=visuals[id]
	body.global_position=at
	body.rotation.x=sin(phase*9.0*tempo)*(0.46 if reeling else 0.28)*strength
	body.rotation.z=sin(phase*12.0*tempo)*(0.58 if reeling else 0.34)*strength
	body.show()
	update_swim_animation(body,id,1.7*tempo,true)

func escape_score(driver: int,phase: float,threat: Vector3) -> float:
	var nearest: float=INF
	for member in schools[driver]:
		if not alive(int(member)): continue
		var at: Vector3=route_position(int(member),phase)
		nearest=minf(nearest,Vector2(at.x-threat.x,at.z-threat.z).length())
	return nearest

func update_alarm(driver: int,threat: Vector3,effort: float,delta: float) -> float:
	var alert: Dictionary=startled.get(driver,{})
	var remaining: float=maxf(0.0,float(alert.get("left",0.0))-delta)
	var direction: float=float(alert.get("direction",1.0))
	var radius: float=lerpf(1.7,3.6,clampf(effort,0.0,1.0))
	var close: bool=false
	if threat.is_finite():
		for member in schools[driver]:
			if not alive(int(member)): continue
			var at: Vector3=position_for(int(member))
			if absf(at.y-threat.y)>1.45: continue
			if Vector2(at.x-threat.x,at.z-threat.z).length()<=radius:
				close=true
				break
	if close:
		var phase: float=float(slots[driver].phase)
		var ahead: float=escape_score(driver,phase+0.55,threat)
		var behind: float=escape_score(driver,phase-0.55,threat)
		# Hysteresis prevents direction chatter when both sides are similar.
		if remaining<=0.0 or absf(ahead-behind)>0.25:
			direction=1.0 if ahead>=behind else -1.0
		remaining=ALERT_HOLD
	var target: float=base_rate(driver)
	if remaining>0.0:
		startled[driver]={"left":remaining,"direction":direction}
		target*=direction*lerpf(1.0,ALERT_MULTIPLIER,smoothstep(0.0,0.75,remaining))
	else: startled.erase(driver)
	var rate: float=move_toward(float(phase_rates[driver]),target,delta*ALERT_ACCELERATION)
	phase_rates[driver]=rate
	return rate

func step(delta: float,threat: Vector3=Vector3.INF,effort: float=0.0) -> void:
	delta=maxf(0.0,delta)
	var previous: Dictionary={}
	var revived: Array[int]=[]
	for id in slots:
		var entry: Dictionary=slots[id]
		if visuals.has(id) and is_instance_valid(visuals[id]) and alive(int(id)):
			previous[id]=position_for(int(id))
		if float(entry.cooldown)>0.0:
			entry.cooldown=maxf(0.0,float(entry.cooldown)-delta)
			if float(entry.cooldown)<=0.0: revived.append(int(id))
	# Advance each route once. A caught leader cannot stop a living school.
	for driver in schools:
		var living: bool=false
		for member in schools[driver]:
			if alive(int(member)):
				living=true
				break
		if not living:
			startled.erase(driver)
			phase_rates[driver]=base_rate(int(driver))
			continue
		var rate: float=update_alarm(int(driver),threat,effort,delta)
		var phase: float=fposmod(float(slots[driver].phase)+delta*rate,TAU)
		slots[driver].phase=phase
		for member in schools[driver]:
			if member!=driver:
				slots[member].phase=fposmod(phase+float(slots[member].school_offset),TAU)
	for id in revived:
		if is_instance_valid(world):
			create_visual(id)
			if visuals.has(id) and is_instance_valid(visuals[id]): visuals[id].show()
	for id in visuals:
		if not alive(int(id)) or not is_instance_valid(visuals[id]) or int(id)==displayed_fish: continue
		var node: Node3D=visuals[id]
		var after: Vector3=position_for(int(id))
		var before: Vector3=previous.get(id,after)
		var motion: Vector3=after-before
		node.global_position=after
		if motion.length_squared()>0.000001:
			node.rotation.y=lerp_angle(node.rotation.y,atan2(-motion.x,-motion.z),minf(1.0,delta*5.0))
		var driver: int=int(slots[id].driver)
		var tempo: float=clampf(absf(float(phase_rates[driver]))/base_rate(driver),0.65,1.85)
		update_swim_animation(node,int(id),tempo,startled.has(driver))

func _physics_process(delta: float) -> void:
	if terrain==null: return
	var threat: Vector3=Vector3.INF
	var effort: float=0.0
	if is_instance_valid(world) and is_instance_valid(world.player) and not world.rules.living("local").is_empty():
		var player=world.player
		var feet: Vector3=player.global_position-Vector3.UP*0.9
		# A person standing on the dry bank does not scare fish or block fishing.
		if not is_instance_valid(player.car) and feet.y<terrain.WATER_Y-0.04 and terrain.water_depth(feet.x,feet.z)>0.15:
			threat=player.global_position-Vector3.UP*0.45
			effort=clampf(player.velocity.length()/3.0,0.0,1.0)
	step(delta,threat,effort)

func cast_point() -> Vector3:
	if not is_instance_valid(world) or not is_instance_valid(world.player): return Vector3.INF
	var player=world.player
	if player.swimming or player.aquatic.underwater or is_instance_valid(player.car): return Vector3.INF
	var origin: Vector3=player.camera.global_position
	if origin.y<terrain.WATER_Y or origin.y>terrain.WATER_Y+3.5: return Vector3.INF
	var forward: Vector3=-player.camera.global_transform.basis.z
	forward.y=0.0
	if forward.length_squared()<0.001: return Vector3.INF
	forward=forward.normalized()
	# Try the aimed direction first, then a small cone; never cast through a wall.
	for angle in [0.0,-0.25,0.25,-0.5,0.5]:
		var direction: Vector3=forward.rotated(Vector3.UP,float(angle))
		for distance in [6.0,4.0,8.0,3.0,10.0,12.0]:
			var point: Vector3=origin+direction*float(distance)
			point.y=terrain.WATER_Y+0.05
			if terrain.water_depth(point.x,point.z)<MIN_DEPTH: continue
			var query:=PhysicsRayQueryParameters3D.create(origin,point,1|4|8,[player.get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return point
	return Vector3.INF
