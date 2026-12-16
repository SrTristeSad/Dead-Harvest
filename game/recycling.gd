extends RefCounted
## Unprocessed salvage has distinct inventory IDs and cannot pay for recipes.
## One unit retains the donor's original yield, including recoverable spares.
const CARRY=preload("res://game/carry_slots.gd")
const COST:={"wood":8,"stone":6}
const OUTPUTS:={
	"scrap_iron":"iron","scrap_steel":"steel","scrap_copper":"copper",
	"scrap_glass":"glass","scrap_wood":"wood","scrap_cloth":"cloth",
	"scrap_engine":"part_vehicle_engine","scrap_tire":"part_vehicle_tire",
	"scrap_tank":"part_vehicle_tank","scrap_battery":"part_vehicle_battery"
}

static func raw(materials: Dictionary) -> Dictionary:
	var scrap: Dictionary={}
	for source in OUTPUTS:
		var count: int=int(materials.get(OUTPUTS[source],0))
		if count>0: scrap[source]=count
	return scrap

static func batch(pack: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for key in OUTPUTS:
		var amount: int=mini(int(pack.get(key,0)),int(CARRY.LIMITS[key]))
		if amount>0: result[key]=amount
	return result

# Commit only after the backpack and the permanent overflow drop both fit.
static func process_batch(world,pack: Dictionary,at: Vector3) -> Dictionary:
	var debit:=batch(pack)
	if debit.is_empty(): return {"hit":false,"message":"Sem sucata. Desmonte veículos ou objetos de casas."}
	var products: Dictionary={}
	for key in debit:
		products[OUTPUTS[key]]=debit[key]
		debit[key]=-int(debit[key])
	var trial:=pack.duplicate(true)
	if not CARRY.try_change(trial,debit): return {"hit":false,"message":"Verifique a sucata na mochila."}
	var receipt: Dictionary=world.grant_salvage(trial,products,at)
	if receipt.hit:
		pack.merge(trial,true)
		receipt.message="Reciclado • "+str(receipt.message)
	return receipt
