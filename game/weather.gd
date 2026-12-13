extends RefCounted
## Cosmetic weather derived from match seed and synchronized match time.
const SLOT_SECONDS := 90.0
const TRANSITION_SECONDS := 12.0
const CLEAR := 0
const CLOUDY := 1
const RAIN := 2
const FOG := 3
const NAMES := ["LIMPO", "NUBLADO", "CHUVA", "NEBLINA"]
# cloud cover, rain intensity, fog density
const STATES := [Vector3(0,0,0), Vector3(0.70,0,0.003), Vector3(0.90,1,0.007), Vector3(0.45,0,0.015)]

static func kind_for(seed_value: int, slot: int) -> int:
	if slot<=0: return CLEAR
	# Alternate a clear interval with a weather event. No mutable RNG shared with gameplay.
	if slot%2==0: return CLEAR
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ (slot*1000003) ^ 290019
	return rng.randi_range(CLOUDY,FOG)

static func sample(seed_value: int, elapsed: float) -> Dictionary:
	var time := maxf(0.0,elapsed)
	var slot := floori(time/SLOT_SECONDS)
	var current := kind_for(seed_value,slot)
	var previous := kind_for(seed_value,slot-1)
	var w := smoothstep(0.0,TRANSITION_SECONDS,fmod(time,SLOT_SECONDS))
	var a: Vector3=STATES[previous]
	var b: Vector3=STATES[current]
	var value := a.lerp(b,w)
	return {"kind":current,"label":NAMES[previous if w<0.5 else current],"cloud":value.x,"rain":value.y,"fog":value.z}

static func make_rain(parent: Node3D) -> CPUParticles3D:
	var rain := CPUParticles3D.new()
	rain.name="LocalRain"
	rain.emitting=false
	rain.amount=420
	rain.lifetime=1.25
	rain.fixed_fps=30
	rain.local_coords=false
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(11,1,11)
	rain.direction=Vector3(0.12,-1,0.05).normalized()
	rain.spread=2.0
	rain.gravity=Vector3.ZERO
	rain.initial_velocity_min=14.0
	rain.initial_velocity_max=17.0
	var drop := BoxMesh.new()
	drop.size=Vector3(0.018,0.34,0.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(0.68,0.78,0.88,0.47)
	rain.material_override=mat
	rain.mesh=drop
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rain)
	return rain
