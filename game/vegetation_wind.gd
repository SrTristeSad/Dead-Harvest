extends RefCounted
## Presentation-only wind. No RNG or physics state is modified.
static func sample(seed_value: int,elapsed: float,weather: Dictionary) -> Dictionary:
	var phase: float=float(posmod(seed_value,360))*PI/180.0
	var t: float=maxf(0.0,elapsed)
	var angle: float=phase+0.35*sin(t*0.013+phase)+0.18*sin(t*0.027)
	var cloud: float=clampf(float(weather.get("cloud",0.0)),0.0,1.0)
	var rain: float=clampf(float(weather.get("rain",0.0)),0.0,1.0)
	var breeze: float=0.23+0.09*sin(t*0.047+phase)
	var strength: float=clampf(breeze+cloud*0.19+rain*0.65,0.12,1.0)
	return {"direction":Vector2(cos(angle),sin(angle)),"strength":strength}

static func apply(material: ShaderMaterial,state: Dictionary,quality: int) -> void:
	if not is_instance_valid(material): return
	material.set_shader_parameter("wind_enabled",quality>0)
	material.set_shader_parameter("wind_direction",state.direction)
	material.set_shader_parameter("wind_strength",float(state.strength)*(0.80 if quality==1 else 1.0))
