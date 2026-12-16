extends RefCounted
## The car faces +Z. Pitch/roll are local to its steering yaw.
const MAX_TILT := 0.65
const MAX_TRAVEL := 0.20

static func contact(terrain, origin: Vector3, yaw: float, half_track: float, half_wheelbase: float, footprint: Vector3=Vector3.ZERO, axle_offset: float=0.0) -> Dictionary:
	var rotation_basis := Basis(Vector3.UP,yaw)
	var h: Array[float] = []
	var highest: float=terrain.surface_height_at(origin.x,origin.z)
	for corner in [Vector3(-1,0,1),Vector3(1,0,1),Vector3(-1,0,-1),Vector3(1,0,-1)]:
		var point: Vector3=origin+rotation_basis*Vector3(corner.x*half_track,0,corner.z*half_wheelbase+axle_offset)
		h.append(terrain.surface_height_at(point.x,point.z))
		# Old saves can have the root resting on the uphill bumper.
		var edge: Vector3=origin+rotation_basis*(corner*footprint*0.5)
		highest=maxf(highest,terrain.surface_height_at(edge.x,edge.z))
	var front := (h[0]+h[1])*0.5
	var rear := (h[2]+h[3])*0.5
	var grade := (front-rear)/maxf(0.1,half_wheelbase*2.0)
	var cross_grade := (h[1]+h[3]-h[0]-h[2])/maxf(0.2,half_track*4.0)
	var mean := (front+rear)*0.5-grade*axle_offset
	var near := origin.y<=highest+0.85 and origin.y>=mean-0.55
	var pitch := clampf(-atan(grade),-MAX_TILT,MAX_TILT) if near else 0.0
	# YXZ Euler order. The longitudinal tilt shortens the projected lateral grade.
	var roll := clampf(atan(cross_grade*cos(pitch)),-MAX_TILT,MAX_TILT) if near else 0.0
	return {"near":near,"grade":grade if near else 0.0,"pitch":pitch,"roll":roll,"lift":mean-origin.y if near else 0.0,"tilt":Basis.from_euler(Vector3(pitch,0,roll))}

# Rotate around the bottom of the box, leaving the driver and camera upright.
static func driver_shape(tilt: Basis, height: float) -> Transform3D:
	var reverse := Basis(Vector3.UP,PI)
	var local := reverse.inverse()*tilt*reverse
	return Transform3D(local,(local.y-Vector3.UP)*height*0.5)

static func speed_target(throttle: float, grade: float, water: float) -> float:
	# Keep the old 13 m/s top speed; uphill traction decreases progressively.
	var uphill := maxf(0.0,grade*signf(throttle))
	return clampf(throttle,-1.0,1.0)*13.0*clampf(water,0.0,1.0)*clampf(1.0-uphill*0.95,0.48,1.0)

static func suspension_travel(ground_height: float, wheel_ground: float) -> float:
	return clampf(ground_height-wheel_ground,-MAX_TRAVEL,MAX_TRAVEL)
