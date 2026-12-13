extends RefCounted
## First-person presentation helpers. No damage, ammunition or inventory changes.
const CAMERA_KICK := {"pistol":0.018,"rifle":0.012,"heavy":0.026,"legendary":0.014}
const MAX_KICK := 0.055

static func blend(current: float, active: bool, dt: float) -> float:
	var target: float = 1.0 if active else 0.0
	var result: float = lerpf(current,target,1.0-exp(-maxf(0.0,dt)*(14.0 if active else 19.0)))
	return target if absf(target-result)<0.002 else clampf(result,0.0,1.0)

static func camera_impulse(key: String, current: float, aimed: float) -> float:
	return minf(MAX_KICK,maxf(0.0,current)+float(CAMERA_KICK.get(key,0.018))*lerpf(1.0,0.60,clampf(aimed,0.0,1.0)))

static func recover(current: float, dt: float) -> float:
	return move_toward(current,0.0,maxf(0.0,dt)*0.16)

static func aligned_offset(rest: Vector3, top: float) -> Vector3:
	# Keep the upper edge below the crosshair; this is not a calibrated iron sight.
	return Vector3(-rest.x,clampf(-0.045-top-rest.y,-0.16,0.38),-0.08)
