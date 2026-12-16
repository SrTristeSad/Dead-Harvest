extends RefCounted
## Separate offline slots, with checked staging files and a previous valid snapshot.
## The first length-prefixed Variant is still the original schema-21 dictionary.
## A SHA-256 trailer protects newly written files; legacy store_var files remain readable.
const SAVE := "user://harvest_survival.save"
const BACKUP := "user://harvest_survival.backup"
const TEMP := "user://harvest_survival.tmp"
const WRITING := "user://harvest_survival.writing"
const MAX_BYTES := 32*1024*1024
const MAX_REVISION := 1000000000000
const MIN_SCHEMA := 9
const MAX_SCHEMA := 21
const WILDLIFE_STATE = preload("res://game/wildlife_state.gd")
const FISH_POPULATION = preload("res://game/fish_population.gd")
const SITE_SUPPLIES = preload("res://game/site_supplies.gd")
const SITE_DOOR = preload("res://game/site_door.gd")
const HOUSE_SALVAGE = preload("res://game/house_salvage.gd")
const SITE_NOTES = preload("res://game/site_notes.gd")
const WOUNDS = preload("res://game/wounds.gd")
const ILLNESS = preload("res://game/illness.gd")
const WATER_STATION = preload("res://game/water_station.gd")
const WATER_NETWORK = preload("res://game/water_network.gd")
const VEHICLE_CONDITION = preload("res://game/vehicle_survival.gd")

static func paths(creative: bool=false,id: String="") -> Array[String]:
	if not id.is_empty():
		if not id.is_valid_identifier(): return []
		var base: String="user://dh_"+("creative_" if creative else "survival_")+id
		return [base+".save",base+".tmp",base+".writing",base+".backup"]
	if creative:
		return ["user://harvest_creative.save","user://harvest_creative.tmp","user://harvest_creative.writing","user://harvest_creative.backup"]
	return [SAVE,TEMP,WRITING,BACKUP]

# Discover every verified generation, even if a crash left only a staging file.
# Names never become paths. The original single slot remains available in place.
static func list_worlds(creative: bool) -> Array[Dictionary]:
	var prefix: String="dh_"+("creative_" if creative else "survival_")
	var ids: Dictionary={"":true}
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(prefix) and file.get_extension() in ["save","tmp","writing","backup"]:
			var id:=file.get_basename().trim_prefix(prefix)
			if id.is_valid_identifier(): ids[id]=true
	var result: Array[Dictionary]=[]
	for id in ids:
		var files:=paths(creative,id)
		var slot:=inspect(files)
		if slot.present==0: continue
		var best: Dictionary=slot.best
		var record: Dictionary=best.get("record",{})
		var title:=str(record.get("slot_title","")).strip_edges().left(28)
		if title.is_empty(): title="Partida anterior" if id=="" else "Mundo "+str(record.get("seed",""))
		var path: String=best.get("path","")
		result.append({"id":id,"title":title,"seed":record.get("seed",0),"valid":not best.is_empty(),
			"modified":FileAccess.get_modified_time(path) if not path.is_empty() else 0,"recovery":path!=files[0]})
	result.sort_custom(func(a,b): return a.modified>b.modified)
	return result

static func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func point(value: Variant) -> bool:
	return value is Vector3 and value.is_finite()

static func fields(value: Variant,types: Array) -> bool:
	if not value is Array or value.size()<types.size(): return false
	for i in range(types.size()):
		if typeof(value[i])!=int(types[i]): return false
	return true

