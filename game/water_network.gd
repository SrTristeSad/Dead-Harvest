extends RefCounted
## Local, directed plumbing. Raw water is never converted by transfer.
const POWER = preload("res://game/power.gd")
const STATION = preload("res://game/water_station.gd")
const RANGE := 6.0
const SPRINKLER_CAPACITY := 6
const WATER_SECONDS := 20.0
const CARRY = preload("res://game/carry_slots.gd")
const TANK_CAPACITY := 72
const KIT_COST := {"iron":2,"copper":1}
const TANK_COST := {"wood":8,"iron":12,"stone":8}

static func capacity(kind: String) -> int:
	match kind:
		"water_station": return STATION.RAW_CAPACITY
		"shower": return 12
		"sprinkler": return SPRINKLER_CAPACITY
		"trough_water": return 12
		"water_tank": return TANK_CAPACITY
	return 0

static func source_kind(kind: String) -> bool:
	return kind in ["rain_collector","water_tank","pump"]

static func can_connect(source: Dictionary,target: Dictionary) -> bool:
	if source.is_empty() or target.is_empty(): return false
	var kind: String=str(target.get("kind",""))
	var origin: String=str(source.get("kind",""))
	if not source_kind(origin) or capacity(kind)<=0 or (origin=="water_tank" and kind=="water_tank"): return false
	var gap: float=source.at.distance_to(target.at)
	return gap>=0.1 and gap<=RANGE

static func craft_kit(pack: Dictionary,drop: Callable=Callable()) -> String:
	if not pack.get("alive",false): return "Jogador indisponível"
	var cost: Dictionary={"iron":-2,"copper":-1}
	var trial: Dictionary=pack.duplicate(true)
	if not CARRY.try_change(trial,cost): return "Materiais insuficientes"
	if CARRY.try_change(pack,{"iron":-2,"copper":-1,"pipe_kit":1}): return "Kit de tubulação fabricado | inventário"
	if not drop.is_valid() or not bool(drop.call({"pipe_kit":1})): return "Sem espaço no inventário ou no chão"
	CARRY.try_change(pack,cost)
	return "Kit de tubulação fabricado | no chão"

static func connect_pipe(pack: Dictionary,source: Dictionary,target: Dictionary,clear_path: Callable=Callable(),creative: bool=false) -> String:
	if not pack.get("alive",false): return "Jogador indisponível"
	if not can_connect(source,target): return "Conexão incompatível ou acima de 6 m"
	if target.has("pipe_source"): return "Desconecte a tubulação existente primeiro"
	if clear_path.is_valid() and not bool(clear_path.call(source,target)): return "Há um obstáculo entre os equipamentos"
	if not creative and not CARRY.try_change(pack,{"pipe_kit":-1}): return "Precisa de 1 kit de tubulação"
	target.pipe_source=source.at
	target.pipe_open=true
	target.pipe_paid=not creative
	return "Tubulação instalada | válvula aberta"

static func disconnect_pipe(pack: Dictionary,target: Dictionary,drop: Callable=Callable()) -> bool:
	if not target.has("pipe_source") or not pack.get("alive",false): return false
	if bool(target.get("pipe_paid",false)) and not CARRY.try_change(pack,{"pipe_kit":1}):
		if not drop.is_valid() or not bool(drop.call({"pipe_kit":1})): return false
	target.erase("pipe_source")
	target.erase("pipe_open")
	target.erase("pipe_paid")
	return true

static func nearest_source(target: Dictionary,pieces: Array,clear_path: Callable=Callable()) -> Dictionary:
	var best: Dictionary={}
	var distance: float=RANGE+0.000001
	for source in pieces:
		if not can_connect(source,target): continue
		var gap: float=target.at.distance_to(source.at)
		if gap>=distance or gap>RANGE or gap<0.1: continue
		if clear_path.is_valid() and not bool(clear_path.call(source,target)): continue
		best=source
		distance=gap
	return best

static func transfer_one(source: Dictionary,target: Dictionary) -> bool:
	if not can_connect(source,target) or not target.get("pipe_open",true): return false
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
		var powered: float=minf(dt,POWER.supply(item,pieces))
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

# The saved graph uses positions, not volatile furniture indices.
static func valid_links(rows: Variant,furniture: Array) -> bool:
	if not rows is Array or rows.size()>24: return false
	var seen: Dictionary={}
	var endpoints: Dictionary={}
	for row in furniture:
		endpoints[row[1]]={"kind":row[0],"at":row[1]}
	for link in rows:
		if not link is Array or link.size()!=4: return false
		if not link[0] is Vector3 or not link[1] is Vector3 or not link[0].is_finite() or not link[1].is_finite(): return false
		if not link[2] is bool or not link[3] is bool or seen.has(link[1]): return false
		if not endpoints.has(link[0]) or not endpoints.has(link[1]) or not can_connect(endpoints[link[0]],endpoints[link[1]]): return false
		seen[link[1]]=true
	return true
