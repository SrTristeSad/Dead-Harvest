extends RefCounted
## Small offline power network. All recipes and fuel units are fictional game values.
const RANGE: float=15.0
const FUEL_SECONDS: float=120.0
const MAX_FUEL: float=600.0
const COSTS: Dictionary={
	"generator":{"iron":12,"copper":8,"steel":3},
	"lamp":{"iron":3,"copper":2},
	"sprinkler":{"iron":4,"copper":3},
}

static func cost_text(kind: String) -> String:
	match kind:
		"generator": return "Gerador: 12 ferro, 8 cobre, 3 aco"
		"lamp": return "Luminaria: 3 ferro, 2 cobre"
		"sprinkler": return "Irrigador: 4 ferro, 3 cobre"
	return "Equipamento desconhecido"

static func pay_device(pack: Dictionary, kind: String) -> bool:
	if not pack.get("alive",false) or not COSTS.has(kind): return false
	var cost: Dictionary=COSTS[kind]
	for key in cost:
		if int(pack.get(key,0))<int(cost[key]): return false
	for key in cost: pack[key]=int(pack.get(key,0))-int(cost[key])
	return true

static func refuel(pack: Dictionary, item: Dictionary) -> bool:
	if not pack.get("alive",false) or item.get("kind","")!="generator": return false
	var left: float=float(item.get("fuel_left",0.0))
	if int(pack.get("coal",0))<1 or left+FUEL_SECONDS>MAX_FUEL: return false
	pack.coal=int(pack.coal)-1
	item.fuel_left=left+FUEL_SECONDS
	return true

const IRRIGATION_RADIUS: float=5.0
const GROWTH_BONUS: float=0.5
const SHOCK_DAMAGE: int=12

# Remaining powered time, taking the maximum rather than adding overlapping generators.
static func available_time(at: Vector3, pieces: Array) -> float:
	var remaining: float=0.0
	for source in pieces:
		if source.get("kind","")=="generator" and at.distance_to(source.at)<=RANGE:
			remaining=maxf(remaining,float(source.get("fuel_left",0.0)))
	return remaining

static func is_powered(device: Dictionary, pieces: Array) -> bool:
	if device.get("kind","") not in ["lamp","sprinkler"] or not device.get("enabled",true): return false
	return available_time(device.at,pieces)>0.0

static func irrigation_bonus(at: Vector3, devices: Array, dt: float) -> float:
	var powered_time: float=0.0
	for device in devices:
		if device.get("kind","")!="sprinkler" or not device.get("enabled",true): continue
		if at.distance_to(device.at)<=IRRIGATION_RADIUS:
			powered_time=maxf(powered_time,available_time(device.at,devices))
	return minf(maxf(dt,0.0),powered_time)*GROWTH_BONUS

# Position of the zombie in the fence's local coordinate system.
static func fence_contact(local: Vector3) -> bool:
	return absf(local.x)<=2.12 and absf(local.z)<=0.85 and local.y>=-0.45 and local.y<=2.65

static func advance(pieces: Array, dt: float) -> void:
	for item in pieces:
		if item.get("kind","")=="generator":
			item.fuel_left=maxf(0.0,float(item.get("fuel_left",0.0))-maxf(0.0,dt))
