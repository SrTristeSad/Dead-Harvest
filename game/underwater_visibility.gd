extends RefCounted
## Local atmosphere only. Identical visibility curves at all graphics settings.
## Never changes water depth, breath, movement, flashlight or global environment.

static func sample(depth: float,river: float,sun_energy: float,weather: Dictionary,surface: Environment) -> Dictionary:
	var d: float=maxf(0.0,depth)
	var immersion: float=smoothstep(0.0,0.24,d)
	var deep: float=smoothstep(0.30,3.2,d)
	var flow: float=clampf(river,0.0,1.0)
	var rain: float=clampf(float(weather.get("rain",0.0)),0.0,1.0)
	var cloud: float=clampf(float(weather.get("cloud",0.0)),0.0,1.0)
	var day: float=smoothstep(0.0,0.85,sun_energy)*(1.0-cloud*0.27)
	# Keep the shallow lake clearer than the deeper bed and moving river.
	var target_density: float=lerpf(0.040,0.100,deep)+flow*0.018+rain*0.021
	var density: float=lerpf(surface.fog_density,target_density,immersion)
	var water_color: Color=Color("102a35").lerp(Color("488177"),day)
	water_color=water_color.lerp(Color("62715a"),flow*0.20*day)
	water_color=water_color.darkened(deep*0.24)
	var fog_color: Color=surface.fog_light_color.lerp(water_color,immersion)
	var ambient: Color=Color("557a88").lerp(Color("84afa3"),day)
	ambient=surface.ambient_light_color.lerp(ambient,immersion)
	var energy_factor: float=lerpf(1.0,lerpf(0.76,0.47,deep),immersion)
	var overlay_color:=Color(0.04,0.24,0.27,immersion*(0.045+deep*0.065+rain*0.012))
	return {"density":density,"fog_color":fog_color,"ambient_color":ambient,"ambient_energy":surface.ambient_light_energy*energy_factor,"overlay":overlay_color}

static func apply(environment: Environment,state: Dictionary) -> void:
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=state.fog_color
	environment.fog_enabled=true
	environment.fog_density=state.density
	environment.fog_light_color=state.fog_color
	environment.fog_sun_scatter=0.0
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=state.ambient_color
	environment.ambient_light_energy=state.ambient_energy
