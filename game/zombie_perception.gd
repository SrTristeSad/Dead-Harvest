extends RefCounted
## Game AI sensory policy. Acquisition is directional; confirmed pursuit is not.
const CLOSE_AWARENESS: float=3.0
const HEIGHT_LIMIT: float=5.5
const SEARCH_SECONDS: float=2.0 # Minimum local search duration.
const SEARCH_SCAN: float=0.65
const SEARCH_DURATION := {"common":4.0,"runner":3.5,"brute":3.0,"hunter":6.0,"boss":4.0}
const SEARCH_RADIUS := {"common":2.4,"runner":2.8,"brute":1.8,"hunter":3.5,"boss":2.4}
const WALK_NOISE: float=4.0
const SPRINT_NOISE: float=8.0
const AIM_NOISE: float=2.5
const CROUCH_NOISE: float=1.4
const MIN_MOVEMENT: float=0.35
const WALL_TRANSMISSION: float=0.45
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

# Fictional gameplay values. Stationary or airborne players emit no footstep.
static func movement_noise(velocity: Vector3,grounded: bool,sprinting: bool,aim: float=0.0,crouching: bool=false) -> float:
	if not grounded or not velocity.is_finite(): return 0.0
	var speed: float=Vector2(velocity.x,velocity.z).length()
	if speed<MIN_MOVEMENT: return 0.0
	var radius: float=CROUCH_NOISE if crouching else (SPRINT_NOISE if sprinting else lerpf(WALK_NOISE,AIM_NOISE,clampf(aim,0.0,1.0)))
	return radius*clampf(speed/1.0,0.0,1.0)

static func audible_radius(radius: float,blocked: bool) -> float:
	if not is_finite(radius) or radius<=0.0: return 0.0
	return radius*WALL_TRANSMISSION if blocked else radius

# All candidate positions are derived from the remembered stimulus and actor's
# facing, never from a hidden player's current position.
static func search_duration(kind: String) -> float:
	return maxf(SEARCH_SECONDS,float(SEARCH_DURATION.get(kind,4.0)))

static func search_points(anchor: Vector3,yaw: float,kind: String) -> PackedVector3Array:
	var points := PackedVector3Array()
	if not anchor.is_finite() or not is_finite(yaw): return points
	var radius: float=float(SEARCH_RADIUS.get(kind,2.4))
	for turn in [0.0,PI*0.5,-PI*0.5,PI]:
		var angle: float=yaw+float(turn)
		points.append(anchor+Vector3(sin(angle),0.0,cos(angle))*radius)
	return points
