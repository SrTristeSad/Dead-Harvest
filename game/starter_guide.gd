extends RefCounted
## Optional onboarding. Milestones record achievements, never grant items or XP.
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const FURNITURE = preload("res://game/furniture.gd")
const BUILD = preload("res://game/build_layout.gd")
const STEPS := [
	["pack","Fabrique uma mochila"],
	["pick","Fabrique uma picareta de madeira"],
	["stone_pick","Fabrique uma picareta de pedra"],
	["bench","Monte uma bancada"],
	["chest","Construa um baú"],
	["shelter","Monte um abrigo coberto"],
	["camp","Monte uma fogueira"],
	["bed","Construa uma cama"]
]
const NAMES := {"wood":"madeira","stone":"pedra"}
var completed: Array[String]=[]
var current: Dictionary={}

static func tool_grade(state: Dictionary,kind: String,usable: bool=false) -> int:
	var best: int=-1
	for item in state.get("tools",[]):
		if not item is Dictionary or str(item.get("kind",""))!=kind: continue
		var grade: int=clampi(int(item.get("tier",0)),0,3)
		if usable and grade>0 and int(item.get("wear",0))>=RULES.TOOL_LIFE[grade]: continue
		best=maxi(best,grade)
	return best

func record() -> Dictionary:
	# Canonical milestone order matches restore(), even for achievements
	# unlocked out of sequence. Do not mutate the live guide while saving.
	var ordered: Array[String]=[]
	for step in STEPS:
		if str(step[0]) in completed: ordered.append(str(step[0]))
	return {"completed":ordered}

func restore(raw: Variant) -> void:
	completed.clear()
	current.clear()
	if not raw is Dictionary or not raw.get("completed",[]) is Array: return
	for step in STEPS:
		if step[0] in raw.get("completed",[]): completed.append(str(step[0]))

func note(id: String,done: bool) -> void:
	if done and id not in completed: completed.append(id)

static func cost_for(id: String) -> Dictionary:
	match id:
		"pack": return CARRY.PACK_RECIPES[1].duplicate()
		"pick","stone_pick":
			var key: String="wood_pick" if id=="pick" else "stone_tool"
			var result: Dictionary={}
			for material in ["wood","stone"]:
				var amount: int=int(RULES.GEAR[key].get(material,0))
				if amount>0: result[material]=amount
			return result
		"shelter": return {"wood":2*BUILD.COSTS[0]+BUILD.COSTS[3]}
		"camp": return {"wood":8}
		"bench","chest","bed": return FURNITURE.recipe_cost(id)
	return {}

static func action_for(id: String) -> String:
	match id:
		"pack": return "E > Fabricação > Mochila > Preencher > resultado."
		"pick": return "E > Fabricação > Picareta de madeira > Preencher > resultado."
		"stone_pick": return "E > Fabricação > Picareta de pedra > Preencher > resultado."
		"camp": return "Mire no chão plano e livre. K monta a fogueira."
		"bench","chest","bed": return "E > Fabricação > móvel > Preencher > resultado. Equipe o móvel, botão direito para posicionar e clique para instalar."
	return ""

static func material_hint(state: Dictionary,kind: String) -> String:
	var tool: String="axe" if kind=="wood" else "pick"
	var tool_label: String="machado" if kind=="wood" else "picareta"
	if tool_grade(state,tool,true)<0:
		return "Sem %s utilizável. Procure materiais em suprimentos (botão direito) ou fabrique uma ferramenta (E > Fabricação)." % tool_label
	# space_for normalizes its argument; never run it against live player state.
	var trial: Dictionary=state.duplicate(true)
	if CARRY.space_for(trial,kind)<=0: return "Sem espaço para %s. Abra E e libere um espaço ou use um baú." % NAMES[kind]
	return "Equipe o %s (1–8 ou E) e clique em %s." % [tool_label,"uma árvore" if kind=="wood" else "uma pedra"]