# Required fields match restore() and the historical schema-9 writer.
# Optional fields retain the defaults/migrations of the actual restore routines.
static func valid_record(record: Variant) -> bool:
	if not record is Dictionary: return false
	if not record.get("creative",false) is bool: return false
	if not record.get("version") is int or int(record.version)<MIN_SCHEMA or int(record.version)>MAX_SCHEMA: return false
	if not record.get("seed") is int or not point(record.get("at")): return false
	for key in ["time","yaw","seeds","crops","hunger","thirst","harvested"]:
		if not number(record.get(key)): return false
	if record.has("air") and (not number(record.air) or float(record.air)<0.0 or float(record.air)>30.0): return false
	if record.has("wildlife") and not WILDLIFE_STATE.valid(record.wildlife): return false
	if record.has("aquatic_fauna") and not FISH_POPULATION.valid_record(record.aquatic_fauna): return false
	var corpses: Variant=record.get("zombie_corpses",[])
	if not corpses is Array or corpses.size()>32: return false
	for item in corpses:
		if not item is Array or item.size()!=5 or not point(item[0]) or not number(item[1]): return false
		if item[2] not in ["common","runner","hunter","brute"] or not item[3] is int or int(item[3])<0 or int(item[3])>3: return false
		if not number(item[4]) or float(item[4])<=0.0 or float(item[4])>180.0: return false
	if not record.get("player") is Dictionary: return false
	var p: Dictionary=record.player
	var limits: Dictionary={"hygiene":100.0,"dirty_time":60.0,"contaminated":90.0}
	for key in limits:
		if p.has(key) and (not number(p[key]) or p[key]<0 or p[key]>limits[key]): return false
	if p.has(WOUNDS.KEY) and not WOUNDS.valid(p[WOUNDS.KEY]): return false
	if p.has(ILLNESS.KEY) and not ILLNESS.valid(p[ILLNESS.KEY]): return false
	for key in ["hp","iron","wood","food","xp","score","level","ammo","clip","legend_clip","stone","last_shot","reload_at","reload_duration","evolution_stage"]:
		if not number(p.get(key)): return false
	if not p.get("alive") is bool or not p.get("weapon") is String: return false
	if not p.get("perks") is Array: return false
	for key in ["owned_weapons","blueprints","tools","carry_slots","item_hotbar","mag_upgrades"]:
		if p.has(key) and not p[key] is Array: return false
	for key in ["skills","armor_reserve","carry_stacks","resource_overflow"]:
		if p.has(key) and not p[key] is Dictionary: return false
	for tool in p.get("tools",[]):
		if not tool is Dictionary or not tool.get("kind") is String: return false
		for key in ["id","tier","wear"]:
			if not number(tool.get(key)): return false
	for stack in p.get("carry_stacks",{}).values():
		if not stack is Dictionary or not stack.get("kind") is String or not number(stack.get("count")): return false
	for key in ["pieces","plots","camps","cars","ores","loot"]:
		if not record.get(key) is Array: return false
	for key in ["recovered_sites","traps"]:
		if record.has(key) and not record[key] is Array: return false
	for key in ["objectives","starter_guide","exploration_events","furniture","homestead","forage_cells","extra_seeds","extra_crops","resource_remaining","dormant_resources","planted_trees","site_doors"]:
		if record.has(key) and not record[key] is Dictionary: return false
	for item in record.pieces:
		if not fields(item,[TYPE_VECTOR2I,TYPE_INT,TYPE_INT,TYPE_INT,TYPE_INT]): return false
		if item.size()>8 and (not item[8] is int or int(item[8])<0 or int(item[8])>2): return false
		if item.size()>9 and (not number(item[9]) or float(item[9])<0.0 or float(item[9])>64.0): return false
	for item in record.plots:
		if not item is Array or item.size()<2 or not point(item[0]) or not number(item[1]): return false
	for at in record.camps:
		if not point(at): return false
	for item in record.cars:
		if not item is Array or item.size()<3 or not point(item[0]) or not number(item[1]) or not number(item[2]): return false
		if item.size()>3 and not number(item[3]): return false
		if item.size()>4 and not item[4] is Dictionary: return false
		if item.size()>5 and (not item[5] is int or int(item[5])<1 or int(item[5])>8): return false
		if item.size()>6 and (not item[6] is int or int(item[6])< -1 or int(item[6])>5): return false
		if item.size()>7 and not VEHICLE_CONDITION.valid_components(item[7]): return false
		if item.size()>8 and not VEHICLE_CONDITION.valid_modules(int(item[2]),item[8]): return false
		if item.size()>9 and (not item[9] is int or item[9] not in [-1,0,1]): return false
		if item.size()>10 and (not item[10] is int or item[10]<0 or item[10]>100): return false
		if item.size()>11 and (not item[11] is bool or (item[11] and item[10]!=0)): return false
	for item in record.ores:
		if point(item): continue
		if not item is Array or item.size()!=2 or not point(item[0]) or item[1] not in ["ore","coal","copper"]: return false
	var removed: Variant=record.get("house_salvage",[])
	if not HOUSE_SALVAGE.valid_record(removed): return false
	for item in record.loot:
		if not item is Array or item.size()<4 or not point(item[0]) or not item[1] is Dictionary or not number(item[2]) or not item[3] is bool: return false
		if item.size()>6 and (not item[6] is String or (item[6]!="" and (not item[3] or not SITE_SUPPLIES.valid_kind(item[6])))): return false
		if item.size()>7:
			if not item[7] is int or int(item[7])< -1 or int(item[7])>31: return false
			if int(item[7])>=0 and (not item[3] or not item[4] is int or int(item[4])<0 or item[6]==""): return false
			if int(item[7])>=0 and HOUSE_SALVAGE.key_for(item[4],item[7]) in removed: return false
	for item in record.get("traps",[]):
		if not item is Array or item.size()<2 or not point(item[0]): return false
	if record.get("posture","stand") not in ["stand","crouch","crawl"]: return false
	if not SITE_NOTES.valid_record(record.get("site_notes",[])): return false
	for value in record.get("site_doors",{}).values():
		if not SITE_DOOR.valid_record(value): return false
	var furniture: Dictionary=record.get("furniture",{})
	if not furniture.get("pieces",[]) is Array: return false
	for item in furniture.get("pieces",[]):
		if not item is Array or item.size()<3 or not item[0] is String or not point(item[1]) or not item[2] is Dictionary: return false
		if item.size()>=5 and (not number(item[3]) or not number(item[4])): return false
		if item.size()>=8 and not number(item[6]): return false
		if item.size()>8 and (not item[8] is int or int(item[8])<0 or int(item[8])>3): return false
		if item.size()>9 and (not number(item[9]) or float(item[9])<0.0 or float(item[9])>=1.0): return false
		if item[0]=="furnace" and item.size()>5 and str(item[5]).begins_with("liquid_"):
			if item[5] not in ["liquid_iron","liquid_steel","liquid_copper"] or int(item[4])<1 or int(item[4])>12 or float(item[3])<0 or float(item[3])>16: return false
		if item[0]=="water_station" and not WATER_STATION.valid_saved(item): return false
		if item[0]=="sprinkler":
			for key in item[2]:
				if key!="water" or not item[2][key] is int or item[2][key]<0 or item[2][key]>WATER_NETWORK.SPRINKLER_CAPACITY: return false
			if item.size()>=5 and (float(item[3])<0.0 or float(item[3])>WATER_NETWORK.WATER_SECONDS): return false
		if item[0] in ["trough_feed","trough_water","rain_collector","water_tank","pump","shower"]:
			var total: int=0
			for key in item[2]:
				if (key not in ["greens","carrot","tomato"] if item[0]=="trough_feed" else key!="water") or not item[2][key] is int or int(item[2][key])<0: return false
				total+=int(item[2][key])
			if total>(WATER_NETWORK.TANK_CAPACITY if item[0]=="water_tank" else (36 if item[0]=="rain_collector" else 12)): return false
	if not preload("res://game/power.gd").valid_grid(furniture.get("grid",[]),furniture.get("pieces",[])): return false
	if furniture.has("water_links") and not WATER_NETWORK.valid_links(furniture.water_links,furniture.get("pieces",[])): return false
	var homestead: Dictionary=record.get("homestead",{})
	if not homestead.get("pens",[]) is Array: return false
	for item in homestead.get("pens",[]):
		if not item is Array or item.size()!=4 or not point(item[0]) or not number(item[1]) or not number(item[2]) or not number(item[3]): return false
	for key in ["dormant_resources","planted_trees"]:
		for item in record.get(key,{}).values():
			if not item is Dictionary or not point(item.get("at")) or not item.get("kind") is String: return false
			if item.has("shape") and not item.shape is Dictionary: return false
	return true

