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
		if OUTPUTS[key] in METALS: continue
		var amount: int=mini(int(pack.get(key,0)),int(CARRY.LIMITS[key]))
		if amount>0: result[key]=amount
	return result

# Commit only after the backpack and the permanent overflow drop both fit.
static func process_batch(world,pack: Dictionary,at: Vector3) -> Dictionary:
	var debit:=batch(pack)
	if debit.is_empty(): return {"hit":false,"message":"Sem materiais para separar. Use Fundir para metais."}
	var products: Dictionary={}
	for key in debit:
		products[OUTPUTS[key]]=debit[key]
		debit[key]=-int(debit[key])
	var trial:=pack.duplicate(true)
	if not CARRY.try_change(trial,debit): return {"hit":false,"message":"Verifique a sucata na mochila."}
	var receipt: Dictionary=world.grant_salvage(trial,products,at)
	if receipt.hit:
		pack.merge(trial,true)
		receipt.message="Separado • "+str(receipt.message)
	return receipt

# A furnace holds one measured charge. Liquid never becomes an inventory stack.
const METALS:={"iron":"Ferro","copper":"Cobre","steel":"Aço"}
const MOLDS:={
	"iron":["iron",1,1,"Barra de ferro"],
	"copper":["copper",1,1,"Barra de cobre"],
	"steel":["steel",1,1,"Barra de aço"],
	"gear":["iron",2,1,"Engrenagem"],
	"plate":["iron",1,1,"Placa de ferro"],
	"wire":["copper",1,4,"Fio elétrico"]
}
const FEED_RANGE:=5.0
const BATCH_LIMIT:=12

static func start(pack: Dictionary,furnace: Dictionary,metal: String,remelt: bool=false) -> String:
	if not METALS.has(metal) or furnace.get("kind")!="furnace" or not pack.get("alive",false): return "Indisponível"
	if furnace.smelt_output>0 or furnace.smelt_left>0: return "Use o lote anterior primeiro"
	var source:=metal if remelt else "scrap_"+metal
	var count:=mini(BATCH_LIMIT,int(pack.get(source,0)))
	if count<1: return "Falta "+str(METALS[metal]).to_lower() if remelt else "Falta sucata de "+str(METALS[metal]).to_lower()
	if not CARRY.try_change(pack,{source:-count,"wood":-2}): return "Precisa de 2 madeiras"
	furnace.smelt_kind="liquid_"+metal
	furnace.smelt_output=count
	furnace.smelt_left=4.0+count
	return "Fundindo %d de %s" % [count,METALS[metal]]

static func liquid(furnace: Dictionary) -> String:
	var type:=str(furnace.get("smelt_kind",""))
	if not type.begins_with("liquid_") or int(furnace.get("smelt_output",0))<=0: return ""
	return type.trim_prefix("liquid_")

static func source_for(machine: Dictionary,pieces: Array,metal: String,units: int) -> Dictionary:
	var best: Dictionary={}
	var distance:=FEED_RANGE
	for piece in pieces:
		if piece.kind!="furnace" or liquid(piece)!=metal or piece.smelt_left>0 or piece.smelt_output<units: continue
		if not is_instance_valid(piece.node) or piece.node.is_queued_for_deletion(): continue
		var gap: float=machine.at.distance_to(piece.at)
		if gap<=distance:
			distance=gap
			best=piece
	return best

static func cast(pack: Dictionary,machine: Dictionary,pieces: Array,product: String) -> String:
	if not MOLDS.has(product) or machine.get("kind")!="recycler" or not pack.get("alive",false): return "Indisponível"
	var mold: Array=MOLDS[product]
	var source:=source_for(machine,pieces,mold[0],mold[1])
	if source.is_empty(): return "Precisa de %d de %s líquido a até 5 m" % [mold[1],METALS[mold[0]]]
	if not CARRY.try_change(pack,{product:mold[2]}): return "Libere espaço na mochila"
	source.smelt_output-=int(mold[1])
	if source.smelt_output==0: source.smelt_kind="iron"
	return "Moldado • %s ×%d" % [mold[3],mold[2]]
