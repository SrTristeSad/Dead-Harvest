extends RefCounted
## Death/supply loot remains resource-only. Manual drops have a separate payload.
const PROTECTION = preload("res://game/protection.gd")
const RODS = preload("res://game/fishing_rods.gd")
const KEYS = ["gear","plate","wire","furniture_pump","furniture_shower","furniture_switch","furniture_floodlight","scrap_iron","scrap_steel","scrap_copper","scrap_glass","scrap_wood","scrap_cloth","scrap_engine","scrap_battery","scrap_tire","scrap_tank","furniture_recycler","iron", "wood", "food", "stone", "raw_iron", "coal", "steel", "raw_copper", "copper", "glass", "fuel", "seed_greens", "seed_carrot", "seed_tomato", "greens", "carrot", "tomato", "fish", "eggs", "saplings", "raw_meat", "hide", "milk", "water", "clean_water", "furniture_bench","furniture_chest","furniture_bed","furniture_furnace","furniture_generator","furniture_lamp","furniture_sprinkler","furniture_trough_feed","furniture_trough_water","furniture_rain_collector","furniture_water_station","furniture_water_tank","pipe_kit","part_handle","part_handle_reinforced","part_axe_wood","part_pick_wood","part_axe_stone","part_pick_stone","part_handle_heavy","part_axe_iron","part_pick_iron","part_axe_steel","part_pick_steel","part_plank","furniture_table","furniture_chair","furniture_shelf","furniture_sofa","furniture_torch","hand_lantern","cloth","bandage","medkit","part_vehicle_engine","part_vehicle_battery","part_vehicle_tank","part_vehicle_tire"]
const REACH := 2.8
const LIFETIME := 180.0
const MAX_CRATES := 48
const SUPPLY_COUNT := 6

static func contents(raw: Dictionary) -> Dictionary:
	var result := {}
	for key in KEYS:
		var amount := maxi(0, int(raw.get(key,0)))
		if amount>0: result[key]=amount
	return result

static func ground_contents(raw: Dictionary) -> Dictionary:
	var result := contents(raw)
	var ammo: int=maxi(0,int(raw.get("ammo",0)))
	if ammo>0: result.ammo=ammo
	var item: Variant=raw.get("equipment",{})
	if item is Dictionary:
		var kind: String=str(item.get("kind",""))
		if kind in ["axe","pick"] and int(item.get("tier",-1)) in [0,1,2,3]:
			var tier: int=int(item.tier)
			result.equipment={"kind":kind,"tier":tier,"wear":clampi(int(item.get("wear",0)),0,[0,90,180,300][tier])}
		elif kind=="armor" and int(item.get("tier",0)) in [1,2]:
			var tier: int=int(item.tier)
			result.equipment={"kind":"armor","tier":tier,"wear":clampi(int(item.get("wear",0)),0,PROTECTION.LIFE[tier])}
		elif kind=="rod" and RODS.valid_tier(int(item.get("tier",0))):
			result.equipment={"kind":"rod","tier":int(item.get("tier",0)),"wear":0}
		elif kind=="gun" and str(item.get("model","")) in ["pistol","rifle","heavy"]:
			result.equipment={"kind":"gun","model":str(item.model)}
	return result

static func extract_dead(state: Dictionary) -> Dictionary:
	if state.is_empty() or state.get("alive",true): return {}
	var result := contents(state)
	for key in KEYS: state[key]=0
	return result

static func grant(state: Dictionary, crate: Dictionary) -> bool:
	if state.is_empty() or not state.get("alive",false): return false
	var items := contents(crate)
	if items.is_empty(): return false
	for key in items: state[key]=int(state.get(key,0))+int(items[key])
	return true

