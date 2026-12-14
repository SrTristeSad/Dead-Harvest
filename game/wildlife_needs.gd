extends RefCounted
## Gameplay portions and nutrition for living bovines.
const FEED_KEYS := ["greens","carrot","tomato"]
const CAPACITY := 12
const FEED_GAIN := 40.0
const WATER_GAIN := 45.0
const MIN_PRODUCTION := 25.0
const SEEK_AT := 65.0
const DAMAGE_INTERVAL := 25.0
const RAIN_RATE := 0.08

static func cattle(model: String) -> bool:
	return model in ["Cow","Bull"]

static func well_fed(entry: Dictionary) -> bool:
	return float(entry.get("satiety",100.0))>=MIN_PRODUCTION and float(entry.get("hydration",100.0))>=MIN_PRODUCTION

static func level(value: float,delta: float,confined: bool,water: bool) -> float:
	var rate: float=0.15 if water else 0.10
	return clampf(value+maxf(delta,0.0)*(-rate if confined else 0.5),0.0,100.0)

static func accepts(kind: String,key: String) -> bool:
	return (kind=="trough_water" and key=="water") or (kind=="trough_feed" and key in FEED_KEYS)

static func supply_key(kind: String,stock: Dictionary) -> String:
	if kind=="trough_water": return "water" if int(stock.get("water",0))>0 else ""
	if kind=="trough_feed":
		for key in FEED_KEYS:
			if int(stock.get(key,0))>0: return key
	return ""

static func consume(kind: String,stock: Dictionary) -> bool:
	var key: String=supply_key(kind,stock)
	if key.is_empty(): return false
	stock[key]=int(stock[key])-1
	if int(stock[key])==0: stock.erase(key)
	return true

static func rain_fill(stock: Dictionary,partial: float,rain: float,delta: float,exposed: bool,capacity: int=CAPACITY,rate: float=RAIN_RATE) -> float:
	if int(stock.get("water",0))>=capacity: return 0.0
	if not exposed: return partial
	var amount: float=partial+clampf(rain,0.0,1.0)*maxf(delta,0.0)*rate
	var added: int=mini(floori(amount),capacity-int(stock.get("water",0)))
	if added>0: stock.water=int(stock.get("water",0))+added
	return 0.0 if int(stock.get("water",0))>=capacity else amount-float(added)
