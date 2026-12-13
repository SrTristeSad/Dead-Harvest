extends RefCounted
## Local presentation only. Never sent to server; fog is not configurable.
const CONFIG_PATH := "user://graphics.cfg"
const NAMES := ["BAIXO", "MEDIO", "ALTO"]
const COVER_RANGE := [35.0,60.0,80.0]
const COVER_RATIO := [0.35,1.0,1.0]
const RAIN_COUNT := [0,420,850]
const SUN_SHADOWS := [false,true,true]
const FLASH_SHADOWS := [false,true,true]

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

static func apply_cover(cover: Node3D, quality: int) -> void:
	if not is_instance_valid(cover): return
	var q := normalized(quality)
	for child in cover.get_children():
		if child is MultiMeshInstance3D and child.multimesh != null:
			child.visibility_range_end=COVER_RANGE[q]
			child.multimesh.visible_instance_count=ceili(child.multimesh.instance_count*float(COVER_RATIO[q]))
