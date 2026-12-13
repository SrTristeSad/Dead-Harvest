extends RefCounted
## Slot bindings. Item identifiers refer to tools in the current saved world.
const PATH := "user://hotbar.cfg"
const DEFAULTS := ["item:1","item:2","weapon","build","eat","farm","fish","light"]
const ACTIONS := ["empty","axe","tool","weapon","build","eat","farm","fish","forage","light","craft_menu","bench","drink","trap","camp","replant","reload","chicken","chest","furnace"]
const NAMES := {"empty":"Vazio","axe":"Machado (melhor)","tool":"Picareta (melhor)","weapon":"Arma","build":"Construir","eat":"Comer","farm":"Plantar / colher","fish":"Pescar","forage":"Buscar sementes","light":"Lanterna","craft_menu":"Fabricação básica","bench":"Bancada","drink":"Beber água","trap":"Armadilha","camp":"Fogueira","replant":"Plantar árvore","reload":"Recarregar","chicken":"Galinhas","chest":"Baú","furnace":"Fornalha"}

static func valid(action: String) -> bool:
	return action in ACTIONS or (action.begins_with("item:") and action.trim_prefix("item:").is_valid_int() and int(action.trim_prefix("item:"))>0)

static func normalize(raw: Variant) -> Array[String]:
	var result: Array[String]=[]
	var values: Array=raw if raw is Array else []
	for i in range(DEFAULTS.size()):
		var value: String=str(values[i]) if i<values.size() else ""
		if not valid(value) or (value!="empty" and value in result): value=""
		result.append(value)
	for i in range(result.size()):
		if result[i]!="": continue
		for candidate in DEFAULTS:
			if not candidate in result:
				result[i]=candidate
				break
		if result[i]=="": result[i]="empty"
	return result

static func assign(raw: Array, index: int, action: String) -> Array[String]:
	var result := normalize(raw)
	if index<0 or index>=result.size() or not valid(action): return result
	var other := result.find(action)
	if other>=0 and action!="empty": result[other]=result[index]
	result[index]=action
	return result

static func load_layout(path: String=PATH) -> Array[String]:
	var cfg := ConfigFile.new()
	if cfg.load(path)!=OK: return normalize(DEFAULTS)
	return normalize(cfg.get_value("hotbar","slots",DEFAULTS))

static func save_layout(raw: Array, path: String=PATH) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("hotbar","slots",normalize(raw))
	return cfg.save(path)
