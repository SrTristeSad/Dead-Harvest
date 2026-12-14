extends RefCounted
## Cheap, visual-only approximation of moving sunlight caustics.
## All submerged materials receive the same world-space field.
const TERRAIN = preload("res://game/terrain.gd")

static func sample(sun_energy: float,sun_direction: Vector3,weather: Dictionary,quality: int) -> Dictionary:
	var q: int=clampi(quality,0,2)
	var cloud: float=clampf(float(weather.get("cloud",0.0)),0.0,1.0)
	var rain: float=clampf(float(weather.get("rain",0.0)),0.0,1.0)
	var daylight: float=smoothstep(0.0,0.80,sun_energy)
	var elevation: float=smoothstep(0.05,0.45,sun_direction.y)
	var intensity: float=0.48*daylight*elevation*(1.0-cloud*0.78)*(1.0-rain*0.65)
	if q==0: intensity=0.0
	elif q==1: intensity*=0.72
	var projection:=Vector2(sun_direction.x,sun_direction.z)/maxf(0.35,sun_direction.y)
	return {"caustic_strength":intensity,"caustic_projection":projection.limit_length(2.2),"caustic_detail":q}

static func apply(material: ShaderMaterial,state: Dictionary) -> void:
	if not is_instance_valid(material): return
	material.set_shader_parameter("water_level",TERRAIN.WATER_Y)
	for key in state:
		material.set_shader_parameter(str(key),state[key])