static func describe(crate: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in KEYS:
		var n := int(crate.get(key,0))
		if n>0: parts.append("%d %s" % [n,{"gear":"Engrenagem","plate":"Placa de ferro","wire":"Fio elétrico","furniture_pump":"Bomba de água","furniture_shower":"Chuveiro","furniture_switch":"Interruptor","furniture_floodlight":"Refletor","scrap_iron":"Sucata de ferro","scrap_steel":"Sucata de aço","scrap_copper":"Sucata de cobre","scrap_glass":"Cacos de vidro","scrap_wood":"Restos de madeira","scrap_cloth":"Retalhos","scrap_engine":"Motor para reciclar","scrap_battery":"Bateria para reciclar","scrap_tire":"Pneu para reciclar","scrap_tank":"Tanque para reciclar","furniture_recycler":"Recicladora","iron":"ferro","wood":"madeira","food":"comida","stone":"pedra","raw_iron":"minerio bruto","coal":"carvao","steel":"aco","raw_copper":"cobre bruto","copper":"cobre","glass":"vidro","fuel":"combustivel","seed_greens":"sementes de hortalicas","seed_carrot":"sementes de cenoura","seed_tomato":"sementes de tomate","greens":"hortalicas","carrot":"cenouras","tomato":"tomates","fish":"peixes","eggs":"ovos","saplings":"mudas","raw_meat":"carne crua","hide":"couro cru","milk":"leite cru","water":"água não tratada","clean_water":"água potável","furniture_bench":"Bancada","furniture_chest":"Baú","furniture_bed":"Cama","furniture_furnace":"Fornalha","furniture_generator":"Gerador","furniture_lamp":"Luminária","furniture_sprinkler":"Irrigador","furniture_trough_feed":"Cocho","furniture_trough_water":"Bebedouro","furniture_rain_collector":"Coletor de chuva","furniture_water_station":"Estação de tratamento","furniture_water_tank":"Reservatório de água","pipe_kit":"kit de tubulação","part_handle":"Cabo simples","part_handle_reinforced":"Cabo reforçado","part_axe_wood":"Lâmina de madeira","part_pick_wood":"Cabeça de madeira","part_axe_stone":"Lâmina de pedra","part_pick_stone":"Cabeça de pedra","part_handle_heavy":"Cabo robusto","part_axe_iron":"Lâmina de ferro","part_pick_iron":"Cabeça de ferro","part_axe_steel":"Lâmina de aço","part_pick_steel":"Cabeça de aço","part_plank":"Tábua","furniture_table":"Mesa","furniture_chair":"Cadeira","furniture_shelf":"Estante","furniture_sofa":"Sofá","furniture_torch":"Tocha de chão","hand_lantern":"Lanterna de mão","cloth":"tecido","bandage":"curativo","medkit":"kit médico","part_vehicle_engine":"Motor automotivo","part_vehicle_battery":"Bateria automotiva","part_vehicle_tank":"Tanque automotivo","part_vehicle_tire":"Pneu automotivo"}[key]])
	var ammo: int=int(crate.get("ammo",0))
	if ammo>0: parts.append("%d munição" % ammo)
	var item: Dictionary=crate.get("equipment",{})
	if not item.is_empty():
		if item.kind=="gun": parts.append(str({"pistol":"Pistola","rifle":"Rifle","heavy":"Arma pesada"}.get(item.model,"Arma")))
		elif item.kind=="rod": parts.append(RODS.name_for(int(item.get("tier",0))))
		elif item.kind=="armor":
			var tier: int=clampi(int(item.tier),1,2)
			parts.append("%s (%s)" % [PROTECTION.NAMES[tier],PROTECTION.condition(tier,int(item.wear))])
		else:
			var tier: int=clampi(int(item.tier),0,3)
			var name: String=("Machado" if item.kind=="axe" else "Picareta")+" de "+["madeira","pedra","ferro","aço"][tier]
			if tier>0: name+=" (%d/%d)" % [[0,90,180,300][tier]-int(item.wear),[0,90,180,300][tier]]
			parts.append(name)
	return " | ".join(parts)