static func digest(payload: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256)!=OK: return PackedByteArray()
	if context.update(payload)!=OK: return PackedByteArray()
	return context.finish()

# No object deserialization. Verify length and checksum before decoding new files.
static func read_candidate(path: String) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null: return {}
	var length: int=file.get_length()
	if length<8 or length>MAX_BYTES: return {}
	var size: int=file.get_32()
	if size<4 or size>MAX_BYTES-4 or length<4+size: return {}
	var extra: int=length-4-size
	if extra!=0 and extra!=32: return {}
	var payload: PackedByteArray=file.get_buffer(size)
	if payload.size()!=size: return {}
	if extra==32 and file.get_buffer(32)!=digest(payload): return {}
	# Variant type in the low 16 bits; the saved root must be a dictionary.
	if (payload.decode_u32(0)&0xffff)!=TYPE_DICTIONARY: return {}
	var record: Variant=bytes_to_var(payload)
	if not valid_record(record): return {}
	var revision: Variant=record.get("save_revision",0)
	if not revision is int or revision<0 or revision>MAX_REVISION: return {}
	if (extra==32)!=(revision>0): return {}
	return {"record":record,"revision":revision,"path":path,"checked":extra==32}

# Older saves have no mode marker and always belong to survival.
static func matches_slot(record: Dictionary,slot_paths: Array[String]) -> bool:
	if slot_paths==paths(true) or slot_paths[0].begins_with("user://dh_creative_"): return record.get("creative",false)
	if slot_paths==paths() or slot_paths[0].begins_with("user://dh_survival_"): return not record.get("creative",false)
	return true # Custom paths used by isolated recovery tests.

