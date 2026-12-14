extends RefCounted
## Local presentation only. Never sent to server; fog is not configurable.
const CONFIG_PATH := "user://graphics.cfg"
const NAMES := ["BAIXO", "MEDIO", "ALTO"]
const COVER_RANGE := [35.0,60.0,80.0]
const COVER_RATIO := [0.35,1.0,1.0]
const RAIN_COUNT := [0,420,850]
const SUN_SHADOWS := [false,true,true]
const FLASH_SHADOWS := [false,true,true]
const SHRUB_RANGE := [38.0,72.0,0.0]
const SUN_SHADOW_DISTANCE := [80.0,80.0,110.0]

static func normalized(value: int) -> int:
	return clampi(value,0,NAMES.size()-1)

static func read_quality() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH)!=OK: return 1
	var value = cfg.get_value("graphics","quality",1)
	return normalized(value) if value is int else 1

static func save_quality(value: int) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics","quality",normalized(value))
	return cfg.save(CONFIG_PATH)

static func apply_surface_detail(terrain: ShaderMaterial, sky: ShaderMaterial, quality: int) -> void:
	var q := normalized(quality)
	if is_instance_valid(terrain): terrain.set_shader_parameter("detail_level",q)
	if is_instance_valid(sky): sky.set_shader_parameter("detail_level",q)

static func apply_shrub(shrub: MeshInstance3D, quality: int) -> void:
	if not is_instance_valid(shrub): return
	var q := normalized(quality)
	shrub.visibility_range_end=SHRUB_RANGE[q]
	shrub.visibility_range_end_margin=0.0
	shrub.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if q==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func apply_cover(cover: Node3D, quality: int) -> void:
	if not is_instance_valid(cover): return
	var q := normalized(quality)
	var updated: Dictionary={}
	for child in cover.get_children():
		if child is MultiMeshInstance3D and child.multimesh != null:
			child.visibility_range_end=COVER_RANGE[q]
			var available: int=int(child.get_meta("cover_available",child.multimesh.instance_count))
			child.multimesh.visible_instance_count=ceili(available*float(COVER_RATIO[q]))
			var mat: Material=child.material_override
			if mat is ShaderMaterial and not updated.has(mat):
				mat.set_shader_parameter("wind_enabled",q>0)
				updated[mat]=true
