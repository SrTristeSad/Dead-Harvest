extends RefCounted
## Local aquatic movement and breath. No dependency on the input API.
const MAX_AIR: float=30.0
const RECOVERY: float=12.0
const DROWN_DAMAGE: int=5
const DIVE_SPEED: float=1.85
const ASCEND_SPEED: float=2.8
var diving: bool=false
var underwater: bool=false
var air: float=MAX_AIR
var drown_clock: float=0.0

func reset() -> void:
	diving=false
	underwater=false
	air=MAX_AIR
	drown_clock=0.0

func restore(value: float) -> void:
	reset()
	air=clampf(value,0.0,MAX_AIR)

func vertical(terrain,at: Vector3,previous: float,descend: bool,ascend: bool,dt: float) -> float:
	if ascend: diving=false
	elif descend: diving=true
	if not diving: return terrain.swim_vertical_speed(at,previous,dt)
	var target: float=-DIVE_SPEED if descend else 0.0
	# Ease to a stop near the natural floor, then rely on actual body collision.
	var room: float=at.y-(terrain.height_at(at.x,at.z)+0.91)
	target=maxf(target,-maxf(0.0,room*5.0))
	return move_toward(previous,target,dt*10.0)

func update_breath(submerged: bool,dt: float) -> int:
	dt=maxf(0.0,dt)
	underwater=submerged
	if not underwater:
		air=minf(MAX_AIR,air+RECOVERY*dt)
		drown_clock=0.0
		return 0
	# Count only time after the breath is exhausted, independent of frame rate.
	var exhausted: float=maxf(0.0,dt-air)
	air=maxf(0.0,air-dt)
	drown_clock+=exhausted
	var hits: int=floori(drown_clock+0.00001)
	drown_clock=maxf(0.0,drown_clock-float(hits))
	return hits*DROWN_DAMAGE

static func submerged(terrain,eye: Vector3,was_under: bool=false) -> bool:
	return terrain.water_depth(eye.x,eye.z)>0.0 and eye.y<terrain.WATER_Y+(0.015 if was_under else -0.035)
