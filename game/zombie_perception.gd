extends RefCounted
## Game AI sensory policy. Acquisition is directional; confirmed pursuit is not.
const CLOSE_AWARENESS: float=3.0
const HEIGHT_LIMIT: float=5.5
const SEARCH_SECONDS: float=2.0
const SPRINT_NOISE: float=8.0
const SHOT_NOISE: float=26.0
const HALF_FOV := {"common":65.0,"runner":65.0,"brute":55.0,"hunter":85.0,"boss":180.0}
const HEARING := {"common":1.0,"runner":1.0,"brute":0.8,"hunter":1.25,"boss":1.0}

static func planar_distance(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

static func within_sight(origin: Vector3,point: Vector3,yaw: float,radius: float,kind: String,tracking: bool=false) -> bool:
	var delta := Vector2(point.x-origin.x,point.z-origin.z)
	var distance := delta.length()
	if distance>radius or absf(point.y-origin.y)>HEIGHT_LIMIT: return false
	if tracking or distance<=CLOSE_AWARENESS: return true
	var forward := Vector2(sin(yaw),cos(yaw))
	var threshold: float=cos(deg_to_rad(float(HALF_FOV.get(kind,65.0))))
	return forward.dot(delta.normalized())>=threshold-0.00001

static func within_hearing(origin: Vector3,point: Vector3,radius: float,kind: String) -> bool:
	if not origin.is_finite() or not point.is_finite() or radius<=0.0: return false
	return absf(point.y-origin.y)<=HEIGHT_LIMIT and planar_distance(origin,point)<=radius*float(HEARING.get(kind,1.0))
