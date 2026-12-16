extends RefCounted
## Read-only filtering and sorting; preserve original equipment indices.
const LOOT = preload("res://game/loot.gd")
const CATEGORIES := ["Todos","Materiais","Alimentos","Cultivo","Munição e combustível","Equipamentos"]
const MATERIALS := ["wood","stone","iron","raw_iron","coal","steel","raw_copper","copper","glass","hide","cloth","pipe_kit"]
const FOODS := ["food","greens","carrot","tomato","fish","eggs","raw_meat","milk","water","clean_water"]
const FARM := ["seed_greens","seed_carrot","seed_tomato","saplings"]

static func normalize(value: String) -> String:
	var result: String=value.strip_edges().to_lower()
	for pair in [["á","a"],["à","a"],["â","a"],["ã","a"],["é","e"],["ê","e"],["í","i"],["ó","o"],["ô","o"],["õ","o"],["ú","u"],["ç","c"]]:
		result=result.replace(pair[0],pair[1])
	return result

static func category(card: Dictionary) -> int:
	if card.get("kind","")=="equipment": return 5
	var key: String=str(card.get("key",""))
	if key in MATERIALS or key.begins_with("part_"): return 1
	if key.begins_with("furniture_") or key in ["hand_lantern","bandage","medkit"]: return 5
	if key in FOODS: return 2
	if key in FARM: return 3
	if key in ["ammo","fuel"]: return 4
	return 0

static func title(card: Dictionary,labels: Dictionary) -> String:
	if card.get("kind","")=="equipment": return LOOT.describe({"equipment":card.item})
	var key: String=str(card.get("key",""))
	return str(labels.get(key,key))

static func filter_cards(cards: Array[Dictionary],labels: Dictionary,group: int,query: String,sort_mode: int=0) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	var terms: PackedStringArray=normalize(query).split(" ",false)
	for card in cards:
		if group!=0 and category(card)!=group: continue
		var searchable: String=normalize(title(card,labels)+" "+str(card.get("key","")))
		var match_all: bool=true
		for term in terms:
			if not searchable.contains(term):
				match_all=false
				break
		if match_all: result.append(card)
	if sort_mode==1:
		result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			var count_a: int=int(a.get("count",1))
			var count_b: int=int(b.get("count",1))
			if count_a!=count_b: return count_a>count_b
			return normalize(title(a,labels))<normalize(title(b,labels)))
	elif sort_mode==2:
		result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return normalize(title(a,labels))<normalize(title(b,labels)))
	return result

static func resource_keys(cards: Array[Dictionary]) -> Array[String]:
	var result: Array[String]=[]
	for card in cards:
		if card.get("kind","") not in ["resource","reserve"]: continue
		var key: String=str(card.get("key",""))
		if not key.is_empty() and key not in result: result.append(key)
	return result
