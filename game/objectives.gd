extends RefCounted
## Optional milestones. Stable IDs are saved, not UI labels or indexes.
const GOALS := [
	["wood", "Reúna madeira", 12, 8],
	["stone", "Reúna pedra", 8, 8],
	["stone_tool", "Fabrique uma ferramenta de pedra", 1, 12],
	["bench", "Monte uma bancada", 1, 12],
	["furnace", "Monte uma fornalha", 1, 15],
	["bed", "Construa uma cama", 1, 12],
	["iron_tool", "Fabrique uma ferramenta de ferro", 2, 20],
	["harvest", "Colha 10 alimentos", 10, 15],
	["kills", "Elimine 10 zumbis", 10, 20],
	["survive", "Sobreviva um dia inteiro sem morrer", 720, 25],
	["sites", "Saqueie um local abandonado", 1, 20],
	["armor", "Fabrique um colete de proteção", 1, 20],
	["steel_tool", "Fabrique uma ferramenta de aço", 3, 30],
	["power", "Acenda uma luminária elétrica", 1, 25],
	["skills", "Invista 5 pontos de habilidade", 5, 20],
]
var completed: Dictionary = {}
var kills: int = 0
var alive_seconds: float = 0.0

func advance(dt: float) -> void:
	alive_seconds += maxf(0.0, dt)

func death() -> void:
	alive_seconds = 0.0

func values(state: Dictionary, facilities: Array, harvested: int, recovered: int, powered: bool) -> Dictionary:
	var result: Dictionary = {"wood":int(state.get("wood",0)), "stone":int(state.get("stone",0)), "stone_tool":int(state.get("tool_tier",0)), "iron_tool":int(state.get("tool_tier",0)), "steel_tool":int(state.get("tool_tier",0)), "armor":maxi(int(state.get("armor_tier",0)),2 if state.get("armor_reserve",{}).has("2") else (1 if state.get("armor_reserve",{}).has("1") else 0)), "harvest":harvested,"kills":kills,"survive":floori(alive_seconds),"sites":recovered,"power":int(powered),"skills":0}
	for kind in ["bench", "furnace", "bed"]:
		result[kind] = int(kind in facilities)
	var ranks: Dictionary = state.get("skills",{})
	for key in ranks:
		result.skills += clampi(int(ranks[key]),0,3)
	return result

func evaluate(progress: Dictionary) -> Dictionary:
	var labels: Array[String] = []
	var xp: int = 0
	for goal in GOALS:
		var id: String = goal[0]
		if not completed.has(id) and int(progress.get(id,0)) >= int(goal[2]):
			completed[id] = true
			labels.append(str(goal[1]))
			xp += int(goal[3])
	return {"labels":labels,"xp":xp}

func next_hint(progress: Dictionary) -> String:
	for goal in GOALS:
		if not completed.has(goal[0]):
			return "%s (%d/%d)" % [goal[1],clampi(int(progress.get(goal[0],0)),0,int(goal[2])),goal[2]]
	return "Todas as conquistas iniciais concluídas."

func journal(progress: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("%d/%d conquistas | opcionais | XP concedido uma única vez" % [completed.size(),GOALS.size()])
	for goal in GOALS:
		var done: bool = completed.has(goal[0])
		var count: int = int(goal[2]) if done else clampi(int(progress.get(goal[0],0)),0,int(goal[2]))
		var detail: String = "%d/%d" % [count,goal[2]]
		if goal[0] == "survive": detail = "%d/%d s" % [count,goal[2]]
		if goal[0] in ["stone_tool","iron_tool","steel_tool","armor","bench","furnace","bed","power"]:
			detail = "feito" if done else "pendente"
		lines.append("%s  %s — %s  |  +%d XP" % ["✓" if done else "○",goal[1],detail,goal[3]])
	return "\n".join(lines)

func record() -> Dictionary:
	return {"completed":completed.keys(),"kills":kills,"alive_seconds":alive_seconds}

func restore(data: Dictionary) -> void:
	completed.clear()
	var saved: Variant = data.get("completed",[])
	if saved is Array:
		for goal in GOALS:
			if goal[0] in saved: completed[goal[0]] = true
	kills = maxi(0,int(data.get("kills",0)))
	alive_seconds = maxf(0.0,float(data.get("alive_seconds",0.0)))
