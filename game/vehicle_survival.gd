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

# Abstract salvage economy: a car can be dismantled once, with finite yield.
const SALVAGE_HITS := [6,5,8]
const SALVAGE_REWARDS := [{"iron":12,"steel":2,"copper":1},{"iron":10,"steel":2,"copper":1},{"iron":18,"steel":3,"copper":2}]

static func salvage_hits(kind: int) -> int:
	return SALVAGE_HITS[clampi(kind,0,SALVAGE_HITS.size()-1)]

static func salvage_reward(kind: int) -> Dictionary:
	return SALVAGE_REWARDS[clampi(kind,0,SALVAGE_REWARDS.size()-1)].duplicate()
