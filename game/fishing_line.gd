extends Node3D
## Local presentation driven exclusively by the existing fishing timers.
## Two shared meshes (line and float pieces), no collision or catch logic.
const MOTION = preload("res://game/fishing_motion.gd")
const SEGMENTS := 12
const LEADER_SEGMENTS := 4
const MAX_SEGMENTS := SEGMENTS+LEADER_SEGMENTS
const RELEASE := 0.30
const LINE_RADIUS := 0.009
var line: MultiMeshInstance3D
var bobber: Node3D
# Keep the actual CPU transforms passed to the renderer. The headless
# dummy rendering server does not guarantee MultiMesh readback.
var segment_transforms: Array[Transform3D]=[]
var fish_position: Vector3=Vector3.INF

static func sample(tip: Vector3,cast_at: Vector3,cast_left: float,waiting: float,bite: float,reel_left: float,phase: float,fish_at: Vector3=Vector3.INF,strength: float=1.0,tempo: float=1.0) -> Dictionary:
	if not tip.is_finite() or not cast_at.is_finite(): return {}
	if maxf(maxf(cast_left,waiting),maxf(bite,reel_left))<=0.0: return {}
	var target: Vector3=cast_at
	target.y+=0.012*sin(phase*1.8)
	var fish: Vector3=Vector3.INF
	var slack: float=0.18
	var tilt: float=0.07*sin(phase*1.5)
	if cast_left>0.0:
		var progress: float=1.0-clampf(cast_left/MOTION.CAST_TIME,0.0,1.0)
		if progress<RELEASE: return {}
		var t: float=clampf((progress-RELEASE)/(1.0-RELEASE),0.0,1.0)
		var arc: float=minf(1.25,tip.distance_to(cast_at)*0.18)
		target=tip.lerp(cast_at,t)+Vector3.UP*sin(PI*t)*arc
		slack=0.065*sin(PI*t)
		tilt=0.45*sin(PI*t)
	elif reel_left>0.0:
		var t: float=1.0-clampf(reel_left/MOTION.REEL_TIME,0.0,1.0)
		target=cast_at.lerp(tip,t)+Vector3.UP*0.24*sin(PI*t)
		slack=0.065*(1.0-t)
		tilt=0.25*sin(PI*t)
		if fish_at.is_finite():
			# Lift the actual catch along an arc. The float and hook converge
			# at the tip as the existing reel timer finishes.
			fish=fish_at.lerp(tip,t)+Vector3.UP*0.52*sin(PI*t)
	elif bite>0.0:
		var tug: float=0.5+0.5*sin(phase*5.0*tempo)
		target.y-=0.04+0.12*tug*strength
		slack=0.025
		tilt=0.35*sin(phase*5.0*tempo)*strength
		if fish_at.is_finite():
			fish=fish_at
			var pull:=Vector2(fish.x-target.x,fish.z-target.z).limit_length(0.24)*tug*strength
			target+=Vector3(pull.x,0.0,pull.y)
	return {"bobber":target,"slack":minf(slack,tip.distance_to(target)*0.16),"tilt":tilt,"fish":fish}

static func line_point(tip: Vector3,end: Vector3,t: float,slack: float) -> Vector3:
	return tip.lerp(end,t)-Vector3.UP*sin(PI*t)*slack

func _ready() -> void:
	var segment:=CylinderMesh.new()
	segment.top_radius=LINE_RADIUS
	segment.bottom_radius=LINE_RADIUS
	segment.height=1.0
	segment.radial_segments=5
	segment.rings=1
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("989e88")
	material.roughness=0.72
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=segment
	multi.instance_count=MAX_SEGMENTS
	multi.visible_instance_count=0
	multi.custom_aabb=AABB(Vector3(-20,-20,-20),Vector3(40,40,40))
	line=MultiMeshInstance3D.new()
	line.name="FishingLineSegments"
	line.multimesh=multi
	line.material_override=material
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	bobber=Node3D.new()
	bobber.name="FishingFloat"
	add_child(bobber)
	make_float_piece(Vector3(0,-0.035,0),Vector3(0.115,0.125,0.115),Color("e1dbbd"))
	make_float_piece(Vector3(0,0.031,0),Vector3(0.119,0.099,0.119),Color("d63e2b"))
	var stem:=CylinderMesh.new()
	stem.top_radius=0.010
	stem.bottom_radius=0.012
	stem.height=0.11
	stem.radial_segments=6
	make_piece(stem,Vector3(0,0.105,0),Vector3.ONE,Color("f7d26c"))
	clear()

func make_float_piece(at: Vector3,size: Vector3,tint: Color) -> void:
	var mesh:=SphereMesh.new()
	mesh.radius=0.5
	mesh.height=1.0
	mesh.radial_segments=10
	mesh.rings=4
	make_piece(mesh,at,size,tint)

func make_piece(mesh: Mesh,at: Vector3,size: Vector3,tint: Color) -> void:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=tint
	material.roughness=0.78
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bobber.add_child(node)
	node.position=at
	node.scale=size

func clear() -> void:
	hide()
	if is_instance_valid(line): line.multimesh.visible_instance_count=0
	segment_transforms.clear()
	fish_position=Vector3.INF

static func segment_transform(a: Vector3,b: Vector3) -> Transform3D:
	var axis: Vector3=b-a
	var length_value: float=axis.length()
	var basis:=Basis.IDENTITY
	if length_value>0.00001:
		basis=Basis(Quaternion(Vector3.UP,axis/length_value))
	basis=basis*Basis.from_scale(Vector3(1.0,maxf(length_value,0.00001),1.0))
	return Transform3D(basis,(a+b)*0.5)

func put_span(start: Vector3,end: Vector3,count: int,slack: float) -> void:
	for i in range(count):
		var a: Vector3=line_point(start,end,float(i)/float(count),slack)
		var b: Vector3=line_point(start,end,float(i+1)/float(count),slack)
		var tr: Transform3D=segment_transform(a,b)
		line.multimesh.set_instance_transform(segment_transforms.size(),tr)
		segment_transforms.append(tr)

func update_line(tip: Vector3,cast_at: Vector3,cast_left: float,waiting: float,bite: float,reel_left: float,phase: float,fish_at: Vector3=Vector3.INF,strength: float=1.0,tempo: float=1.0) -> void:
	var state: Dictionary=sample(tip,cast_at,cast_left,waiting,bite,reel_left,phase,fish_at,strength,tempo)
	if state.is_empty() or not is_instance_valid(line):
		clear()
		return
	global_position=tip
	var target: Vector3=state.bobber-tip
	bobber.position=target
	bobber.rotation=Vector3(float(state.tilt),0.0,float(state.tilt)*0.42)
	segment_transforms.clear()
	put_span(Vector3.ZERO,target,SEGMENTS,float(state.slack))
	fish_position=state.fish
	if fish_position.is_finite():
		put_span(target,fish_position-tip,LEADER_SEGMENTS,0.0)
	line.multimesh.visible_instance_count=segment_transforms.size()
	show()
