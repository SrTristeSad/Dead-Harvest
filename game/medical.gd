extends RefCounted
## Fictional game balance. Charge the selected stack only on completion.
const CARRY = preload("res://game/carry_slots.gd")
const WOUNDS = preload("res://game/wounds.gd")
const ITEMS := {
	"bandage":{"name":"Curativo","heal":18,"duration":1.8},
	"medkit":{"name":"Kit médico","heal":45,"duration":3.0}
}
const BANDAGE_COST := {"cloth":2}
const MEDKIT_COST := {"bandage":3,"cloth":2,"iron":1}

static func selected_key(pack: Dictionary) -> String:
	if not ITEMS.has(CARRY.selected_stack_kind(pack)): return ""
	return str(pack.carry_slots[int(pack.carry_selected)])

static func can_use(pack: Dictionary,key: String,kind: String,max_hp: int) -> bool:
	return not key.is_empty() and ITEMS.has(kind) and pack.get("alive",false) and int(pack.get("hp",0))>0 and (int(pack.hp)<max_hp or WOUNDS.severity(pack)>0) and selected_key(pack)==key and CARRY.selected_stack_kind(pack)==kind

static func complete(pack: Dictionary,key: String,kind: String,max_hp: int) -> int:
	if not can_use(pack,key,kind,max_hp): return 0
	var stack: Dictionary=CARRY.stack(pack,key)
	var restored: int=clampi(max_hp-int(pack.hp),0,int(ITEMS[kind].heal))
	pack[kind]=int(pack[kind])-1
	stack.count=int(stack.count)-1
	CARRY.sync(pack)
	pack.hp=int(pack.hp)+restored
	WOUNDS.treat(pack,kind)
	return restored

static func craft_bandage(pack: Dictionary,drop: Callable=Callable()) -> String:
	if not pack.get("alive",false): return "Jogador indisponível"
	var trial: Dictionary=pack.duplicate(true)
	if not CARRY.try_change(trial,{"cloth":-2}): return "Materiais insuficientes"
	if CARRY.space_for(trial,"bandage")>0:
		if not CARRY.try_change(pack,{"cloth":-2,"bandage":1}): return "Fabricação indisponível"
		return "Curativo fabricado | inventário"
	if not drop.is_valid() or not bool(drop.call({"bandage":1})): return "Sem espaço no inventário ou no chão"
	CARRY.try_change(pack,{"cloth":-2})
	return "Curativo fabricado | no chão"

static func craft_medkit(pack: Dictionary,at_bench: bool=false,drop: Callable=Callable()) -> String:
	if not pack.get("alive",false): return "Jogador indisponível"
	if not at_bench: return "Requer bancada"
	var cost: Dictionary={}
	for key in MEDKIT_COST: cost[key]=-int(MEDKIT_COST[key])
	var trial: Dictionary=pack.duplicate(true)
	if not CARRY.try_change(trial,cost): return "Materiais insuficientes"
	if CARRY.space_for(trial,"medkit")>0:
		cost.medkit=1
		if not CARRY.try_change(pack,cost): return "Fabricação indisponível"
		return "Kit médico fabricado | inventário"
	if not drop.is_valid() or not bool(drop.call({"medkit":1})): return "Sem espaço no inventário ou no chão"
	CARRY.try_change(pack,cost)
	return "Kit médico fabricado | no chão"
