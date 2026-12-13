extends RefCounted
## Only ordinary gathered resources may enter loot. No XP, ammo or weapons.
const KEYS = ["iron", "wood", "food", "stone", "raw_iron", "coal", "steel", "raw_copper", "copper", "fuel"]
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
		if n>0: parts.append("%d %s" % [n,{"iron":"ferro","wood":"madeira","food":"comida","stone":"pedra","raw_iron":"minerio bruto","coal":"carvao","steel":"aco","raw_copper":"cobre bruto","copper":"cobre","fuel":"combustivel"}[key]])
	return " | ".join(parts)
