extends RefCounted
## Small local presentation-only trail. No vegetation instances are mutated.
const RECOVERY := 2.2
const SPACING := 0.60
const MAX_TRAIL := 3
const TELEPORT_DISTANCE := 8.0
var trail: Array[Vector4]=[]
var current: Vector4=Vector4.ZERO
var last: Vector3=Vector3.ZERO
var has_last: bool=false
var epoch: int=-1

func reset() -> void:
	trail.clear()
	current=Vector4.ZERO
	has_last=false

func step(dt: float,feet: Vector3,active: bool,pose_epoch: int) -> void:
	if epoch!=pose_epoch:
		reset()
		epoch=pose_epoch
	if not active or not feet.is_finite():
		current=Vector4.ZERO
		has_last=false
	else:
		if has_last and feet.distance_to(last)>TELEPORT_DISTANCE:
			reset()
		if not has_last:
			last=feet
			has_last=true
		elif feet.distance_to(last)>=SPACING:
			trail.push_front(Vector4(last.x,last.y,last.z,1.0))
			if trail.size()>MAX_TRAIL: trail.resize(MAX_TRAIL)
			last=feet
		current=Vector4(feet.x,feet.y,feet.z,1.0)
	for i in range(trail.size()-1,-1,-1):
		var stamp: Vector4=trail[i]
		stamp.w=maxf(0.0,stamp.w-maxf(dt,0.0)/RECOVERY)
		if stamp.w<=0.0: trail.remove_at(i)
		else: trail[i]=stamp

func apply(material: ShaderMaterial,quality: int) -> void:
	if not is_instance_valid(material): return
	var strength: float=0.0 if quality<=0 else (0.75 if quality==1 else 1.0)
	material.set_shader_parameter("contact_strength",strength)
	material.set_shader_parameter("contact_now",current)
	for i in range(MAX_TRAIL):
		material.set_shader_parameter("contact_trail_%d" % i,trail[i] if i<trail.size() else Vector4.ZERO)
