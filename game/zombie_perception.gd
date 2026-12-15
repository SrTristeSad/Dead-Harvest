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
const CRAWL_NOISE: float=0.8
const MIN_MOVEMENT: float=0.35
const WALL_TRANSMISSION: float=0.45
const SHOT_NOISE: float=26.0
# Gameplay ranges are independent of speaker volume and cosmetic audio voices.
const ENVIRONMENT_NOISE := {
	"gate_open":6.0,"gate_close":8.0,"chest":3.0,
	"place":10.0,"repair":8.0,"break":18.0,
	"craft_prepare":2.0,"craft_wood":7.0,"craft_metal":11.0,"craft_finish":5.0,
	"rest_sit":1.5,"rest_stand":1.5,"light_click":1.0,"torch_ignite":2.0,"torch_extinguish":1.0,"refuel":3.0
}
const IMPACT_NOISE := {"wood":9.0,"stone":12.0,"ore":12.0,"coal":12.0,"copper":12.0,"vehicle":15.0,"flesh":4.0,"generic":6.0}
const MACHINE_INTERVAL: float=0.8
const GENERATOR_NOISE: float=14.0
const VEHICLE_IDLE_NOISE: float=8.0
const VEHICLE_MAX_NOISE: float=20.0
const MAX_PENDING_NOISE := 24
const NOISE_MERGE_DISTANCE := 0.65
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
static func movement_noise(velocity: Vector3,grounded: bool,sprinting: bool,aim: float=0.0,crouching: bool=false,crawling: bool=false) -> float:
	if not grounded or not velocity.is_finite(): return 0.0
	var speed: float=Vector2(velocity.x,velocity.z).length()
	if speed<MIN_MOVEMENT: return 0.0
	var radius: float=CRAWL_NOISE if crawling else (CROUCH_NOISE if crouching else (SPRINT_NOISE if sprinting else lerpf(WALK_NOISE,AIM_NOISE,clampf(aim,0.0,1.0))))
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

static func environment_radius(event: String) -> float:
	return float(ENVIRONMENT_NOISE.get(event,0.0))

static func impact_radius(material: String) -> float:
	return float(IMPACT_NOISE.get(material,IMPACT_NOISE.generic))

# Physics tick inbox: merge nearby simultaneous impacts and retain the louder
# events during mass collapse. No delayed events survive world reload.
static func enqueue_noise(inbox: Array[Dictionary],point: Vector3,radius: float) -> bool:
	if not point.is_finite() or not is_finite(radius) or radius<=0.0: return false
	for i in range(inbox.size()):
		if Vector3(inbox[i].point).distance_to(point)<=NOISE_MERGE_DISTANCE:
			if radius>float(inbox[i].radius): inbox[i]={"point":point,"radius":radius}
			return true
	if inbox.size()<MAX_PENDING_NOISE:
		inbox.append({"point":point,"radius":radius})
		return true
	var weakest: int=0
	for i in range(1,inbox.size()):
		if float(inbox[i].radius)<float(inbox[weakest].radius): weakest=i
	if radius<=float(inbox[weakest].radius): return false
	inbox[weakest]={"point":point,"radius":radius}
	return true

# Use the simulation's actual fuel and vehicle movement, never playback state.
static func vehicle_noise(occupied: bool,fuel: float,speed: float,throttle: float) -> float:
	if not occupied or not is_finite(fuel) or fuel<=0.0 or not is_finite(speed) or not is_finite(throttle): return 0.0
	var load_factor: float=maxf(clampf(absf(speed)/13.0,0.0,1.0),clampf(absf(throttle),0.0,1.0)*0.65)
	return lerpf(VEHICLE_IDLE_NOISE,VEHICLE_MAX_NOISE,load_factor)

static func generator_noise(item: Dictionary) -> float:
	if item.get("kind","")!="generator": return 0.0
	var remaining: float=float(item.get("fuel_left",0.0))
	return GENERATOR_NOISE if is_finite(remaining) and remaining>0.0 else 0.0

# Sample active sources at bounded cadence. Emit above the machine's own
# collider, leaving walls and doors to the existing hearing raycast.
static func collect_machine_noise(inbox: Array[Dictionary],cars: Array,pieces: Array) -> void:
	for car in cars:
		if not is_instance_valid(car) or not car is Node3D or car.is_queued_for_deletion(): continue
		var radius: float=vehicle_noise(not str(car.get_meta("driver","")).is_empty(),float(car.get_meta("fuel",0.0)),float(car.get_meta("audio_speed",0.0)),float(car.get_meta("audio_throttle",0.0)))
		if radius>0.0:
			var dimensions: Vector3=car.get_meta("size",Vector3(2.0,1.5,4.0))
			enqueue_noise(inbox,car.global_position+Vector3.UP*maxf(0.5,dimensions.y),radius)
	for item in pieces:
		if not item is Dictionary: continue
		var radius: float=generator_noise(item)
		if radius>0.0: enqueue_noise(inbox,Vector3(item.get("at",Vector3.INF))+Vector3.UP*0.9,radius)
