extends RefCounted
## Abstract game fuel and cargo. No simulation while the game is closed.
const TANK := 100.0
const INITIAL_FUEL := 40.0
const CAN_VALUE := 25.0
const BURN_RATE := 0.4
const CAPACITIES := [120, 100, 360]
# Simplified automatic transmission. The existing 13 m/s arcade physics
# stays authoritative; gear hysteresis and wheel speed drive engine RPM.
const IDLE_RPM: float=850.0
const REDLINE_RPM: float=6000.0
const SHIFT_UP := [3.6,7.1,10.4]
const SHIFT_DOWN := [2.7,6.0,9.2]
const GEAR_SPEED := [4.2,7.8,11.2,15.0]

static func transmission_reset() -> Dictionary:
	return {"gear":0,"rpm":0.0}

static func gear_label(gear: int) -> String:
	if gear<0: return "R"
	if gear==0: return "N"
	return str(clampi(gear,1,4))

static func transmission_step(previous: Dictionary,signed_speed: float,throttle: float,running: bool,dt: float) -> Dictionary:
	if not running: return transmission_reset()
	var speed: float=absf(signed_speed) if is_finite(signed_speed) else 0.0
	var input: float=clampf(throttle,-1.0,1.0) if is_finite(throttle) else 0.0
	var gear: int=clampi(int(previous.get("gear",0)),-1,4)
	# Direction follows actual motion until nearly stopped: pressing reverse
	# while rolling forwards must not announce reverse prematurely.
	if speed>0.25 and signed_speed<0.0:
		gear=-1
	elif speed<=0.25 and input< -0.05:
		gear=-1
	elif speed<=0.25 and absf(input)<=0.05:
		gear=0
	else:
		gear=clampi(gear,1,4)
		while gear<4 and speed>=float(SHIFT_UP[gear-1]):
			gear+=1
		while gear>1 and speed<float(SHIFT_DOWN[gear-2]):
			gear-=1
	var target: float=IDLE_RPM
	if gear!=0:
		var reference: float=13.0 if gear==-1 else float(GEAR_SPEED[gear-1])
		var load: float=absf(input) if float(gear)*input>0.0 else 0.0
		target=clampf(IDLE_RPM+speed/reference*4200.0+load*550.0,IDLE_RPM,REDLINE_RPM)
	var rpm: float=float(previous.get("rpm",0.0))
	if not is_finite(rpm) or rpm<IDLE_RPM: rpm=IDLE_RPM
	rpm=move_toward(clampf(rpm,IDLE_RPM,REDLINE_RPM),target,maxf(dt,0.0)*6500.0)
	return {"gear":gear,"rpm":rpm}


# Independent persistent component condition, not fuel quantity or salvage progress.
const COMPONENT_KEYS := ["engine","battery","tank","tire_fl","tire_fr","tire_rl","tire_rr"]
const COMPONENT_NAMES := ["Motor","Bateria","Tanque","Pneu DE","Pneu DD","Pneu TE","Pneu TD"]

static func components_default() -> Dictionary:
	var result: Dictionary={}
	for key in COMPONENT_KEYS: result[key]=100.0
	return result