# Newest verified revision wins. For legacy ties retain the primary-first rule.
# A validated temporary file can recover an interrupted promotion.
static func inspect(slot_paths: Array[String]=paths()) -> Dictionary:
	var best: Dictionary={}
	var present: int=0
	var rejected: int=0
	for path in slot_paths:
		if not FileAccess.file_exists(path): continue
		present+=1
		var candidate: Dictionary=read_candidate(path)
		if candidate.is_empty() or not matches_slot(candidate.record,slot_paths):
			rejected+=1
			continue
		if best.is_empty() or int(candidate.revision)>int(best.revision): best=candidate
	return {"best":best,"present":present,"rejected":rejected}

static func write_candidate(path: String,record: Dictionary) -> Error:
	if not valid_record(record) or not record.get("save_revision") is int or int(record.save_revision)<=0: return ERR_INVALID_DATA
	var payload: PackedByteArray=var_to_bytes(record)
	if payload.size()+36>MAX_BYTES: return ERR_OUT_OF_MEMORY
	var checksum: PackedByteArray=digest(payload)
	if checksum.size()!=32: return ERR_CANT_CREATE
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file==null: return FileAccess.get_open_error()
	file.store_32(payload.size())
	file.store_buffer(payload)
	file.store_buffer(checksum)
	file.flush()
	var result: Error=file.get_error()
	file.close()
	if result!=OK: return result
	var verified: Dictionary=read_candidate(path)
	if verified.is_empty() or int(verified.revision)!=int(record.save_revision): return ERR_FILE_CORRUPT
	return OK

# Paths are injectable for isolated failure/recovery tests.
# Never remove the only verified previous copy. A failed promotion leaves the new
# verified staging file discoverable. No in-place overwrite of the primary.
static func save(record: Dictionary,slot_paths: Array[String]=paths()) -> Dictionary:
	if slot_paths.size()!=4 or not valid_record(record) or not matches_slot(record,slot_paths): return {"ok":false,"message":"Dados inválidos; salvamento anterior preservado."}
	var primary: String=slot_paths[0]
	var temporary: String=slot_paths[1]
	var alternate: String=slot_paths[2]
	var backup: String=slot_paths[3]
	var best: Dictionary=inspect(slot_paths).best
	var revision: int=1 if best.is_empty() else int(best.revision)+1
	if revision>MAX_REVISION: return {"ok":false,"message":"Limite de revisão do salvamento."}
	var staging: String=alternate if best.get("path","")==temporary else temporary
	var pending: Dictionary=record.duplicate(true)
	pending.save_revision=revision
	var result: Error=write_candidate(staging,pending)
	if result!=OK: return {"ok":false,"message":"Falha ao gravar/verificar temporário; cópia anterior preservada."}
	if not best.is_empty() and best.path!=backup:
		# Only replace the backup using a validated previous snapshot, not
		# blindly the primary. Both the old source and new staging still exist.
		if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup)!=OK:
			return {"ok":false,"message":"Não foi possível preparar backup; temporário recuperável."}
		if DirAccess.copy_absolute(str(best.path),backup)!=OK:
			return {"ok":false,"message":"Falha ao copiar backup; temporário recuperável."}
		var checked: Dictionary=read_candidate(backup)
		if checked.is_empty() or int(checked.revision)!=int(best.revision):
			return {"ok":false,"message":"Falha ao verificar backup; temporário recuperável."}
	if FileAccess.file_exists(primary) and DirAccess.remove_absolute(primary)!=OK:
		return {"ok":false,"message":"Arquivo principal bloqueado; temporário recuperável."}
	if DirAccess.rename_absolute(staging,primary)!=OK:
		return {"ok":false,"message":"Falha ao publicar salvamento; temporário recuperável."}
	var confirmed: Dictionary=read_candidate(primary)
	if confirmed.is_empty() or int(confirmed.revision)!=revision:
		return {"ok":false,"message":"Falha ao verificar arquivo principal; backup preservado."}
	# Keep previous valid snapshot; obsolete staging copies can be removed only now.
	for path in [temporary,alternate]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	return {"ok":true,"revision":revision,"message":"Mundo salvo"}
