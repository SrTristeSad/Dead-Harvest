extends RefCounted
## Shared material settings only. No water level, collision or movement changes.
const WIND = preload("res://game/vegetation_wind.gd")

static func sample(seed_value: int,elapsed: float,weather: Dictionary,sun_energy: float,sky: Color,quality: int) -> Dictionary:
	var wind: Dictionary=WIND.sample(seed_value,elapsed,weather)
	return {
		"wind_direction":wind.direction,
		"wind_strength":float(wind.strength),
		"rain_strength":clampf(float(weather.get("rain",0.0)),0.0,1.0),
		"daylight":smoothstep(0.0,0.8,sun_energy),
		"sky_tint":sky,
		"detail_level":clampi(quality,0,2)
	}

static func bind_terrain(material: ShaderMaterial,terrain) -> void:
	material.set_shader_parameter("river_side",float(terrain.river_side))
	material.set_shader_parameter("river_phase",float(terrain.river_phase))

static func apply(material: ShaderMaterial,state: Dictionary) -> void:
	if not is_instance_valid(material): return
	for key in state:
		material.set_shader_parameter(str(key),state[key])
