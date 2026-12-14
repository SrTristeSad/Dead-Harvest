extends RefCounted
## Local terrain steering, independent of animal species and art.
const TERRAIN = preload("res://game/terrain.gd")
const MAP_LAYOUT = preload("res://game/map_layout.gd")
const LIMIT := MAP_LAYOUT.EDGE-1.0
const TOLERANCE := 0.002
const FOOTPRINT := [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]

static func depth_limit(height: float) -> float:
	# Smaller animals and calves cannot wade as far as adult cattle.
	return clampf(height*0.24,0.10,0.42)

static func depth_at(terrain,feet: Vector3) -> float:
	var ground: float=terrain.height_at(feet.x,feet.z)
	var surface: float=terrain.surface_height_at(feet.x,feet.z)
	# A bridge is a valid surface when the animal can reach the deck.
	# Do not mistake the deck above a submerged animal for dry ground.
	if surface>ground+0.01 and surface<=feet.y+0.45:
		ground=surface
	return maxf(0.0,TERRAIN.WATER_Y-ground)

static func risk_at(terrain,feet: Vector3,radius: float,max_depth: float) -> float:
	var worst: float=0.0
	for offset in FOOTPRINT:
		worst=maxf(worst,depth_at(terrain,feet+offset*radius))
	var outside: float=maxf(0.0,maxf(absf(feet.x),absf(feet.z))+radius-LIMIT)
	return maxf(0.0,worst-max_depth)+outside

static func segment_safe(terrain,feet: Vector3,direction: Vector3,distance: float,radius: float,max_depth: float) -> bool:
	# Test intermediate points, not just the destination across a narrow river.
	for fraction in [0.25,0.5,0.75,1.0]:
		if risk_at(terrain,feet+direction*distance*float(fraction),radius,max_depth)>TOLERANCE: return false
	return true

static func steer(terrain,feet: Vector3,motion: Vector3,radius: float,max_depth: float,bias: float=1.0) -> Vector3:
	var speed: float=motion.length()
	if speed<0.01: return Vector3.ZERO
	var heading: Vector3=motion/speed
	var distance: float=clampf(speed*0.38+radius,0.65,2.2)
	if segment_safe(terrain,feet,heading,distance,radius,max_depth): return motion
	# Deterministic side preference per animal prevents random left/right flips.
	for angle in [30.0,60.0,90.0]:
		for side in [bias,-bias]:
			var candidate: Vector3=heading.rotated(Vector3.UP,deg_to_rad(float(angle)*float(side)))
			if segment_safe(terrain,feet,candidate,distance,radius,max_depth):
				return candidate*speed
	return Vector3.ZERO

static func escape_direction(terrain,feet: Vector3,radius: float,max_depth: float) -> Vector3:
	var current: float=risk_at(terrain,feet,radius,max_depth)
	if current<=TOLERANCE: return Vector3.ZERO
	var headings: Array[Vector3]=[]
	for i in range(16):
		var angle: float=float(i)*TAU/16.0
		var heading:=Vector3(cos(angle),0.0,sin(angle))
		if risk_at(terrain,feet+heading*0.6,radius,max_depth)<=current+0.025:
			headings.append(heading)
	# A flat riverbed may need a longer look-ahead to locate the bank.
	# Recovery always uses physical movement, never a teleport.
	for distance in [1.0,2.0,4.0,8.0,12.0,18.0,26.0,36.0]:
		var best: float=current-0.015
		var selected:=Vector3.ZERO
		for heading in headings:
			var risk: float=risk_at(terrain,feet+heading*float(distance),radius,max_depth)
			if risk<best:
				best=risk
				selected=heading
		if selected!=Vector3.ZERO: return selected
	return Vector3.ZERO

static func speed_factor(terrain,feet: Vector3) -> float:
	# Base slowdown on the actual feet height as well as terrain depth.
	var submerged: float=minf(depth_at(terrain,feet),maxf(0.0,TERRAIN.WATER_Y-feet.y))
	return lerpf(1.0,0.55,smoothstep(0.04,0.42,submerged))

## Select a wall tangent without steering back into the obstacle.
static func obstacle_detour(motion: Vector3, normal: Vector3, bias: float) -> Vector3:
	var wall:=Vector3(normal.x,0.0,normal.z).normalized()
	if wall.length_squared()<0.5 or motion.length_squared()<0.01: return Vector3.ZERO
	var tangent: Vector3=Vector3.UP.cross(wall)
	var alignment: float=tangent.dot(motion.normalized())
	if alignment < -0.05 or (absf(alignment)<=0.05 and bias<0.0): tangent=-tangent
	return (tangent+wall*0.25).normalized()*motion.length()
