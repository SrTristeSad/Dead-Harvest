extends RefCounted
## Four-point terrain contact for arcade vehicles. Cosmetic suspension only:
## the authoritative CharacterBody3D remains upright and handles collision.
const MAX_TILT := 0.32
const MAX_TRAVEL := 0.20

static func contact(terrain, origin: Vector3, yaw: float, half_track: float, half_wheelbase: float) -> Dictionary:
	var rotation_basis := Basis(Vector3.UP,yaw)
	var h: Array[float] = []
	for offset in [Vector3(-half_track,0,half_wheelbase),Vector3(half_track,0,half_wheelbase),Vector3(-half_track,0,-half_wheelbase),Vector3(half_track,0,-half_wheelbase)]:
		var point: Vector3=origin+rotation_basis*offset
		h.append(terrain.surface_height_at(point.x,point.z))
	var front := (h[0]+h[1])*0.5
	var rear := (h[2]+h[3])*0.5
	var left := (h[0]+h[2])*0.5
	var right := (h[1]+h[3])*0.5
	var grade := (front-rear)/maxf(0.1,half_wheelbase*2.0)
	var cross_grade := (right-left)/maxf(0.1,half_track*2.0)
	var mean := (front+rear)*0.5
	# Avoid forcing the chassis down onto terrain while on ramps or airborne.
	var ground_near := origin.y-mean<0.85 and origin.y-mean> -0.55
	return {"near":ground_near,"grade":grade if ground_near else 0.0,"pitch":clampf(-atan(grade),-MAX_TILT,MAX_TILT) if ground_near else 0.0,"roll":clampf(atan(cross_grade),-MAX_TILT,MAX_TILT) if ground_near else 0.0,"lift":clampf(mean-origin.y,-0.40,0.25) if ground_near else 0.0}

static func speed_target(throttle: float, grade: float, water: float) -> float:
	# Keep the old 13 m/s top speed; uphill traction decreases progressively.
	var uphill := maxf(0.0,grade*signf(throttle))
	return clampf(throttle,-1.0,1.0)*13.0*clampf(water,0.0,1.0)*clampf(1.0-uphill*0.95,0.48,1.0)

static func suspension_travel(ground_height: float, wheel_ground: float) -> float:
	return clampf(ground_height-wheel_ground,-MAX_TRAVEL,MAX_TRAVEL)
