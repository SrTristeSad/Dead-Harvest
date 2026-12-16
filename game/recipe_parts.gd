extends RefCounted
## A recipe is a set of material portions, not a second inventory.
## The layout must sum to the authoritative costs; no new item IDs or save data.

static func part(kind: String, amount: int, purpose: String) -> Dictionary:
	return {"kind":kind,"amount":amount,"purpose":purpose}

static func sum_parts(parts: Array) -> Dictionary:
	var total: Dictionary={}
	for cell in parts:
		if cell.is_empty(): continue
		var kind: String=cell.kind
		total[kind]=int(total.get(kind,0))+int(cell.amount)
	return total

static func layout(id: String, cost: Dictionary) -> Array[Dictionary]:
	var cells: Array[Dictionary]=[{}, {}, {}, {}]
	var wood: int=int(cost.get("wood",0))
	# Wood handles, separate working heads and distinct axe/pickaxe shapes.
	if id.begins_with("assemble_furniture_"):
		var count: int=int(cost.get("part_plank",0))
		if count>0:
			var first: int=ceili(float(count)/2.0)
			cells[0]=part("part_plank",first,"Estrutura")
			if count>first: cells[2]=part("part_plank",count-first,"Acabamento")
		if int(cost.get("iron",0))>0: cells[3]=part("iron",int(cost.iron),"Revestimento")
	elif id.begins_with("assemble_"):
		for kind in cost:
			var index: int=3 if str(kind).begins_with("part_handle") else 0
			cells[index]=part(str(kind),int(cost[kind]),"Cabo pronto" if index==3 else "Cabeça pronta")
	elif id.begins_with("gear_") and (id.ends_with("_axe") or id in ["gear_wood_pick","gear_stone_tool","gear_iron_tool","gear_steel_tool"]):
		var axe: bool=id.ends_with("_axe")
		var head: String="wood"
		for kind in ["stone","iron","steel"]:
			if int(cost.get(kind,0))>0: head=kind
		var handle: int=wood if head!="wood" else mini(wood,1)
		var amount: int=int(cost.get(head,0))-(handle if head=="wood" else 0)
		if handle>0: cells[2 if axe else 3]=part("wood",handle,"Cabo")
		if amount>0:
			if axe or amount==1:
				cells[0]=part(head,amount,"Lâmina" if axe else "Cabeça")
			else:
				var left: int=ceili(float(amount)/2.0)
				cells[0]=part(head,left,"Cabeça")
				cells[1]=part(head,amount-left,"Ponta")
	elif id in ["place_bench","place_chest","place_bed"] and cost.size()==1 and wood>=2:
		var first: int=ceili(float(wood)/2.0)
		var names: Dictionary={"place_bench":["Tampo","Pés"],"place_chest":["Caixa","Tampa"],"place_bed":["Estrutura","Suporte"]}
		cells[0]=part("wood",first,names[id][0])
		cells[2]=part("wood",wood-first,names[id][1])
	elif id in ["rod","rod_reinforced","rod_precision"] and cost.has("wood"):
		cells[0]=part("wood",wood,"Haste")
		var metal: String="steel" if cost.has("steel") else "iron"
		cells[3]=part(metal,int(cost.get(metal,0)),"Carretel")
		if cost.has("hide"): cells[2]=part("hide",int(cost.hide),"Empunhadura")
		if cost.has("copper"): cells[1]=part("copper",int(cost.copper),"Guias")
	elif id=="place_furnace" and int(cost.get("stone",0))>=2:
		var first: int=ceili(float(cost.stone)/2.0)
		cells[0]=part("stone",first,"Câmara")
		cells[2]=part("stone",int(cost.stone)-first,"Base")
	# Generic recipes (including changing backpack tier and repairs) remain valid.
	if sum_parts(cells)!=cost:
		cells=[{}, {}, {}, {}]
		var index: int=0
		for kind in cost:
			if index>=cells.size(): break
			if int(cost[kind])<=0: continue
			cells[index]=part(str(kind),int(cost[kind]),"Material")
			index+=1
	if id in ["place_chest","assemble_furniture_chest"]:
		cells[1]=cells[2]
		cells[2]={}
	return cells

static func missing(cost: Dictionary, available: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for kind in cost:
		var need: int=maxi(0,int(cost[kind])-int(available.get(kind,0)))
		if need>0: result[kind]=need
	return result

static func reserved_for(cells: Array, reserved: Dictionary, kind: String, except_index: int=-1) -> int:
	var total: int=0
	for i in range(cells.size()):
		if i==except_index or cells[i].is_empty(): continue
		if str(cells[i].kind)==kind: total+=int(reserved.get(i,0))
	return total

static func clamp_reservations(cells: Array, reserved: Dictionary, available: Dictionary) -> Dictionary:
	var result: Dictionary={}
	var remaining: Dictionary=available.duplicate()
	for i in range(cells.size()):
		var cell: Dictionary=cells[i]
		if cell.is_empty(): continue
		var kind: String=cell.kind
		var amount: int=mini(int(cell.amount),mini(maxi(0,int(reserved.get(i,0))),maxi(0,int(remaining.get(kind,0)))))
		if amount>0:
			result[i]=amount
			remaining[kind]=int(remaining.get(kind,0))-amount
	return result

static func filled(cells: Array, available: Dictionary) -> Dictionary:
	var wanted: Dictionary={}
	for i in range(cells.size()):
		if not cells[i].is_empty(): wanted[i]=int(cells[i].amount)
	return clamp_reservations(cells,wanted,available)