static func valid_components(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in value:
		if key not in COMPONENT_KEYS: return false
		var condition: Variant=value[key]
		if not (condition is int or condition is float) or not is_finite(float(condition)): return false
		if float(condition)<0.0 or float(condition)>100.0: return false
	return true

static func clean_components(value: Variant) -> Dictionary:
	var result: Dictionary=components_default()
	if not value is Dictionary: return result
	for key in COMPONENT_KEYS:
		var condition: Variant=value.get(key,100.0)
		if (condition is int or condition is float) and is_finite(float(condition)):
			result[key]=clampf(float(condition),0.0,100.0)
	return result

static func degrade(state: Dictionary,key: String,amount: float) -> void:
	state[key]=maxf(0.0,float(state[key])-maxf(0.0,amount))

static func component_start(previous: Dictionary) -> Dictionary:
	var state: Dictionary=clean_components(previous)
	degrade(state,"battery",0.15)
	return state

# Distance is measured by actual displacement; collisions are supplied once
# per new contact, not every physics tick. All results remain in [0,100].
# Mechanical penalties are evaluated separately from condition changes.
static func component_step(previous: Dictionary,meters: float,throttle: float,running: bool,dt: float,impact: float=0.0,normal: Vector3=Vector3.ZERO) -> Dictionary:
	var state: Dictionary=clean_components(previous)
	var travel: float=absf(meters) if is_finite(meters) else 0.0
	var elapsed: float=maxf(0.0,dt) if is_finite(dt) else 0.0
	var load: float=clampf(absf(throttle),0.0,1.0) if is_finite(throttle) else 0.0
	if running: degrade(state,"engine",elapsed*(0.002+load*0.010))
	for key in ["tire_fl","tire_fr","tire_rl","tire_rr"]:
		degrade(state,key,travel*0.003)
	if not is_finite(impact) or impact<3.0 or not normal.is_finite(): return state
	var damage: float=minf(18.0,(impact-3.0)*1.5)
	if absf(normal.x)>absf(normal.z):
		var side: String="l" if normal.x>0.0 else "r"
		degrade(state,"tire_f"+side,damage)
		degrade(state,"tire_r"+side,damage*0.6)
	elif normal.z>0.0:
		degrade(state,"engine",damage)
		degrade(state,"battery",damage*0.35)
		degrade(state,"tire_fl",damage*0.25)
		degrade(state,"tire_fr",damage*0.25)
	elif normal.z<0.0:
		degrade(state,"tank",damage)
		degrade(state,"tire_rl",damage*0.25)
		degrade(state,"tire_rr",damage*0.25)
	return state

# Field repairs use resources already present in the survival economy.
# Replacement with recovered inventory parts is a separate operation.
const REPAIR_GAIN: float=25.0
const REPAIR_COSTS := {
	"engine":{"iron":2,"steel":1},
	"battery":{"iron":1,"copper":2},
	"tank":{"iron":2},
	"tire_fl":{"hide":1,"cloth":1},
	"tire_fr":{"hide":1,"cloth":1},
	"tire_rl":{"hide":1,"cloth":1},
	"tire_rr":{"hide":1,"cloth":1}
}

static func repair_quote(previous: Dictionary,key: String) -> Dictionary:
	if not REPAIR_COSTS.has(key): return {}
	var state: Dictionary=clean_components(previous)
	var before: float=float(state[key])
	if before>=100.0: return {}
	var after: float=minf(100.0,before+REPAIR_GAIN)
	return {"before":before,"after":after,"cost":REPAIR_COSTS[key].duplicate(true)}

static func can_repair(pack: Dictionary,quote: Dictionary) -> bool:
	if not bool(pack.get("alive",false)) or quote.is_empty(): return false
	for key in quote.cost:
		if int(pack.get(key,0))<int(quote.cost[key]): return false
	return true

# All checks precede payment. Only the selected component changes.
# Return an empty result on failure; no material or vehicle state is altered.
static func repair_component(pack: Dictionary,previous: Dictionary,key: String) -> Dictionary:
	var quote: Dictionary=repair_quote(previous,key)
	if not can_repair(pack,quote): return {}
	var state: Dictionary=clean_components(previous)
	for resource in quote.cost:
		pack[resource]=int(pack.get(resource,0))-int(quote.cost[resource])
	state[key]=float(quote.after)
	return state

# Recovered parts are standardized serviceable spares, not a second copy of
# the donor's persistent component. A destroyed donor cannot pay out again.
const SPARE_CONDITION: float=90.0
const SPARE_KEYS := {"engine":"part_vehicle_engine","battery":"part_vehicle_battery","tank":"part_vehicle_tank","tire_fl":"part_vehicle_tire","tire_fr":"part_vehicle_tire","tire_rl":"part_vehicle_tire","tire_rr":"part_vehicle_tire"}

static func spare_reward(previous: Dictionary) -> Dictionary:
	var state: Dictionary=clean_components(previous)
	var result: Dictionary={}
	for key in COMPONENT_KEYS:
		if float(state[key])<SPARE_CONDITION: continue
		var spare: String=SPARE_KEYS[key]
		result[spare]=int(result.get(spare,0))+1
	return result

static func replacement_quote(previous: Dictionary,key: String) -> Dictionary:
	if not SPARE_KEYS.has(key): return {}
	var state: Dictionary=clean_components(previous)
	var before: float=float(state[key])
	if before>=SPARE_CONDITION: return {}
	return {"before":before,"after":SPARE_CONDITION,"cost":{SPARE_KEYS[key]:1}}

static func replace_component(pack: Dictionary,previous: Dictionary,key: String) -> Dictionary:
	var quote: Dictionary=replacement_quote(previous,key)
	if not can_repair(pack,quote): return {}
	var state: Dictionary=clean_components(previous)
	var spare: String=SPARE_KEYS[key]
	pack[spare]=int(pack.get(spare,0))-1
	state[key]=SPARE_CONDITION
	return state

static func component_summary(previous: Dictionary) -> String:
	var state: Dictionary=clean_components(previous)
	var parts:=PackedStringArray()
	for i in range(COMPONENT_KEYS.size()):
		parts.append("%s %d%%" % [COMPONENT_NAMES[i],ceili(float(state[COMPONENT_KEYS[i]]))])
	return "  |  ".join(parts)

static func component_warning(previous: Dictionary) -> String:
	var state: Dictionary=clean_components(previous)
	var lowest: float=26.0
	var name: String=""
	for i in range(COMPONENT_KEYS.size()):
		var condition: float=float(state[COMPONENT_KEYS[i]])
		if condition<lowest:
			lowest=condition
			name=COMPONENT_NAMES[i]
	if lowest>25.0: return ""
	return "%s: %d%%" % [name,ceili(lowest)]

# Arcade mechanical model. Intact vehicles retain their original handling.
const START_BATTERY_MIN: float=5.0
const LEAK_THRESHOLD: float=40.0
const MAX_LEAK_PER_SECOND: float=0.24

static func can_start(previous: Dictionary,fuel: float) -> bool:
	var state: Dictionary=clean_components(previous)
	return fuel>0.0 and float(state.engine)>0.0 and float(state.battery)>=START_BATTERY_MIN

static func running_after_start(previous: Dictionary,fuel: float,started: bool) -> bool:
	# Battery failure prevents restarting, not an already running engine.
	return started and fuel>0.0 and float(clean_components(previous).engine)>0.0

static func electrical_available(previous: Dictionary) -> bool:
	return float(clean_components(previous).battery)>0.0

static func mechanical_profile(previous: Dictionary) -> Dictionary:
	var state: Dictionary=clean_components(previous)
	var engine: float=float(state.engine)
	var left: float=(float(state.tire_fl)+float(state.tire_rl))*0.5
	var right: float=(float(state.tire_fr)+float(state.tire_rr))*0.5
	var weakest: float=minf(minf(float(state.tire_fl),float(state.tire_fr)),minf(float(state.tire_rl),float(state.tire_rr)))
	var power: float=clampf(engine/60.0,0.0,1.0)
	var grip: float=lerpf(0.45,1.0,clampf(weakest/65.0,0.0,1.0))
	var pull: float=clampf((right-left)/100.0,-1.0,1.0)*0.32
	var leak: float=MAX_LEAK_PER_SECOND*clampf((LEAK_THRESHOLD-float(state.tank))/LEAK_THRESHOLD,0.0,1.0)
	return {"power":power,"grip":grip,"pull":pull,"leak":leak}

static func fuel_with_leak(fuel: float,previous: Dictionary,dt: float) -> float:
	if not is_finite(fuel): return 0.0
	var elapsed: float=maxf(0.0,dt) if is_finite(dt) else 0.0
	return maxf(0.0,clampf(fuel,0.0,TANK)-float(mechanical_profile(previous).leak)*elapsed)

static func driving_warning(previous: Dictionary,fuel: float,started: bool) -> String:
	var state: Dictionary=clean_components(previous)
	if float(state.engine)<=0.0: return "Motor avariado"
	if not started and fuel>0.0 and float(state.battery)<START_BATTERY_MIN: return "Bateria sem partida"
	if float(state.tank)<LEAK_THRESHOLD and fuel>0.0: return "Vazamento de combustível"
	if minf(minf(float(state.tire_fl),float(state.tire_fr)),minf(float(state.tire_rl),float(state.tire_rr)))<=25.0: return "Pneu crítico: perda de aderência"
	if float(state.engine)<60.0: return "Potência reduzida"
	return component_warning(state)

# Pickup deck: two longitudinal mounting bays. The bed spans both.
const MODULE_SLOTS := ["front","rear"]
const MODULE_KINDS := ["chest","table","bed"]
const MODULE_LABELS := {"chest":"Baú","table":"Mesa","bed":"Cama"}
const MODULE_CHEST_CAPACITY: int=80

static func valid_modules(kind: int,value: Variant) -> bool:
	if not value is Dictionary: return false
	if kind!=2: return value.is_empty()
	for slot in value:
		if slot not in MODULE_SLOTS or not value[slot] is String or value[slot] not in MODULE_KINDS: return false
		if value[slot]=="bed" and (slot!="front" or value.size()!=1): return false
	return true

static func can_mount(kind: int,previous: Dictionary,slot: String,module: String) -> bool:
	if kind!=2 or not valid_modules(kind,previous) or slot not in MODULE_SLOTS or module not in MODULE_KINDS: return false
	if previous.has(slot) or previous.get("front","")=="bed": return false
	if module=="bed": return slot=="front" and previous.is_empty()
	return true

static func capacity(kind: int,modules: Dictionary={}) -> int:
	var result: int=CAPACITIES[clampi(kind,0,CAPACITIES.size()-1)]
	if valid_modules(kind,modules):
		for module in modules.values():
			if module=="chest": result+=MODULE_CHEST_CAPACITY
	return result

static func can_unmount(kind: int,previous: Dictionary,slot: String,cargo_units: int) -> bool:
	if not valid_modules(kind,previous) or not previous.has(slot): return false
	var remaining: Dictionary=previous.duplicate(true)
	remaining.erase(slot)
	return cargo_units<=capacity(kind,remaining)

static func module_anchor(dimensions: Vector3,slot: String,module: String) -> Vector3:
	# Vehicle art faces +Z. All mounts stay behind the cabin, in local space.
	var along: float=-0.25 if module=="bed" else (-0.135 if slot=="front" else -0.365)
	return Vector3(0,dimensions.y*0.56,dimensions.z*along)

static func module_scale(dimensions: Vector3,module: String,model_size: Vector3) -> float:
	var length: float=dimensions.z*(0.46 if module=="bed" else 0.21)
	return minf(1.0,minf(dimensions.x*0.82/maxf(model_size.x,0.001),length/maxf(model_size.z,0.001)))


static func fuel_after(fuel: float, throttle: float, dt: float) -> float:
	return maxf(0.0,clampf(fuel,0.0,TANK)-clampf(absf(throttle),0.0,1.0)*maxf(dt,0.0)*BURN_RATE)

static func refuel(pack: Dictionary, fuel: float) -> float:
	fuel=clampf(fuel,0.0,TANK)
	if not bool(pack.get("alive",false)) or int(pack.get("fuel",0))<=0 or fuel>TANK-CAN_VALUE: return fuel
	pack.fuel=int(pack.fuel)-1
	return fuel+CAN_VALUE

# Abstract salvage economy: a car can be dismantled once, with finite yield.
const SALVAGE_HITS := [6,5,8]
const SALVAGE_REWARDS := [
	{"iron":12,"steel":2,"copper":1,"glass":4},
	{"iron":10,"steel":2,"copper":1,"glass":3},
	{"iron":18,"steel":3,"copper":2,"glass":5}
]

static func salvage_hits(kind: int) -> int:
	return SALVAGE_HITS[clampi(kind,0,SALVAGE_HITS.size()-1)]

static func salvage_reward(kind: int, rank: int=0) -> Dictionary:
	var reward: Dictionary=SALVAGE_REWARDS[clampi(kind,0,SALVAGE_REWARDS.size()-1)].duplicate()
	reward.iron+=2*maxi(0,rank)
	return reward
