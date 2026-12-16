extends RefCounted
## Shared item labels and original UI textures; no live inventory dependency.
const LOOT=preload("res://game/loot.gd")
const PROTECTION=preload("res://game/protection.gd")
const RESOURCE_CARDS := [
	["gear","Engrenagem","tool"],
	["plate","Placa de ferro","metal"],
	["wire","Fio elétrico","pipe_kit"],
	["furniture_pump","Bomba de água","water_station"],
	["furniture_shower","Chuveiro","water"],
	["furniture_switch","Interruptor","light"],
	["furniture_floodlight","Refletor","light"],

	["scrap_iron","Sucata de ferro","metal"],
	["scrap_steel","Sucata de aço","metal"],
	["scrap_copper","Sucata de cobre","metal"],
	["scrap_glass","Cacos de vidro","glass"],
	["scrap_wood","Restos de madeira","wood"],
	["scrap_cloth","Retalhos","cloth"],
	["scrap_engine","Motor para reciclar","tool"],
	["scrap_battery","Bateria para reciclar","fuel"],
	["scrap_tire","Pneu para reciclar","tool"],
	["scrap_tank","Tanque para reciclar","fuel"],
	["furniture_recycler","Recicladora","bench"],

	["wood","Madeira","wood"],["stone","Pedra","stone"],["raw_iron","Minério de ferro","stone"],
	["iron","Ferro","metal"],["coal","Carvão","stone"],["steel","Aço","metal"],
	["raw_copper","Minério de cobre","stone"],["copper","Cobre","metal"],["glass","Vidro","glass"],["fuel","Combustível","fuel"],
	["food","Refeições","eat"],["ammo","Munição (reserva)","ammo"],["fish","Peixes","fish"],
	["eggs","Ovos","eat"],["greens","Hortaliças","farm"],["carrot","Cenouras","farm"],
	["tomato","Tomates","farm"],["seed_greens","Sementes: hortaliças","forage"],
	["seed_carrot","Sementes: cenouras","forage"],["seed_tomato","Sementes: tomates","forage"],
	["saplings","Mudas de árvores","farm"],["chickens","Galinhas por instalar","eat"],["raw_meat","Carne crua","eat"],["hide","Couro cru","chest"],["milk","Leite cru","eat"],["water","Água não tratada","dirty_water"],["clean_water","Água potável","water"],["furniture_bench","Bancada","bench"],["furniture_chest","Baú","chest"],["furniture_bed","Cama","bed"],["furniture_furnace","Fornalha","furnace"],["furniture_generator","Gerador","fuel"],["furniture_lamp","Luminária","light"],["furniture_sprinkler","Irrigador","water"],["furniture_trough_feed","Cocho","farm"],["furniture_trough_water","Bebedouro","water"],["furniture_rain_collector","Coletor de chuva","rain_collector"],["furniture_water_station","Estação de tratamento","water_station"],["furniture_water_tank","Reservatório de água","water_tank"],["pipe_kit","Kit de tubulação","pipe_kit"],["furniture_table","Mesa","furniture_table"],["furniture_chair","Cadeira","furniture_chair"],["furniture_shelf","Estante","furniture_shelf"],["furniture_sofa","Sofá","furniture_sofa"],["furniture_torch","Tocha de chão","light"],["part_handle","Cabo simples","tool"],["part_handle_reinforced","Cabo reforçado","tool"],["part_axe_wood","Lâmina de madeira","axe"],["part_pick_wood","Cabeça de madeira","tool"],["part_axe_stone","Lâmina de pedra","axe"],["part_pick_stone","Cabeça de pedra","tool"],["part_handle_heavy","Cabo robusto","tool"],["part_axe_iron","Lâmina de ferro","axe"],["part_pick_iron","Cabeça de ferro","tool"],["part_axe_steel","Lâmina de aço","axe"],["part_pick_steel","Cabeça de aço","tool"],["part_plank","Tábua","wood"],["part_vehicle_engine","Motor automotivo","vehicle_engine"],["part_vehicle_battery","Bateria automotiva","vehicle_battery"],["part_vehicle_tank","Tanque automotivo","vehicle_tank"],["part_vehicle_tire","Pneu automotivo","vehicle_tire"],["hand_lantern","Lanterna de mão","light"],["cloth","Tecido","cloth"],["bandage","Curativo","bandage"],["medkit","Kit médico","medkit"]]
static var textures: Dictionary={}

static func resource_name(key: String) -> String:
	for card in RESOURCE_CARDS:
		if card[0]==key: return str(card[1])
	var description: String=LOOT.describe({key:1}).trim_prefix("1 ")
	return description.capitalize() if not description.is_empty() else "Item"

static func resource_icon(key: String) -> String:
	for card in RESOURCE_CARDS:
		if card[0]==key: return str(card[2])
	return "chest"

static func equipment_icon(item: Dictionary) -> String:
	if item.get("kind","")=="armor": return PROTECTION.icon(int(item.get("tier",0)))
	return str({"axe":"axe","pick":"tool","rod":"rod","gun":"weapon"}.get(item.get("kind",""),"tool"))

static func icon_for(key: String,payload: Dictionary) -> String:
	if key=="equipment": return equipment_icon(payload.get("equipment",{}))
	return resource_icon(key)

static func name_for(key: String,payload: Dictionary) -> String:
	if key=="equipment": return LOOT.describe({"equipment":payload.get("equipment",{})})
	return resource_name(key)

static func texture(key: String) -> Texture2D:
	if key.is_empty(): return null
	if not textures.has(key):
		var path: String="res://assets/ui/%s.svg" % key
		if not ResourceLoader.exists(path): path="res://assets/ui/chest.svg"
		textures[key]=load(path) as Texture2D
	return textures[key] as Texture2D
