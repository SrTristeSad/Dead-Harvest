extends RefCounted
## Cosmetic first-person poses. Never modifies camera, ray direction or weapon rules.
const SWITCH_TIME := 0.22
const KICK := {"pistol":0.075,"rifle":0.048,"heavy":0.10,"legendary":0.065}

static func smooth_step(t: float) -> float:
	var x := clampf(t,0.0,1.0)
	return x*x*(3.0-2.0*x)

static func reload_pose(progress: float) -> float:
	# Lower the weapon, hold while the magazine is serviced, raise it again.
	return smooth_step(progress/0.23)*smooth_step((1.0-progress)/0.27)

static func kick_amount(key: String, current: float) -> float:
	return minf(0.16,current+float(KICK.get(key,0.075)))

static func sample(phase: float, moving: float, aim: float, recoil: float, switch_left: float, reload_progress: float, reloading: bool) -> Dictionary:
	var stride := clampf(moving,0.0,1.0)*lerpf(1.0,0.22,aim)
	var lowered := smooth_step(switch_left/SWITCH_TIME)
	var reload_weight := reload_pose(reload_progress) if reloading else 0.0
	var down := maxf(lowered,reload_weight)
	var bob := Vector3(sin(phase)*0.012*stride,sin(phase*2.0)*0.009*stride,cos(phase*2.0)*0.004*stride)
	# Subtle breathing at rest; fade out while walking or using the sights.
	var breath: float=(1.0-clampf(moving,0.0,1.0))*(1.0-clampf(aim,0.0,1.0))
	var idle := Vector3(0.0,sin(phase*0.31)*0.0025*breath,sin(phase*0.23)*0.0015*breath)
	return {"position":bob+idle+Vector3(0.045*reload_weight,-0.34*lowered-0.18*reload_weight,recoil*lerpf(1.0,0.65,aim)),"rotation":Vector3(-0.48*down+recoil*1.2,0.23*reload_weight,sin(phase)*0.018*stride-0.23*reload_weight)}

# Offsets affect the held model only, never the camera or combat rays.
static func landing_impulse(fall_speed: float) -> float:
	return clampf((fall_speed-3.0)/9.0,0.0,1.0)

static func travel_pose(sprint: float,air: float,landing: float,aim: float) -> Dictionary:
	var weight: float=lerpf(1.0,0.18,clampf(aim,0.0,1.0))
	var run: float=clampf(sprint,0.0,1.0)*weight
	var airborne: float=clampf(air,0.0,1.0)*weight
	var impact: float=clampf(landing,0.0,1.0)*weight
	return {"position":Vector3(0.055*run,-0.105*run-0.027*airborne-0.052*impact,0.035*run+0.018*impact),"rotation":Vector3(-0.20*run+0.08*airborne-0.12*impact,0.13*run,-0.10*run)}
