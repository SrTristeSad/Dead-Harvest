extends Node3D
## A finite, persistent population distributed through the actual terrain water.
## Simulation does not depend on the optional original fish meshes.
const MAX_SLOTS := 32
const MIN_DEPTH := 0.42
const RESPAWN_SECONDS := 240.0
const CAST_RANGE := 12.0
const HOOK_RANGE := 8.0
const ROOT := "res://assets/fish/"
const RIVER_SPECIES := ["Tetra","ArmoredCatfish","Koi"]
const LAKE_SPECIES := ["Koi","Goldfish","Betta","FlowerHorn","Tetra","ArmoredCatfish"]
const LENGTHS := {"Koi":0.48,"Tetra":0.22,"ArmoredCatfish":0.38,"Goldfish":0.30,"Betta":0.22,"FlowerHorn":0.38}
const BODY_CLEARANCE := 0.26
var world
var terrain
var slots: Dictionary = {}
var visuals: Dictionary = {}
var model_paths: Array[String] = []
var named_models: Dictionary={}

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
	for node in visuals.values():
		if is_instance_valid(node): node.queue_free()
	slots.clear()
	visuals.clear()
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
		slots[id]={"anchor":anchor,"phase":rng.randf_range(0.0,TAU-0.000001),"cooldown":0.0,"species":species_for(id),"patrol":safe_patrol(anchor,id<24)}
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
		var choices: Array=named_models.keys()
		var chosen: String=str(choices[posmod(id,choices.size())])
		return {"path":named_models[chosen],"length":float(LENGTHS[chosen]),"yaw":PI,"species":chosen}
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
	var entry: Dictionary=slots[id]
	var anchor: Vector2=entry.anchor
	var phase: float=float(entry.phase)
	var radii: Vector2=entry.patrol
	var point: Vector2=patrol_point(anchor,radii,phase,id<24)
	var depth: float=terrain.water_depth(point.x,point.y)
	# Bottom-dwelling catfish stay near the bed; other freshwater fish
	# cruise at different depths with small periodic vertical movement.
	var species: String=str(entry.species)
	var fraction: float=0.74 if species=="ArmoredCatfish" else (0.34 if species=="Koi" or species=="Goldfish" else 0.48)
	var below_surface: float=clampf(depth*fraction+sin(phase*2.0+float(id))*0.07,0.16,maxf(0.16,depth-0.16))
	return Vector3(point.x,terrain.WATER_Y-below_surface,point.y)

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
	for item in players:
		var player: AnimationPlayer=item
		var clip: String=swim_clip(player.get_animation_list())
		if not clip.is_empty():
			player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
			player.play(clip)
			player.speed_scale=0.85+float(id%5)*0.075
	body.global_position=position_for(id)
	body.set_meta("fish_species",str(spec.species))
	visuals[id]=body

func step(delta: float) -> void:
	for id in slots:
		var entry: Dictionary=slots[id]
		if float(entry.cooldown)>0.0:
			entry.cooldown=maxf(0.0,float(entry.cooldown)-delta)
			if float(entry.cooldown)>0.0: continue
			if is_instance_valid(world):
				create_visual(int(id))
				if visuals.has(id) and is_instance_valid(visuals[id]): visuals[id].show()
		var before: Vector3=position_for(int(id))
		entry.phase=fposmod(float(entry.phase)+delta*(0.38+float(int(id)%5)*0.06),TAU)
		if visuals.has(id) and is_instance_valid(visuals[id]):
			var node: Node3D=visuals[id]
			var after: Vector3=position_for(int(id))
			var motion: Vector3=after-before
			node.global_position=after
			if motion.length_squared()>0.000001:
				node.rotation.y=lerp_angle(node.rotation.y,atan2(-motion.x,-motion.z),minf(1.0,delta*5.0))

func _physics_process(delta: float) -> void:
	if terrain!=null: step(delta)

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
