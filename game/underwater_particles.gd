extends Node3D
## Local visual atmosphere; bounded CPU pool and two shared MultiMeshes.
## No physics queries, gameplay RNG, breath changes or saved particle data.
const TERRAIN = preload("res://game/terrain.gd")
const SHADER = preload("res://game/underwater_particles.gdshader")
const MOTE_BUDGET := [0,32,72]
const BUBBLE_BUDGET := [0,8,18]
const RADIUS := 5.5
var terrain
var quality: int=1
var motes: Array[Dictionary]=[]
var bubbles: Array[Dictionary]=[]
var mote_batch: MultiMeshInstance3D
var bubble_batch: MultiMeshInstance3D
var rng:=RandomNumberGenerator.new()
var credit: float=0.0
var bubble_clock: float=0.0
var previous_eye: Vector3=Vector3.ZERO
var has_eye: bool=false
var epoch: int=-1

func configure(terrain_value,seed_value: int) -> void:
	terrain=terrain_value
	rng.seed=seed_value ^ 811739
	mote_batch=make_batch("SuspendedParticles",MOTE_BUDGET[2],false)
	bubble_batch=make_batch("AirBubbles",BUBBLE_BUDGET[2],true)
	reset()

func make_batch(label: String,budget: int,bubble: bool) -> MultiMeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radius=0.5
	mesh.height=1.0
	mesh.radial_segments=8 if bubble else 6
	mesh.rings=4 if bubble else 2
	var material:=ShaderMaterial.new()
	material.shader=SHADER
	material.set_shader_parameter("bubble",bubble)
	material.render_priority=1
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.mesh=mesh
	multi.instance_count=budget
	multi.visible_instance_count=0
	multi.custom_aabb=AABB(Vector3(-7,-7,-7),Vector3(14,14,14))
	var batch:=MultiMeshInstance3D.new()
	batch.name=label
	batch.multimesh=multi
	batch.material_override=material
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	return batch

func reset() -> void:
	motes.clear()
	bubbles.clear()
	credit=0.0
	bubble_clock=0.35
	has_eye=false
	visible=false
	if is_instance_valid(mote_batch): mote_batch.multimesh.visible_instance_count=0
	if is_instance_valid(bubble_batch): bubble_batch.multimesh.visible_instance_count=0

func set_quality(value: int) -> void:
	var next: int=clampi(value,0,2)
	if next==quality: return
	quality=next
	# Discard old local effects rather than leave stale entries in GPU buffers.
	reset()

func valid_point(at: Vector3,size: float) -> bool:
	if terrain==null or not at.is_finite(): return false
	var radius: float=size*0.5
	if absf(at.x)>120.0 or absf(at.z)>120.0: return false
	if at.y+radius>=TERRAIN.WATER_Y-0.015: return false
	return at.y-radius>terrain.height_at(at.x,at.z)+0.018

func new_mote(eye: Vector3) -> Dictionary:
	var at: Vector3=eye+Vector3(rng.randf_range(-RADIUS,RADIUS),rng.randf_range(-2.0,2.0),rng.randf_range(-RADIUS,RADIUS))
	var size: float=rng.randf_range(0.018,0.039)
	if at.distance_to(eye)<0.45 or at.distance_to(eye)>RADIUS or not valid_point(at,size): return {}
	var current: float=terrain.river_influence(Vector2(at.x,at.z))
	var drift:=Vector3(rng.randf_range(-0.08,0.08),rng.randf_range(-0.025,0.055),rng.randf_range(-0.06,0.06)+current*0.22)
	return {"at":at,"size":size,"velocity":drift,"life":rng.randf_range(3.0,7.0),"age":0.0,"phase":rng.randf_range(0.0,TAU)}

func new_bubble(eye: Vector3,forward: Vector3) -> Dictionary:
	var flat:=Vector3(forward.x,0.0,forward.z).normalized()
	if flat.length_squared()<0.01: flat=Vector3.FORWARD
	var side:=Vector3(-flat.z,0.0,flat.x)
	var at: Vector3=eye+flat*rng.randf_range(0.46,0.70)+side*rng.randf_range(-0.15,0.15)-Vector3.UP*rng.randf_range(0.13,0.24)
	var size: float=rng.randf_range(0.045,0.088)
	if not valid_point(at,size): return {}
	var current: float=terrain.river_influence(Vector2(at.x,at.z))
	return {"at":at,"size":size,"velocity":Vector3(0.0,rng.randf_range(0.32,0.62),current*0.15),"life":4.5,"age":0.0,"phase":rng.randf_range(0.0,TAU)}

func advance(entries: Array[Dictionary],eye: Vector3,dt: float,is_bubble: bool) -> void:
	for i in range(entries.size()-1,-1,-1):
		var item: Dictionary=entries[i]
		var age: float=float(item.age)+dt
		var phase: float=float(item.phase)+age*2.4
		var drift: Vector3=item.velocity
		if is_bubble: drift+=Vector3(sin(phase)*0.07,0.0,cos(phase)*0.045)
		var at: Vector3=item.at+drift*dt
		if age>=float(item.life) or at.distance_to(eye)>RADIUS+0.5 or not valid_point(at,float(item.size)):
			entries.remove_at(i)
			continue
		item.age=age
		item.at=at

func draw_batch(batch: MultiMeshInstance3D,entries: Array[Dictionary],eye: Vector3) -> void:
	var multi: MultiMesh=batch.multimesh
	for i in range(entries.size()):
		var item: Dictionary=entries[i]
		var at: Vector3=item.at
		var fade: float=smoothstep(0.28,0.65,at.distance_to(eye))*smoothstep(0.0,0.24,float(item.age))
		fade*=1.0-smoothstep(float(item.life)-0.45,float(item.life),float(item.age))
		var basis:=Basis.IDENTITY.scaled(Vector3.ONE*float(item.size))
		multi.set_instance_transform(i,Transform3D(basis,at-eye))
		multi.set_instance_color(i,Color(1.0,1.0,1.0,fade))
	multi.visible_instance_count=entries.size()

func step(dt: float,eye: Vector3,forward: Vector3,active: bool,pose_epoch: int,effort: float=0.0) -> void:
	if not is_instance_valid(mote_batch): return
	if quality<=0 or not active or not eye.is_finite() or terrain==null:
		if visible or has_eye: reset()
		return
	if epoch!=pose_epoch or (has_eye and previous_eye.distance_to(eye)>6.0):
		reset()
		epoch=pose_epoch
	if not valid_point(eye,0.01):
		reset()
		return
	has_eye=true
	previous_eye=eye
	global_position=eye
	visible=true
	dt=clampf(dt,0.0,0.10)
	advance(motes,eye,dt,false)
	advance(bubbles,eye,dt,true)
	credit=minf(16.0,credit+dt*float(MOTE_BUDGET[quality])*2.2)
	var attempts: int=mini(floori(credit),MOTE_BUDGET[quality]-motes.size())
	credit-=float(attempts)
	for i in range(attempts):
		var item: Dictionary=new_mote(eye)
		if not item.is_empty(): motes.append(item)
	bubble_clock-=dt
	if bubble_clock<=0.0:
		bubble_clock=lerpf(1.8,0.85,clampf(effort,0.0,1.0))+rng.randf_range(0.0,0.35)
		for i in range(mini(3,BUBBLE_BUDGET[quality]-bubbles.size())):
			var item: Dictionary=new_bubble(eye,forward)
			if not item.is_empty(): bubbles.append(item)
	draw_batch(mote_batch,motes,eye)
	draw_batch(bubble_batch,bubbles,eye)
