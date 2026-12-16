extends RefCounted
## Time-based recovery; no teleport, invulnerability, time skip or offline healing.
const INTERVALS := {"chair":6.0,"sofa":4.0,"bed":3.0}
const MIN_NEED := 20.0
const FOOD_PER_HP := 0.4
const WATER_PER_HP := 0.6
const MOVE_LIMIT := 0.45
const REACH := 3.5

static func enough_supplies(needs: Vector2) -> bool:
	return needs.x>=MIN_NEED+FOOD_PER_HP and needs.y>=MIN_NEED+WATER_PER_HP

static func available(kind: String,hp: int,max_hp: int,needs: Vector2) -> bool:
	return INTERVALS.has(kind) and hp>0 and hp<max_hp and enough_supplies(needs)

static func step(kind: String,hp: int,max_hp: int,needs: Vector2,credit: float,delta: float) -> Dictionary:
	var result: Dictionary={"hp":hp,"needs":needs,"credit":0.0,"healed":0,"done":true}
	if not available(kind,hp,max_hp,needs): return result
	var interval: float=float(INTERVALS[kind])
	var elapsed: float=clampf(credit,0.0,interval)+maxf(0.0,delta)
	var by_food: int=floori((needs.x-MIN_NEED)/FOOD_PER_HP+0.00001)
	var by_water: int=floori((needs.y-MIN_NEED)/WATER_PER_HP+0.00001)
	var healed: int=mini(max_hp-hp,mini(floori(elapsed/interval),mini(by_food,by_water)))
	var remaining: Vector2=needs-Vector2(FOOD_PER_HP,WATER_PER_HP)*float(healed)
	result.hp=hp+healed
	result.needs=remaining
	result.healed=healed
	result.done=not available(kind,int(result.hp),max_hp,remaining)
	result.credit=0.0 if result.done else fmod(elapsed,interval)
	return result

static func staying(origin: Vector3,player_at: Vector3,furniture_at: Vector3) -> bool:
	return origin.is_finite() and player_at.is_finite() and furniture_at.is_finite() and origin.distance_to(player_at)<=MOVE_LIMIT and furniture_at.distance_to(player_at)<=REACH
