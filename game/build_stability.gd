extends RefCounted
## A directly supported deck may carry one adjacent bay. Never follow a
## second lateral link, even if two cantilevers would support each other.
const B=preload("res://game/build_layout.gd")

static func overhead(kind: int,level: int) -> bool:
	return B.is_roof(kind) or (B.is_floor(kind) and level>0)

static func anchor(world,cell: Vector2i,side: int,owner: String,storey: int,excluded: Node3D=null) -> Node3D:
	var next:=B.edge(cell,side)-cell
	var deck=world.piece_at(B.key(next,2,0,storey+1),excluded)
	if not is_instance_valid(deck) or deck.builder_id!=owner: return null
	if deck.kind==B.TRIANGLE:
		if not B.solid_edge(deck.turn,(side+2)%4): return null
		var below=world.piece_at(B.key(next,2,0,storey),excluded)
		if not is_instance_valid(below) or below.kind!=B.TRIANGLE or below.builder_id!=owner or below.turn!=deck.turn: return null
	elif deck.kind not in [2,3]: return null
	if world.roof_supports(next,owner,storey,excluded,deck.base_y)<2: return null
	return deck

# Stability is a gameplay rating, independent of damage and material.
static func rating(world,cell: Vector2i,kind: int,turn: int,owner: String,level: int,base: float,excluded: Node3D=null) -> int:
	var storey:=level if B.is_roof(kind) else level-1
	if kind==B.TRIANGLE:
		var lower=world.piece_at(B.key(cell,2,0,storey),excluded)
		if not is_instance_valid(lower) or lower.kind!=B.TRIANGLE or lower.turn!=turn or lower.builder_id!=owner: return 0
	var walls: int=world.roof_supports(cell,owner,storey,excluded,base)
	if walls>=2: return 100
	if kind not in [2,3]: return 0
	var edges:=0
	for side in 4:
		var adjacent:=anchor(world,cell,side,owner,storey,excluded)
		if is_instance_valid(adjacent) and absf(adjacent.base_y-base)<0.005:
			edges+=1
			if walls+edges>=2: return 75
	return 50 if edges>0 else 0

static func summary(percent: int) -> String:
	var basis: String
	match percent:
		100: basis="apoio direto em paredes"
		75: basis="apoio lateral reforçado"
		50: basis="limite de extensão"
		_: basis="falta apoio"
	return "Estabilidade %d%% • %s" % [percent,basis]

static func tint(percent: int) -> Color:
	match percent:
		100: return Color("48df9b")
		75: return Color("e9d766")
		50: return Color("ff9d43")
		_: return Color("ff473b")
