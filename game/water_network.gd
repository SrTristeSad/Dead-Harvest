extends RefCounted
## Local, directed plumbing. Raw water is never converted by transfer.
const POWER = preload("res://game/power.gd")
const STATION = preload("res://game/water_station.gd")
const RANGE := 6.0
const SPRINKLER_CAPACITY := 6
const WATER_SECONDS := 20.0

static func capacity(kind: String) -> int:
	match kind:
		"water_station": return STATION.RAW_CAPACITY
		"sprinkler": return SPRINKLER_CAPACITY
		"trough_water": return 12
	return 0

static func nearest_source(target: Dictionary,pieces: Array,clear_path: Callable=Callable()) -> Dictionary:
	var best: Dictionary={}
	var distance: float=RANGE+0.000001
	for source in pieces:
		if source.get("kind","")!="rain_collector": continue
		var gap: float=target.at.distance_to(source.at)
		if gap>=distance or gap>RANGE or gap<0.1: continue
		if clear_path.is_valid() and not bool(clear_path.call(source,target)): continue
		best=source
		distance=gap
	return best

static func transfer_one(source: Dictionary,target: Dictionary) -> bool:
	if source.is_empty() or source.get("kind","")!="rain_collector": return false
	var limit: int=capacity(str(target.get("kind","")))
	if limit<=0 or int(source.stock.get("water",0))<=0 or int(target.stock.get("water",0))>=limit: return false
	source.stock.water=int(source.stock.water)-1
	target.stock.water=int(target.stock.get("water",0))+1
	return true

# Only powered, enabled sprinklers spend water. Paid partial seconds persist.
static func advance_sprinklers(pieces: Array,dt: float) -> void:
	for item in pieces:
		if item.get("kind","")!="sprinkler": continue
		item.irrigating_time=0.0
		if dt<=0.0 or not item.get("enabled",true): continue
		var powered: float=minf(dt,POWER.available_time(item.at,pieces))
		var credit: float=clampf(float(item.get("smelt_left",0.0)),0.0,WATER_SECONDS)
		var portions: int=maxi(0,int(item.stock.get("water",0)))
		var used: float=minf(powered,credit+float(portions)*WATER_SECONDS)
		if used<=0.0: continue
		var spent: int=mini(portions,ceili(maxf(0.0,used-credit)/WATER_SECONDS))
		if spent>0: item.stock.water=portions-spent
		item.smelt_left=clampf(credit+float(spent)*WATER_SECONDS-used,0.0,WATER_SECONDS)
		item.irrigating_time=used

static func irrigation_bonus(at: Vector3,pieces: Array) -> float:
	var active: float=0.0
	for item in pieces:
		if item.get("kind","")=="sprinkler" and at.distance_to(item.at)<=POWER.IRRIGATION_RADIUS:
			active=maxf(active,float(item.get("irrigating_time",0.0)))
	return active*POWER.GROWTH_BONUS
