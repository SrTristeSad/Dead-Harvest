extends RefCounted
## Abstract game fuel and cargo. No simulation while the game is closed.
const TANK := 100.0
const INITIAL_FUEL := 40.0
const CAN_VALUE := 25.0
const BURN_RATE := 0.4
const CAPACITIES := [120, 100, 360]
# Simplified automatic transmission. The existing 13 m/s arcade physics
# stays authoritative; gear hysteresis and wheel speed drive engine RPM.
const IDLE_RPM: float=850.0
const REDLINE_RPM: float=6000.0
const SHIFT_UP := [3.6,7.1,10.4]
const SHIFT_DOWN := [2.7,6.0,9.2]
const GEAR_SPEED := [4.2,7.8,11.2,15.0]

static func transmission_reset() -> Dictionary:
	return {"gear":0,"rpm":0.0}

static func gear_label(gear: int) -> String:
	if gear<0: return "R"
	if gear==0: return "N"
	return str(clampi(gear,1,4))

static func transmission_step(previous: Dictionary,signed_speed: float,throttle: float,running: bool,dt: float) -> Dictionary:
	if not running: return transmission_reset()
	var speed: float=absf(signed_speed) if is_finite(signed_speed) else 0.0
	var input: float=clampf(throttle,-1.0,1.0) if is_finite(throttle) else 0.0
	var gear: int=clampi(int(previous.get("gear",0)),-1,4)
	# Direction follows actual motion until nearly stopped: pressing reverse
	# while rolling forwards must not announce reverse prematurely.
	if speed>0.25 and signed_speed<0.0:
		gear=-1
	elif speed<=0.25 and input< -0.05:
		gear=-1
	elif speed<=0.25 and absf(input)<=0.05:
		gear=0
	else:
		gear=clampi(gear,1,4)
		while gear<4 and speed>=float(SHIFT_UP[gear-1]):
			gear+=1
		while gear>1 and speed<float(SHIFT_DOWN[gear-2]):
			gear-=1
	var target: float=IDLE_RPM
	if gear!=0:
		var reference: float=13.0 if gear==-1 else float(GEAR_SPEED[gear-1])
		var load: float=absf(input) if float(gear)*input>0.0 else 0.0
		target=clampf(IDLE_RPM+speed/reference*4200.0+load*550.0,IDLE_RPM,REDLINE_RPM)
	var rpm: float=float(previous.get("rpm",0.0))
	if not is_finite(rpm) or rpm<IDLE_RPM: rpm=IDLE_RPM
	rpm=move_toward(clampf(rpm,IDLE_RPM,REDLINE_RPM),target,maxf(dt,0.0)*6500.0)
	return {"gear":gear,"rpm":rpm}


static func capacity(kind: int) -> int:
	return CAPACITIES[clampi(kind,0,CAPACITIES.size()-1)]

static func fuel_after(fuel: float, throttle: float, dt: float) -> float:
	return maxf(0.0,clampf(fuel,0.0,TANK)-clampf(absf(throttle),0.0,1.0)*maxf(dt,0.0)*BURN_RATE)

static func refuel(pack: Dictionary, fuel: float) -> float:
	fuel=clampf(fuel,0.0,TANK)
	if not bool(pack.get("alive",false)) or int(pack.get("fuel",0))<=0 or fuel>TANK-CAN_VALUE: return fuel
	pack.fuel=int(pack.fuel)-1
	return fuel+CAN_VALUE

# Abstract salvage economy: a car can be dismantled once, with finite yield.
const SALVAGE_HITS := [6,5,8]
const SALVAGE_REWARDS := [{"iron":12,"steel":2,"copper":1},{"iron":10,"steel":2,"copper":1},{"iron":18,"steel":3,"copper":2}]

static func salvage_hits(kind: int) -> int:
	return SALVAGE_HITS[clampi(kind,0,SALVAGE_HITS.size()-1)]

static func salvage_reward(kind: int) -> Dictionary:
	return SALVAGE_REWARDS[clampi(kind,0,SALVAGE_REWARDS.size()-1)].duplicate()
