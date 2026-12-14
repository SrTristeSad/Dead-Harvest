extends RefCounted
## Actual inventory components. Each alternate assembly preserves the raw recipe budget.
## No dependencies, so inventory, rules and presentation can share the same definitions.
const PARTS := {
	"part_handle":{"name":"Cabo simples","cost":{"wood":1},"icon":"tool","tier":0,"axe":false},
	"part_handle_reinforced":{"name":"Cabo reforçado","cost":{"wood":4},"icon":"tool","tier":1,"axe":false},
	"part_axe_wood":{"name":"Lâmina de madeira","cost":{"wood":3},"icon":"axe","tier":0,"axe":true},
	"part_pick_wood":{"name":"Cabeça de madeira","cost":{"wood":3},"icon":"tool","tier":0,"axe":false},
	"part_axe_stone":{"name":"Lâmina de pedra","cost":{"stone":8},"icon":"axe","tier":1,"axe":true},
	"part_pick_stone":{"name":"Cabeça de pedra","cost":{"stone":8},"icon":"tool","tier":1,"axe":false},
	"part_handle_heavy":{"name":"Cabo robusto","cost":{"wood":6},"icon":"tool","tier":2,"axe":false,"bench":false,"required":0,"level":1},
	"part_axe_iron":{"name":"Lâmina de ferro","cost":{"iron":12},"icon":"axe","tier":2,"axe":true,"bench":true,"required":1,"level":2},
	"part_pick_iron":{"name":"Cabeça de ferro","cost":{"iron":12},"icon":"tool","tier":2,"axe":false,"bench":true,"required":1,"level":2},
	"part_axe_steel":{"name":"Lâmina de aço","cost":{"steel":9},"icon":"axe","tier":3,"axe":true,"bench":true,"required":2,"level":5},
	"part_pick_steel":{"name":"Cabeça de aço","cost":{"steel":9},"icon":"tool","tier":3,"axe":false,"bench":true,"required":2,"level":5},
	"part_plank":{"name":"Tábua","cost":{"wood":2},"icon":"wood","tier":0,"axe":false,"bench":false,"required":0,"level":1}
}
const ASSEMBLY := {
	"wood_pick":{"part_handle":1,"part_pick_wood":1},
	"wood_axe":{"part_handle":1,"part_axe_wood":1},
	"stone_tool":{"part_handle_reinforced":1,"part_pick_stone":1},
	"stone_axe":{"part_handle_reinforced":1,"part_axe_stone":1},
	"iron_tool":{"part_handle_heavy":1,"part_pick_iron":1},
	"iron_axe":{"part_handle_heavy":1,"part_axe_iron":1},
	"steel_tool":{"part_handle_heavy":1,"part_pick_steel":1},
	"steel_axe":{"part_handle_heavy":1,"part_axe_steel":1}
}
const FURNITURE_ASSEMBLY := {
	"bench":{"part_plank":6},
	"chest":{"part_plank":6},
	"bed":{"part_plank":8},
	"trough_feed":{"part_plank":4},
	"trough_water":{"part_plank":3,"iron":2},
	"table":{"part_plank":5},
	"chair":{"part_plank":3},
	"shelf":{"part_plank":7},
	"sofa":{"part_plank":6,"hide":4}
}

static func raw_cost(key: String) -> Dictionary:
	return raw_materials(ASSEMBLY.get(key,{}))

static func raw_materials(components: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for kind in components:
		var quantity: int=int(components[kind])
		if not PARTS.has(kind):
			result[kind]=int(result.get(kind,0))+quantity
			continue
		for raw in PARTS[kind].cost:
			result[raw]=int(result.get(raw,0))+int(PARTS[kind].cost[raw])*quantity
	return result
