extends RefCounted
## Optional versioned save block, with a whitelist of original models.
const HARVEST = preload("res://game/wildlife_harvest.gd")
const ECOLOGY = preload("res://game/wildlife_ecology.gd")
const BREEDING = preload("res://game/wildlife_breeding.gd")
const DAIRY = preload("res://game/wildlife_dairy.gd")
const HUSBANDRY = preload("res://game/wildlife_husbandry.gd")
const NEEDS = preload("res://game/wildlife_needs.gd")
const MAX_ANIMALS := 128
const MODELS := {
	"Deer":["deer",1.25], "Stag":["deer",1.55], "Wolf":["wolf",0.85],
	"Fox":["fox",0.55], "Cow":["cow",1.45], "Bull":["bull",1.55],
	"Horse":["horse",1.65], "Horse_White":["horse",1.65], "Donkey":["donkey",1.2],
	"Alpaca":["alpaca",1.35], "Husky":["dog",0.65], "ShibaInu":["dog",0.48]
}

static func height_for(model: String, juvenile: bool) -> float:
	if not MODELS.has(model): return 0.0
	return 0.75 if juvenile and model in ["Cow","Bull"] else float(MODELS[model][1])

static func max_health(model: String, juvenile: bool) -> int:
	return 30 if juvenile else roundi(45.0+height_for(model,false)*25.0)

static func make_record(id: int, model: String, infected: bool, at: Vector3, juvenile: bool=false, mother_id: int=0) -> Dictionary:
	return {"id":id,"model":model,"infected":infected,"juvenile":juvenile,"at":at,"yaw":0.0,"hp":max_health(model,juvenile),"mother_id":mother_id,"dead":false,"corpse_time":0.0,"remaining":{},"incubation":0.0,"hunt_rest":0.0,"growth_age":0.0,"gestation":0.0,"breed_rest":0.0,"milk_rest":0.0,"trust":0,"feed_rest":0.0,"satiety":100.0,"hydration":100.0,"deprivation":0.0}

static func finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	if value.get("version")!=1 or not value.get("animals") is Array: return false
	var next_id: Variant=value.get("next_id")
	if not next_id is int or next_id<1 or next_id>1000000000: return false
	var entries: Array=value.animals
	if entries.size()>MAX_ANIMALS: return false
	var ids: Dictionary={}
	for item in entries:
		if not item is Dictionary: return false
		var id: Variant=item.get("id")
		if not id is int or id<1 or id>=next_id or ids.has(id): return false
		var model: Variant=item.get("model")
		if not model is String or not MODELS.has(model): return false
		for key in ["infected","juvenile","dead"]:
			if not item.get(key) is bool: return false
		if item.juvenile and model not in ["Cow","Bull"]: return false
		var at: Variant=item.get("at")
		if not at is Vector3 or not at.is_finite(): return false
		if not finite_number(item.get("yaw")) or not finite_number(item.get("corpse_time")): return false
		if not item.get("hp") is int or int(item.hp)<0 or int(item.hp)>max_health(str(model),bool(item.juvenile)): return false
		if bool(item.dead)!=(int(item.hp)==0): return false
		if not item.get("mother_id") is int or int(item.mother_id)<0 or int(item.mother_id)==int(id): return false
		if not item.juvenile and int(item.mother_id)!=0: return false
		var remaining: Variant=item.get("remaining")
		if not remaining is Dictionary: return false
		for key in ["incubation","hunt_rest"]:
			if not finite_number(item.get(key,0.0)): return false
		var incubation: float=float(item.get("incubation",0.0))
		var rest: float=float(item.get("hunt_rest",0.0))
		if incubation<0.0 or incubation>ECOLOGY.INCUBATION_SECONDS or rest<0.0 or rest>ECOLOGY.HUNT_REST_SECONDS: return false
		if (item.infected or item.dead) and (incubation>0.0 or rest>0.0): return false
		for key in ["growth_age","gestation","breed_rest"]:
			if not finite_number(item.get(key,0.0)): return false
		var age: float=float(item.get("growth_age",0.0))
		var gestation: float=float(item.get("gestation",0.0))
		var breed_rest: float=float(item.get("breed_rest",0.0))
		if age<0.0 or age>BREEDING.MATURITY_SECONDS or gestation<0.0 or gestation>BREEDING.GESTATION_SECONDS or breed_rest<0.0 or breed_rest>BREEDING.REST_SECONDS: return false
		if (not item.juvenile or item.dead) and age>0.0: return false
		if (item.juvenile or model!="Cow" or item.infected or item.dead) and (gestation>0.0 or breed_rest>0.0): return false
		if gestation>0.0 and (incubation>0.0 or breed_rest>0.0): return false
		if not finite_number(item.get("milk_rest",0.0)): return false
		var milk_rest: float=float(item.get("milk_rest",0.0))
		if milk_rest<0.0 or milk_rest>DAIRY.MILK_INTERVAL: return false
		if (item.juvenile or model!="Cow" or item.infected or item.dead or incubation>0.0) and milk_rest>0.0: return false
		var trust: Variant=item.get("trust",0)
		var feed_rest: Variant=item.get("feed_rest",0.0)
		if not trust is int or trust<0 or trust>HUSBANDRY.TRUST_MAX or not finite_number(feed_rest) or float(feed_rest)<0.0 or float(feed_rest)>HUSBANDRY.FEED_REST: return false
		if not HUSBANDRY.eligible(item) and (trust>0 or float(feed_rest)>0.0): return false
		for key in ["satiety","hydration"]:
			var value_at: Variant=item.get(key,100.0)
			if not finite_number(value_at) or float(value_at)<0.0 or float(value_at)>100.0: return false
		var deprivation: Variant=item.get("deprivation",0.0)
		if not finite_number(deprivation) or float(deprivation)<0.0 or float(deprivation)>=NEEDS.DAMAGE_INTERVAL: return false
		if (item.dead or item.infected or not NEEDS.cattle(str(model))) and float(deprivation)>0.0: return false
		var seconds: float=float(item.corpse_time)
		if item.dead:
			if seconds<=0.0 or seconds>HARVEST.CORPSE_SECONDS: return false
			var maximum: Dictionary=HARVEST.resources(str(MODELS[model][0]),bool(item.infected),bool(item.juvenile))
			for key in remaining:
				if not maximum.has(key) or not remaining[key] is int or remaining[key]<=0 or remaining[key]>maximum[key]: return false
		elif seconds!=0.0 or not remaining.is_empty(): return false
		ids[id]=item
	var linked: Dictionary={}
	for item in entries:
		var mother_id: int=int(item.mother_id)
		if mother_id==0: continue
		if not ids.has(mother_id) or linked.has(mother_id): return false
		var mother: Dictionary=ids[mother_id]
		if mother.model!="Cow" or mother.juvenile: return false
		linked[mother_id]=true
	return true

static func orphan_missing(entries: Array) -> void:
	var ids: Dictionary={}
	for item in entries: ids[int(item.id)]=true
	for item in entries:
		if not ids.has(int(item.mother_id)): item.mother_id=0
