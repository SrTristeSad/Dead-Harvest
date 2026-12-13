extends RefCounted
## Abstract game fuel and cargo. No simulation while the game is closed.
const TANK := 100.0
const INITIAL_FUEL := 40.0
const CAN_VALUE := 25.0
const BURN_RATE := 0.4
const CAPACITIES := [120, 100, 360]

static func capacity(kind: int) -> int:
	return CAPACITIES[clampi(kind,0,CAPACITIES.size()-1)]

static func fuel_after(fuel: float, throttle: float, dt: float) -> float:
	return maxf(0.0,clampf(fuel,0.0,TANK)-clampf(absf(throttle),0.0,1.0)*maxf(dt,0.0)*BURN_RATE)

static func refuel(pack: Dictionary, fuel: float) -> float:
	fuel=clampf(fuel,0.0,TANK)
	if not bool(pack.get("alive",false)) or int(pack.get("fuel",0))<=0 or fuel>TANK-CAN_VALUE: return fuel
	pack.fuel=int(pack.fuel)-1
	return fuel+CAN_VALUE
