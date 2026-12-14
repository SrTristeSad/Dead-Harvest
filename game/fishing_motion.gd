extends RefCounted
## Cosmetic rod poses. Fishing timers, rewards and inventory remain authoritative.
const CAST_TIME := 0.75
const REEL_TIME := 0.65

static func envelope(left: float, duration: float) -> float:
	var p := 1.0-clampf(left/duration,0.0,1.0)
	return sin(PI*p)

static func sample(cast_left: float, waiting: float, bite: float, reel_left: float, phase: float,strength: float=1.0,tempo: float=1.0) -> Dictionary:
	var offset := Vector3.ZERO
	var rotation := Vector3.ZERO
	var crank := Vector3.ZERO
	if cast_left>0.0:
		var p := 1.0-clampf(cast_left/CAST_TIME,0.0,1.0)
		var arc := sin(TAU*p)*envelope(cast_left,CAST_TIME)
		rotation.x=0.85*arc
		offset=Vector3(0.0,0.06,-0.15)*envelope(cast_left,CAST_TIME)
	elif reel_left>0.0:
		var p := 1.0-clampf(reel_left/REEL_TIME,0.0,1.0)
		var weight := envelope(reel_left,REEL_TIME)
		rotation.x=0.48*weight*strength
		offset=Vector3(0.0,0.08,0.12)*weight
		crank=Vector3(0.0,sin(p*TAU*2.0),cos(p*TAU*2.0))*0.045*weight
	elif bite>0.0:
		var tug := 0.5+0.5*sin(phase*5.0*tempo)
		rotation.x=-0.20-0.18*tug*strength
		offset.z=-0.08*tug*strength
	elif waiting>0.0:
		rotation.x=-0.17+0.025*sin(phase)
		offset.y=-0.035
	return {"position":offset,"rotation":rotation,"crank":crank}