# Read-only view of player-owned structural pieces. Shared edges count from either cell.
# A shelter needs two supports (load-bearing walls or beams) and a cover.
# This milestone does not claim that an open shelter is secure against zombies.
static func shelter_progress(records: Array) -> Dictionary:
	var edges: Dictionary={}
	var roofs: Dictionary={}
	var cells: Dictionary={}
	var directions: Array[Vector2i]=[Vector2i(0,-1),Vector2i(-1,0),Vector2i(0,1),Vector2i(1,0)]
	for record in records:
		var cell: Vector2i=record.cell
		var kind: int=record.kind
		var turn: int=record.turn
		var level: int=record.level
		if not BUILD.valid(cell,kind,turn,level): continue
		if level==0 and (BUILD.is_wall(kind) or kind==BUILD.BEAM):
			edges[BUILD.key(cell,0,turn,level)]=true
			cells[cell]=true
			cells[cell+directions[turn]]=true
		elif level==0 and kind==BUILD.DIAGONAL:
			edges[BUILD.key(cell,kind,turn)]=true
			cells[cell]=true
		elif (BUILD.is_roof(kind) and level==0) or (BUILD.is_floor(kind) and level==1):
			roofs[cell]=true
			cells[cell]=true
	var best: Dictionary={"walls":0,"roof":false,"done":false,"wood":2*BUILD.COSTS[0]+BUILD.COSTS[3]}
	for cell in cells:
		var walls: int=1 if edges.has(BUILD.key(cell,BUILD.DIAGONAL,0)) else 0
		for turn in range(4):
			if edges.has(BUILD.key(cell,0,turn,0)): walls+=1
		walls=mini(walls,2)
		var roof: bool=roofs.has(cell)
		var wood: int=(2-walls)*BUILD.COSTS[0]+(0 if roof else BUILD.COSTS[3])
		if wood<int(best.wood) or (wood==int(best.wood) and walls>int(best.walls)):
			best={"walls":walls,"roof":roof,"done":walls>=2 and roof,"wood":wood}
	return best

func update(state: Dictionary,facilities: Array,camp_exists: bool,hunger: float,thirst: float,legacy_done: Dictionary={},structure: Array=[]) -> void:
	if state.is_empty(): return
	note("pack",CARRY.pack_tier(state)>0)
	note("pick",tool_grade(state,"pick")>=0)
	note("stone_pick",tool_grade(state,"pick")>=1)
	# Previously completed furniture achievements count even if dismantled.
	for id in ["bench","chest","bed"]: note(id,id in facilities or legacy_done.has(id))
	note("camp",camp_exists)
	var shelter: Dictionary=shelter_progress(structure) if "shelter" not in completed else {}
	note("shelter",bool(shelter.get("done",false)))
	current.clear()
	var next: Array=[]
	for step in STEPS:
		if str(step[0]) not in completed:
			next=step
			break
	if next.is_empty(): return
	var id: String=str(next[0])
	var costs: Dictionary={"wood":int(shelter.get("wood",0))} if id=="shelter" else cost_for(id)
	var quantities := PackedStringArray()
	var missing: String=""
	for kind in costs:
		var amount: int=int(state.get(kind,0))
		quantities.append("%s %d/%d" % [NAMES.get(kind,kind),mini(amount,int(costs[kind])),costs[kind]])
		if amount<int(costs[kind]) and missing.is_empty(): missing=str(kind)
	var hint: String=action_for(id) if missing.is_empty() else material_hint(state,missing)
	if id=="shelter":
		quantities.insert(0,"Paredes %d/2 (ou vigas) | Teto %d/1" % [int(shelter.walls),int(shelter.roof)])
		var next_cost: int=BUILD.COSTS[0] if int(shelter.walls)<2 else BUILD.COSTS[3]
		# Do not require collecting every remaining material at once.
		if int(state.get("wood",0))>=next_cost:
			hint="B: escolha Parede no térreo. Clique para colocar duas paredes na mesma célula plana. Q gira." if int(shelter.walls)<2 else "B: escolha Teto ou Telhado duas águas no térreo. Mire na parte alta da parede e clique. Feche os outros lados depois."
	if id in ["pick","stone_pick"] and missing.is_empty() and state.has("carry_slots"):
		var trial: Dictionary=state.duplicate(true)
		for kind in costs: trial[kind]=int(trial.get(kind,0))-int(costs[kind])
		if not CARRY.room(trial): hint="Receita pronta. Mesmo sem mochila, fabrique pelo E; o resultado cai no chão se não couber."
	if thirst<=20.0: hint="Prioridade: mire na água perto da margem e use o botão direito para beber."
	elif hunger<=20.0:
		hint="Prioridade: equipe comida pelo E e use o botão direito para comer. Procure suprimentos se necessário."
	current={"id":id,"title":str(next[1]),"progress":" | ".join(quantities),"hint":hint,"done":completed.size(),"total":STEPS.size()}

func journal() -> String:
	var lines := PackedStringArray(["PRIMEIROS PASSOS • %d/%d • opcionais" % [completed.size(),STEPS.size()]])
	for step in STEPS:
		lines.append("%s %s" % ["✓" if step[0] in completed else "○",step[1]])
	if current.is_empty():
		lines.append("Base inicial preparada. Complete as paredes e instale uma porta para proteger o abrigo. Explore, plante e evolua no seu ritmo.")
	else:
		lines.append(str(current.progress))
		lines.append(str(current.hint))
	return "\n".join(lines)
