extends RefCounted
## Fictional game treatment; no resources generated without a paid batch.
const CARRY = preload("res://game/carry_slots.gd")
const COST := {"water":4,"coal":1,"cloth":1,"wood":1}
const BUILD_COST := {"wood":12,"iron":8,"stone":6}
const CAPACITY := 24
const RAW_CAPACITY := 12
const BATCH := 4
const DURATION := 16.0

static func start(pack: Dictionary,item: Dictionary) -> String:
	if not pack.get("alive",false): return "Jogador indisponível"
	if int(item.get("smelt_output",0))>0: return "Tratamento em andamento"
	if int(item.stock.get("clean_water",0))+BATCH>CAPACITY: return "Retire água potável primeiro"
	var changes: Dictionary={}
	for key in COST: changes[key]=-int(COST[key])
	var supplied: int=mini(BATCH,int(item.stock.get("water",0)))
	if supplied==BATCH: changes.erase("water")
	else: changes.water=-(BATCH-supplied)
	if not CARRY.try_change(pack,changes): return "Requer 4 água bruta, 1 carvão, 1 tecido e 1 madeira"
	if supplied>0: item.stock.water=int(item.stock.water)-supplied
	item.smelt_left=DURATION
	item.smelt_output=BATCH
	return "Filtrando e fervendo água"

static func advance(item: Dictionary,dt: float) -> bool:
	if int(item.get("smelt_output",0))<=0 or dt<=0.0 or not is_finite(dt): return false
	item.smelt_left=maxf(0.0,float(item.smelt_left)-dt)
	if float(item.smelt_left)>0.0: return false
	var amount: int=int(item.smelt_output)
	if int(item.stock.get("clean_water",0))+amount>CAPACITY: return false
	item.stock.clean_water=int(item.stock.get("clean_water",0))+amount
	item.smelt_output=0
	return true

static func valid_saved(row: Array) -> bool:
	if row.size()<9: return false
	var stock: Dictionary=row[2]
	if stock.keys().any(func(key): return key not in ["clean_water","water"]): return false
	var raw: Variant=stock.get("water",0)
	if not raw is int or raw<0 or raw>RAW_CAPACITY: return false
	var amount: Variant=stock.get("clean_water",0)
	if not amount is int or amount<0 or amount>CAPACITY: return false
	if not row[4] is int or row[4] not in [0,BATCH]: return false
	if float(row[3])<0.0 or float(row[3])>DURATION: return false
	return amount+int(row[4])<=CAPACITY and (float(row[3])==0.0 if int(row[4])==0 else true)
