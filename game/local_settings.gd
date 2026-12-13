extends RefCounted
## Presentation preferences only. No RPCs or authoritative gameplay values.
const PATH := "user://settings.cfg"
const COLORS := [Color(0.96,0.98,1.0,0.95),Color("80ff9b"),Color("ffc857"),Color("71dcff")]
const COLOR_NAMES := ["Branca", "Verde", "Amarela", "Ciano"]
const STYLES := ["Cruz e ponto", "Ponto", "Cruz"]
const RESOLUTIONS := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
const DEFAULTS := {"sensitivity":1.0,"aim_sensitivity":1.0,"volume":1.0,"ambient_volume":1.0,"fullscreen":false,"resolution":1,"reticle_color":0,"reticle_style":0,"reticle_scale":1.0}

static func number(raw: Dictionary, key: String, low: float, high: float) -> float:
	var value = raw.get(key,DEFAULTS[key])
	if not (value is float or value is int) or not is_finite(float(value)):
		return float(DEFAULTS[key])
	return clampf(float(value),low,high)

static func normalize(raw: Dictionary) -> Dictionary:
	var full = raw.get("fullscreen",false)
	return {"sensitivity":number(raw,"sensitivity",0.25,3.0),"aim_sensitivity":number(raw,"aim_sensitivity",0.25,2.0),"volume":number(raw,"volume",0.0,1.0),"ambient_volume":number(raw,"ambient_volume",0.0,1.0),"fullscreen":full if full is bool else false,"resolution":int(number(raw,"resolution",0,RESOLUTIONS.size()-1)),"reticle_color":int(number(raw,"reticle_color",0,COLORS.size()-1)),"reticle_style":int(number(raw,"reticle_style",0,STYLES.size()-1)),"reticle_scale":number(raw,"reticle_scale",0.7,1.6)}

static func load_values(path: String = PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	var raw := {}
	if cfg.load(path)==OK:
		for key in DEFAULTS:
			raw[key]=cfg.get_value("local",key,DEFAULTS[key])
	return normalize(raw)

static func save_values(raw: Dictionary, path: String = PATH) -> Error:
	var cfg := ConfigFile.new()
	var values := normalize(raw)
	for key in values: cfg.set_value("local",key,values[key])
	return cfg.save(path)

static func mouse_factor(values: Dictionary, blend: float) -> float:
	return float(values.sensitivity)*lerpf(0.002,0.0011*float(values.aim_sensitivity),clampf(blend,0.0,1.0))

static func apply_audio(values: Dictionary) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus<0: return
	var volume := float(values.volume)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(0.0001,volume)))
	AudioServer.set_bus_mute(bus,volume<=0.0)

static func apply_window(values: Dictionary) -> void:
	if DisplayServer.get_name()=="headless": return
	if bool(values.fullscreen):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var desired: Vector2i=RESOLUTIONS[int(values.resolution)]
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		if usable.size.x>0 and usable.size.y>0:
			desired=Vector2i(mini(desired.x,usable.size.x),mini(desired.y,usable.size.y))
		DisplayServer.window_set_size(desired)
