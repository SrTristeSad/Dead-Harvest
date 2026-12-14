extends Node3D
## A finite, persistent population distributed through the actual terrain water.
## Simulation does not depend on the optional original fish meshes.
const MAX_SLOTS := 32
const MIN_DEPTH := 0.42
const RESPAWN_SECONDS := 240.0
const CAST_RANGE := 12.0
const HOOK_RANGE := 8.0
const ROOT := "res://assets/fish/"
var world
var terrain
var slots: Dictionary = {}
var visuals: Dictionary = {}
var model_paths: Array[String] = []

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
		slots[id]={"anchor":anchor,"phase":rng.randf_range(0.0,TAU-0.000001),"cooldown":0.0}
	if valid_record(saved):
		for row in saved.slots:
			if slots.has(int(row[0])):
				slots[int(row[0])].cooldown=float(row[1])
				slots[int(row[0])].phase=float(row[2])
	if is_instance_valid(world):
		find_models()
		for id in slots:
			if alive(int(id)): create_visual(int(id))

func find_models() -> void:
	model_paths.clear()
	# Explicit fish-only filenames. Never instantiate props or fishing equipment.
	for i in range(1,9):
		for ext in ["glb","gltf","fbx"]:
			var path: String=ROOT+"Fish_%02d." % i+ext
			if ResourceLoader.exists(path):
				model_paths.append(path)
				break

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
	var point: Vector2=anchor+Vector2(cos(phase),sin(phase))*1.2
	if terrain.water_depth(point.x,point.y)<MIN_DEPTH: point=anchor
	var depth: float=terrain.water_depth(point.x,point.y)
	var below_surface: float=clampf(depth*0.48,0.22,0.85)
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
	if model_paths.is_empty() or not alive(id) or visuals.has(id): return
	var body:=Node3D.new()
	add_child(body)
	var art: Node3D=world.model(body,model_paths[id%model_paths.size()],Vector3.ZERO,0.22,0.48)
	if not is_instance_valid(art):
		body.queue_free()
		return
	var dimensions: Vector3=art.get_meta("model_size",Vector3(0.48,0.22,0.2))
	art.position.y=-dimensions.y*0.5
	var players: Array=art.find_children("*","AnimationPlayer",true,false)
	for item in players:
		var player: AnimationPlayer=item
		for clip in player.get_animation_list():
			if "swim" in str(clip).to_lower():
				player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
				player.play(clip)
				break
	body.global_position=position_for(id)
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
