extends RefCounted
## Simulation-time renewal; no wall-clock time or scene objects in records.
const DELAYS := {"wood":720.0,"stone":1440.0,"ore":2160.0,"coal":2160.0,"copper":2160.0}
const PLANTED_DELAY := 360.0
const MAX_PLANTED := 64
const MAX_SAPLINGS := 32
const SAFE_DISTANCE := 8.0

static func record(kind: String, at: Vector3, shape: Dictionary, now: float, planted: bool=false) -> Dictionary:
	return {"kind":kind,"at":at,"shape":shape.duplicate(true),"ready":now+(PLANTED_DELAY if planted else float(DELAYS.get(kind,2160.0)))}

static func due(entry: Dictionary, now: float) -> bool:
	return now>=float(entry.get("ready",INF))

static func point_from_key(key: String) -> Vector3:
	var parts := key.split(":")
	if parts.size()!=3 or not DELAYS.has(parts[0]) or not parts[1].is_valid_int() or not parts[2].is_valid_int(): return Vector3.INF
	return Vector3(float(parts[1].to_int())/1000.0,0.0,float(parts[2].to_int())/1000.0)
