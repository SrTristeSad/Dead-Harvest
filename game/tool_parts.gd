extends RefCounted
## Actual inventory components. Each alternate assembly preserves the raw recipe budget.
## No dependencies, so inventory, rules and presentation can share the same definitions.
const PARTS := {
	"part_handle":{"name":"Cabo simples","cost":{"wood":1},"icon":"tool","tier":0,"axe":false},
	"part_handle_reinforced":{"name":"Cabo reforçado","cost":{"wood":4},"icon":"tool","tier":1,"axe":false},
	"part_axe_wood":{"name":"Lâmina de madeira","cost":{"wood":3},"icon":"axe","tier":0,"axe":true},
	"part_pick_wood":{"name":"Cabeça de madeira","cost":{"wood":3},"icon":"tool","tier":0,"axe":false},
	"part_axe_stone":{"name":"Lâmina de pedra","cost":{"stone":8},"icon":"axe","tier":1,"axe":true},
	"part_pick_stone":{"name":"Cabeça de pedra","cost":{"stone":8},"icon":"tool","tier":1,"axe":false}
}
const ASSEMBLY := {
	"wood_pick":{"part_handle":1,"part_pick_wood":1},
	"wood_axe":{"part_handle":1,"part_axe_wood":1},
	"stone_tool":{"part_handle_reinforced":1,"part_pick_stone":1},
	"stone_axe":{"part_handle_reinforced":1,"part_axe_stone":1}
}

static func raw_cost(key: String) -> Dictionary:
	var result: Dictionary={}
	for kind in ASSEMBLY.get(key,{}):
		var quantity: int=int(ASSEMBLY[key][kind])
		for raw in PARTS[kind].cost:
			result[raw]=int(result.get(raw,0))+int(PARTS[kind].cost[raw])*quantity
	return result
