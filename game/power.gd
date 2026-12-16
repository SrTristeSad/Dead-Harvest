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
	if device.get("kind","") not in INPUTS or not device.get("enabled",true): return false
	return supply(device,pieces)>0.0

static func irrigation_bonus(at: Vector3, devices: Array, dt: float) -> float:
	var powered_time: float=0.0
	for device in devices:
		if device.get("kind","")!="sprinkler" or not device.get("enabled",true): continue
		if at.distance_to(device.at)<=IRRIGATION_RADIUS:
			powered_time=maxf(powered_time,supply(device,devices))
	return minf(maxf(dt,0.0),powered_time)*GROWTH_BONUS

# Position of the zombie in the fence's local coordinate system.
static func fence_contact(local: Vector3) -> bool:
	return absf(local.x)<=2.12 and absf(local.z)<=0.85 and local.y>=-0.45 and local.y<=2.65

static func advance(pieces: Array, dt: float) -> void:
	for item in pieces:
		if item.get("kind","")=="generator":
			item.fuel_left=maxf(0.0,float(item.get("fuel_left",0.0))-maxf(0.0,dt))

const OUTPUTS:=["generator","switch"]
const INPUTS:=["lamp","switch","pump","floodlight","sprinkler"]
const CARRY=preload("res://game/carry_slots.gd")

static func wire_error(source: Dictionary,target: Dictionary) -> String:
	if source.is_empty() or source.kind not in OUTPUTS: return "Escolha um gerador ou interruptor"
	if target.is_empty() or target.kind not in INPUTS: return "Escolha um aparelho elétrico"
	if source.kind=="switch" and target.kind=="switch": return "Ligue o interruptor ao gerador"
	var gap: float=source.at.distance_to(target.at)
	if gap<0.1 or gap>RANGE: return "Distância máxima de 15 m"
	if target.has("wire_source"): return "Remova o fio anterior primeiro"
	return ""

static func connect_wire(pack: Dictionary,source: Dictionary,target: Dictionary,creative: bool) -> String:
	var error:=wire_error(source,target)
	if not error.is_empty(): return error
	if not creative and not CARRY.try_change(pack,{"wire":-1}): return "Molde fio de cobre na recicladora"
	target.wired=true
	target.wire_source=source.at
	target.wire_paid=not creative
	return "Fio instalado"

static func disconnect_wire(pack: Dictionary,item: Dictionary,drop: Callable) -> String:
	if not item.has("wire_source"): return "Sem fio de entrada"
	if item.get("wire_paid",false) and not CARRY.try_change(pack,{"wire":1}):
		if not drop.is_valid() or not drop.call({"wire":1}): return "Libere espaço para recuperar o fio"
	item.erase("wire_source")
	item.erase("wire_paid")
	return "Fio removido"

static func connection_lock(item: Dictionary,pieces: Array) -> String:
	if item.has("wire_source"): return "Retire o fio de entrada em B → Fios"
	for other in pieces:
		if other.get("wire_source",Vector3.INF)==item.at: return "Retire os fios dos destinos em B → Fios"
	return ""

# Old worlds keep their range-based devices until the first cable is fitted.
static func supply(device: Dictionary,pieces: Array) -> float:
	if not device.get("enabled",true): return 0.0
	if not device.get("wired",false) and device.kind in ["lamp","sprinkler"]:
		return available_time(device.at,pieces)
	var current:=device
	for hop in 2:
		if not current.has("wire_source"): return 0.0
		var source: Dictionary={}
		for item in pieces:
			if item.at==current.wire_source and item.kind in OUTPUTS:
				source=item
				break
		if source.is_empty() or current.at.distance_to(source.at)>RANGE: return 0.0
		if source.kind=="generator": return maxf(0.0,float(source.get("fuel_left",0)))
		if not source.get("enabled",true) or current.kind=="switch": return 0.0
		current=source
	return 0.0

static func valid_grid(rows: Variant,items: Array) -> bool:
	if not rows is Array or rows.size()>items.size(): return false
	var endpoints: Dictionary={}
	for item in items: endpoints[item[1]]={"kind":item[0],"at":item[1]}
	var seen: Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=5 or not row[4] is bool or not row[0] is Vector3 or not row[2] is bool or not row[3] is int: return false
		if row[3]<0 or row[3]>2 or seen.has(row[0]) or not endpoints.has(row[0]) or endpoints[row[0]].kind not in INPUTS: return false
		if not row[4] and (endpoints[row[0]].kind!="lamp" or row[1]!=null): return false
		seen[row[0]]=true
		if row[1]==null:
			if row[2]: return false
		elif not row[1] is Vector3 or not endpoints.has(row[1]) or not wire_error(endpoints[row[1]],endpoints[row[0]]).is_empty(): return false
	return true
