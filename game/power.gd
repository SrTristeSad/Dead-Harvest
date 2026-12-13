extends RefCounted
## Small offline power network. All recipes and fuel units are fictional game values.
const RANGE: float=15.0
const FUEL_SECONDS: float=120.0
const MAX_FUEL: float=600.0
const COSTS: Dictionary={
	"generator":{"iron":12,"copper":8,"steel":3},
	"lamp":{"iron":3,"copper":2},
}

static func cost_text(kind: String) -> String:
	return "Gerador: 12 ferro, 8 cobre, 3 aco" if kind=="generator" else "Luminaria: 3 ferro, 2 cobre"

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

static func is_powered(device: Dictionary, pieces: Array) -> bool:
	if device.get("kind","")!="lamp" or not device.get("enabled",true): return false
	var at: Vector3=device.at
	for source in pieces:
		if source.get("kind","")=="generator" and float(source.get("fuel_left",0.0))>0.0:
			if at.distance_to(source.at)<=RANGE: return true
	return false

static func advance(pieces: Array, dt: float) -> void:
	for item in pieces:
		if item.get("kind","")=="generator":
			item.fuel_left=maxf(0.0,float(item.get("fuel_left",0.0))-maxf(0.0,dt))
