extends RefCounted
## Regras independentes da cena. Cada instância representa uma partida.
const WEAPONS = {
	"pistol": {"damage":20,"interval":0.38,"capacity":12,"cost":5,"batch":24},
	"rifle": {"damage":25,"interval":0.19,"capacity":24,"cost":8,"batch":30},
	"heavy": {"damage":36,"interval":0.28,"capacity":18,"cost":10,"batch":24},
	"legendary": {"damage":65,"interval":0.12,"capacity":40,"cost":0,"batch":0},
}
const LEVEL_XP = [0, 30, 85, 170, 300, 480, 720]
# Each earned stage offers an exclusive choice, in order. Unspent stages persist until death.
const EVOLUTION = {
	2: ["rifle", "heavy"],
	3: ["miner", "medic"],
	4: ["supplier", "quick_reload"],
	5: ["armor", "runner"],
	6: ["recycler", "hunter"],
	7: ["prospector", "field_medic"],
}
const EVOLUTION_LABELS = {
	"rifle":"Rifle | maior cadência", "heavy":"Pesada | maior dano",
	"miner":"Minerador | +2 ferro por golpe", "medic":"Médico | +10 HP por comida",
	"supplier":"Suprimentos | +8 balas por criação", "quick_reload":"Recarga rápida | 0,8 s",
	"armor":"Resistência | +25 HP máximo", "runner":"Velocidade | +20% ao andar",
	"recycler":"Reciclador | -2 ferro por fabricação", "hunter":"Caçador | +1 comida por zumbi",
	"prospector":"Prospector | +2 ferro por golpe", "field_medic":"Socorrista | +15 HP por comida",
}
const WOOD_PER_HIT := 4
# Shared fictional ammunition pool: same recipe for every survival weapon.
const SURVIVAL_AMMO_COST := 5
const SURVIVAL_AMMO_BATCH := 24
const SURVIVAL_XP = [0,30,84,162,264,390,540,714,912,1134,1380,1650,1944,2262,2604,2970,3360,3774,4212,4674,5160,5670,6204,6762,7344,7950,8580,9234]
const SKILLS = {
	"gather":{"name":"Coleta","desc":"+2 madeira e +1 pedra por grau"},
	"mining":{"name":"Desmontagem","desc":"+2 ferro por grau ao desmontar um veículo"},
	"combat":{"name":"Combate","desc":"+15% dano por grau"},
	"vitality":{"name":"Vitalidade","desc":"+15 vida maxima por grau"},
	"agility":{"name":"Agilidade","desc":"+8% velocidade por grau"},
	"farming":{"name":"Agricultura","desc":"+1 produto por colheita por grau"},
	"survival":{"name":"Sobrevivencia","desc":"-10% consumo de fome/sede por grau"},
	"reload":{"name":"Recarga","desc":"-10% tempo de recarga por grau"},
	"maintenance":{"name":"Manutencao","desc":"-1 material de reparo por grau (minimo 1)"},
}
const TOOL_NAMES = ["Ferramenta de madeira","Ferramenta de pedra","Ferramenta de ferro","Ferramenta de aco"]
const TOOL_LIFE := [0, 90, 180, 300]
const PROTECTION = preload("res://game/protection.gd")
const ARMOR_NAMES = PROTECTION.NAMES
const ARMOR_LIFE = PROTECTION.LIFE
const ARMOR_REDUCTION = PROTECTION.REDUCTION
const SMELT_RECIPES = {
	"iron":{"name":"Ferro refinado","input":"raw_iron","amount":5,"output":"iron","yield":5,"seconds":10.0},
	"copper":{"name":"Cobre refinado","input":"raw_copper","amount":5,"output":"copper","yield":5,"seconds":12.0},
	"steel":{"name":"Aco","input":"iron","amount":5,"output":"steel","yield":3,"seconds":18.0},
}
const CARRY = preload("res://game/carry_slots.gd")
const BLUEPRINTS = preload("res://game/blueprints.gd")
const GEAR = {
	"wood_pick":{"name":"Picareta de madeira","kind":"pick","grade":0,"wood":4,"stone":0,"iron":0,"tier":0,"level":1,"bench":false},
	"wood_axe":{"name":"Machado de madeira","kind":"axe","grade":0,"wood":4,"stone":0,"iron":0,"tier":0,"level":1,"bench":false},
	"stone_axe":{"name":"Machado de pedra","kind":"axe","grade":1,"wood":4,"stone":8,"iron":0,"tier":0,"level":1,"bench":false},
	"iron_axe":{"name":"Machado de ferro","kind":"axe","grade":2,"wood":6,"stone":0,"iron":12,"tier":1,"level":2,"bench":true},
	"steel_axe":{"name":"Machado de aco","kind":"axe","grade":3,"wood":6,"stone":0,"iron":0,"steel":9,"tier":2,"level":5,"bench":true},
	"stone_tool":{"name":"Picareta de pedra","kind":"pick","grade":1,"wood":4,"stone":8,"iron":0,"tier":0,"level":1,"bench":false},
	"iron_tool":{"name":"Picareta de ferro","kind":"pick","grade":2,"wood":6,"stone":0,"iron":12,"tier":1,"level":2,"bench":true},
	"steel_tool":{"name":"Picareta de aco","kind":"pick","grade":3,"wood":6,"stone":0,"iron":0,"steel":9,"tier":2,"level":5,"bench":true},
	"pistol":{"name":"Pistola","wood":4,"stone":0,"iron":14,"tier":1,"level":2,"bench":true},
	"rifle":{"name":"Rifle","wood":10,"stone":0,"iron":30,"tier":2,"level":4,"bench":true},
	"heavy":{"name":"Arma pesada","wood":12,"stone":0,"iron":42,"tier":2,"level":6,"bench":true},
}
const MAG_UPGRADES := {
	"pistol":{"bonus":4,"iron":6,"level":3},
	"rifle":{"bonus":8,"iron":10,"level":5},
	"heavy":{"bonus":6,"iron":12,"level":7},
}
const ARMOR_RECIPES := {
	"iron_armor":{"tier":1,"level":3,"tool":2,"iron":18,"steel":0,"wood":4},
	"steel_armor":{"tier":2,"level":6,"tool":3,"iron":0,"steel":12,"wood":6},
}
var survival_mode := false
const HAND_SLOTS = preload("res://game/hand_slots.gd")
const TOOL_PARTS = preload("res://game/tool_parts.gd")
# Transient context for a synchronous secondary strike; never written into saves.
var support_tool_context: Dictionary = {}


const LEGEND_DURATION = 180.0
const BOSS_RESPAWN = 60.0
var time := 0.0
var players: Dictionary = {}
var boss_alive := true
var boss_at := 0.0
var holder := ""
var legend_until := 0.0

func join(id: String) -> Dictionary:
	var p := {"id":id,"hp":100,"iron":0,"wood":0,"food":0,"xp":0,"score":0,"level":1,"weapon":"pistol","ammo":24,"clip":12,"legend_clip":0,"alive":true,"last_shot":-100.0,"reload_at":0.0,"reload_duration":1.1,"evolution_stage":1,"perks":[]}
	if survival_mode:
		p.merge({"stone":0,"raw_iron":0,"coal":0,"steel":0,"raw_copper":0,"copper":0,"glass":0,"fuel":0,"tool_tier":0,"owned_weapons":[],"blueprints":[],"mag_upgrades":[],"skills":{},"skill_points":0,"tool_wear":0,"armor_tier":0,"armor_wear":0,"armor_reserve":{},"ammo":0,"clip":0},true)
	players[id] = p
	return p

func living(id: String) -> Dictionary:
	var p: Dictionary = players.get(id, {})
	return p if p.get("alive", false) else {}

func gain(p: Dictionary, xp: int, score: int) -> void:
	var old_level := int(p.level)
	p.xp += maxi(0,xp)
	p.score += score
	var thresholds: Array=level_thresholds()
	for i in range(thresholds.size()):
		if int(p.xp) >= int(thresholds[i]): p.level = i + 1
	if survival_mode: p.skill_points=int(p.get("skill_points",0))+maxi(0,int(p.level)-old_level)

func level_thresholds() -> Array:
	return SURVIVAL_XP if survival_mode else LEVEL_XP

func skill_rank(id: String, key: String) -> int:
	return clampi(int(players.get(id,{}).get("skills",{}).get(key,0)),0,3)

func spend_skill(id: String, key: String) -> bool:
	var p := living(id)
	if not survival_mode or p.is_empty() or not SKILLS.has(key) or int(p.get("skill_points",0))<=0 or skill_rank(id,key)>=3: return false
	p.skills[key]=skill_rank(id,key)+1
	p.skill_points-=1
	if key=="vitality": p.hp=mini(int(p.hp)+15,max_health(id))
	return true

func tool_tier(id: String) -> int:
	return clampi(int(players.get(id,{}).get("tool_tier",0)),0,3)

# Each tool is a separate instance. Legacy tier remains the highest unlocked grade.
static func item_name(item: Dictionary) -> String:
	if item.get("kind","")=="rod": return CARRY.RODS.name_for(int(item.get("tier",0)))
	return ("Machado" if item.get("kind", "pick")=="axe" else "Picareta")+" de "+["madeira","pedra","ferro","aço"][clampi(int(item.get("tier",0)),0,3)]

func ensure_tools(id: String) -> void:
	var p: Dictionary=players.get(id,{})
	if not survival_mode or p.is_empty() or p.get("tools") is Array: return
	var legacy: int=clampi(int(p.get("tool_tier",0)),0,3)
	var wear: int=clampi(int(p.get("tool_wear",0)),0,int(TOOL_LIFE[legacy]))
	p.tools=[{"id":1,"kind":"axe","tier":0,"wear":0},{"id":2,"kind":"pick","tier":0,"wear":0}]
	p.next_tool_id=3
	p.active_tool=1
	if legacy>0:
		add_tool(id,"axe",legacy,wear)
		add_tool(id,"pick",legacy,wear)
		p.item_hotbar=["item:3","item:4","weapon","build","eat","farm","fish","light"]

func add_tool(id: String, kind: String, tier: int, wear: int=0) -> int:
	ensure_tools(id)
	var p: Dictionary=players.get(id,{})
	if p.is_empty() or not kind in ["axe","pick"]: return -1
	var uid: int=int(p.get("next_tool_id",3))
	p.next_tool_id=uid+1
	p.tools.append({"id":uid,"kind":kind,"tier":tier,"wear":wear})
	p.tool_tier=maxi(int(p.get("tool_tier",0)),tier)
	p.active_tool=uid
	p.tool_wear=wear
	return uid

func tool_items(id: String) -> Array:
	ensure_tools(id)
	return players.get(id,{}).get("tools",[])

func find_tool(id: String, uid: int) -> Dictionary:
	for item in tool_items(id):
		if int(item.id)==uid: return item
	return {}

func active_tool(id: String) -> Dictionary:
	ensure_tools(id)
	var p: Dictionary=players.get(id,{})
	return find_tool(id,int(support_tool_context.get(id,p.get("active_tool",1))))

func begin_support_tool(id: String) -> bool:
	if not survival_mode or support_tool_context.has(id): return false
	var uid: int=HAND_SLOTS.support_tool_id(living(id))
	if uid<0 or find_tool(id,uid).is_empty(): return false
	support_tool_context[id]=uid
	return true

func end_support_tool(id: String) -> void:
	support_tool_context.erase(id)

func equip_tool(id: String, uid: int) -> bool:
	var item: Dictionary=find_tool(id,uid)
	if living(id).is_empty() or item.is_empty(): return false
	players[id].active_tool=uid
	players[id].tool_wear=int(item.wear)
	return true

func equip_tool_kind(id: String, kind: String) -> bool:
	var best: Dictionary={}
	for item in tool_items(id):
		if item.kind!=kind or (int(item.tier)>0 and int(item.wear)>=int(TOOL_LIFE[int(item.tier)])): continue
		if best.is_empty() or int(item.tier)>int(best.tier) or (int(item.tier)==int(best.tier) and int(item.wear)<int(best.wear)): best=item
	return not best.is_empty() and equip_tool(id,int(best.id))

func tool_kind(id: String) -> String:
	return str(active_tool(id).get("kind","pick")) if survival_mode else "pick"

func tool_remaining(id: String) -> int:
	var item: Dictionary=active_tool(id)
	if item.get("kind","")=="rod": return 0
	var tier: int=int(item.get("tier",0))
	return maxi(0,int(TOOL_LIFE[tier])-int(item.get("wear",0)))

func effective_tool_tier(id: String) -> int:
	if not survival_mode: return tool_tier(id)
	var item: Dictionary=active_tool(id)
	return 0 if item.get("kind","")=="rod" else int(item.get("tier",0))

func usable_tool(id: String) -> bool:
	if not survival_mode: return true
	var item: Dictionary=active_tool(id)
	return not item.is_empty() and item.get("kind","")!="rod" and (int(item.tier)==0 or tool_remaining(id)>0)

func tool_matches(id: String, material: String) -> bool:
	if not survival_mode: return true
	if not usable_tool(id): return false
	if material=="wood": return tool_kind(id)=="axe"
	if material in ["stone","ore","coal","copper"]: return tool_kind(id)=="pick"
	return true

func wear_tool(id: String) -> bool:
	var item: Dictionary=active_tool(id)
	if not survival_mode or living(id).is_empty() or item.is_empty() or int(item.tier)==0 or tool_remaining(id)==0: return false
	item.wear=mini(int(TOOL_LIFE[int(item.tier)]),int(item.wear)+1)
	if int(players[id].get("active_tool",-1))==int(item.id):
		players[id].tool_wear=int(item.wear)
	return tool_remaining(id)==0

func repair_discount(id: String, cost: int) -> int:
	return maxi(1,cost-skill_rank(id,"maintenance")) if survival_mode else cost

func repair_tool(id: String, bench: bool) -> String:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not bench: return "Use a bancada (F8)"
	var item: Dictionary=active_tool(id)
	var tier: int=int(item.get("tier",0))
	if item.get("kind","")=="rod" or tier==0 or int(item.get("wear",0))<=0: return "Ferramenta nao precisa de reparo"
	var key: String=["wood","stone","iron","steel"][tier]
	var cost: int=maxi(1,ceili(float(item.get("wear",0))*float([0,4,6,4][tier])/float(TOOL_LIFE[tier])))
	cost=repair_discount(id,cost)
	if int(p.get(key,0))<cost: return "Reparo: precisa de %d %s" % [cost,{"stone":"pedra","iron":"ferro","steel":"aco"}[key]]
	p[key]=int(p.get(key,0))-cost
	p.tool_wear=0
	item.wear=0
	return "Ferramenta reparada!"

func armor_tier(id: String) -> int:
	return clampi(int(players.get(id,{}).get("armor_tier",0)),0,2)

func armor_remaining(id: String) -> int:
	return maxi(0,int(ARMOR_LIFE[armor_tier(id)])-int(players.get(id,{}).get("armor_wear",0)))

# Equipped torso uses the legacy tier/wear fields. Unworn pieces retain their own wear.
func armor_reserve(id: String) -> Dictionary:
	var p: Dictionary=players.get(id,{})
	if p.is_empty(): return {}
	if not p.get("armor_reserve") is Dictionary: p.armor_reserve={}
	return p.armor_reserve

func owns_armor(id: String, tier: int) -> bool:
	return tier in [1,2] and (armor_tier(id)==tier or armor_reserve(id).has(str(tier)))

func armor_piece_wear(id: String, tier: int) -> int:
	if not owns_armor(id,tier): return -1
	var wear: int=int(players[id].get("armor_wear",0)) if armor_tier(id)==tier else int(armor_reserve(id).get(str(tier),0))
	return clampi(wear,0,int(ARMOR_LIFE[tier]))

func equip_armor(id: String, tier: int) -> bool:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not tier in [0,1,2]: return false
	var old: int=armor_tier(id)
	if old==tier: return true
	if tier!=0 and not owns_armor(id,tier): return false
	# Commit only if the removed torso piece can occupy a physical slot.
	var trial: Dictionary=p.duplicate(true)
	CARRY.sync(trial)
	if not trial.get("armor_reserve") is Dictionary: trial.armor_reserve={}
	var reserve: Dictionary=trial.armor_reserve
	var wear: int=armor_piece_wear(id,tier) if tier!=0 else 0
	var target_index: int=trial.carry_slots.find("armor:%d" % tier) if tier!=0 else -1
	if old!=0:
		var index: int=target_index if target_index>=0 else trial.carry_slots.find("")
		if index<0: return false
		reserve[str(old)]=armor_piece_wear(id,old)
		trial.carry_slots[index]="armor:%d" % old
	elif target_index>=0:
		trial.carry_slots[target_index]=""
	if tier!=0: reserve.erase(str(tier))
	trial.armor_tier=tier
	trial.armor_wear=wear
	CARRY.sync(trial)
	p.merge(trial,true)
	return true

func craft_armor(id: String, key: String, bench: bool, drop_output: Callable=Callable()) -> String:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not ARMOR_RECIPES.has(key): return "Receita indisponivel"
	if not bench: return "Use a bancada (F8)"
	var r: Dictionary=ARMOR_RECIPES[key]
	if owns_armor(id,int(r.tier)): return "Proteção ja fabricada; use reparo"
	if not BLUEPRINTS.known(p,key): return "Projeto desconhecido. Explore os locais abandonados."
	if int(p.level)<int(r.level) or tool_tier(id)<int(r.tool): return "Requer nivel %d e ferramenta de grau %d" % [int(r.level),int(r.tool)+1]
	for material in ["wood","iron","steel"]:
		if int(p.get(material,0))<int(r[material]): return "Materiais insuficientes"
	var trial: Dictionary=p.duplicate(true)
	for material in ["wood","iron","steel"]: trial[material]=int(trial.get(material,0))-int(r[material])
	CARRY.sync(trial)
	var old: int=armor_tier(id)
	if old!=0:
		var index: int=trial.carry_slots.find("")
		if index<0:
			if not drop_output.is_valid() or not bool(drop_output.call({"equipment":{"kind":"armor","tier":int(r.tier),"wear":0}})):
				return "Sem espaço para guardar a proteção equipada ou largar o novo colete."
			p.merge(trial,true)
			gain(p,25,0)
			return "Proteção fabricada! Resultado no chão."
		if not trial.get("armor_reserve") is Dictionary: trial.armor_reserve={}
		trial.armor_reserve[str(old)]=armor_piece_wear(id,old)
		trial.carry_slots[index]="armor:%d" % old
	trial.armor_tier=int(r.tier)
	trial.armor_wear=0
	CARRY.sync(trial)
	p.merge(trial,true)
	gain(p,25,0)
	return "Proteção fabricada e equipada!"

func repair_armor(id: String, bench: bool) -> String:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not bench: return "Use a bancada (F8)"
	var tier: int=armor_tier(id)
	if tier==0 or int(p.get("armor_wear",0))<=0: return "Proteção nao precisa de reparo"
	var key: String="iron" if tier==1 else "steel"
	var cost: int=maxi(1,ceili(float(p.get("armor_wear",0))*float(8 if tier==1 else 6)/float(ARMOR_LIFE[tier])))
	cost=repair_discount(id,cost)
	if int(p.get(key,0))<cost: return "Reparo: precisa de %d %s" % [cost,"ferro" if tier==1 else "aco"]
	p[key]=int(p.get(key,0))-cost
	p.armor_wear=0
	return "Proteção reparada!"

func equipment_status(id: String) -> String:
	var item: Dictionary=active_tool(id)
	var tier: int=int(item.get("tier",0))
	var armor: int=armor_tier(id)
	var condition: String="P: pescar" if item.get("kind","")=="rod" else ("reserva básica" if tier==0 else "%d/%d" % [tool_remaining(id),TOOL_LIFE[tier]])
	return "%s: %s | %s %d/%d" % [item_name(item),condition,ARMOR_NAMES[armor],armor_remaining(id),ARMOR_LIFE[armor]]

func tool_damage(id: String) -> int:
	return roundi(float([10,18,28,40][effective_tool_tier(id)])*(1.0+0.15*skill_rank(id,"combat"))) if survival_mode else 12

func stone_amount(id: String) -> int:
	return 3+effective_tool_tier(id)+skill_rank(id,"gather")

func wood_amount(id: String) -> int:
	return WOOD_PER_HIT+effective_tool_tier(id)*2+skill_rank(id,"gather")*2 if survival_mode else WOOD_PER_HIT

func gather_stone(id: String, limit: int=2147483647) -> bool:
	var p := living(id)
	if p.is_empty() or not tool_matches(id,"stone"): return false
	var amount := mini(stone_amount(id),limit)
	if amount<=0: return false
	p.stone=int(p.get("stone",0))+amount
	gain(p,amount,0)
	return true

func gun_owned(id: String) -> bool:
	var p: Dictionary=players.get(id,{})
	return not survival_mode or str(p.get("weapon","")) in p.get("owned_weapons",[])

func equip_gun(id: String, key: String) -> bool:
	var p := living(id)
	if p.is_empty() or key not in p.get("owned_weapons",[]): return false
	if str(p.weapon)!=key:
		p.ammo+=int(p.clip)
		p.clip=0
		p.weapon=key
		p.reload_at=0.0
	return true

func craft_gear(id: String, key: String, bench: bool, drop_output: Callable=Callable(), assembly: bool=false) -> String:
	var p := living(id)
	if p.is_empty() or not GEAR.has(key): return "Receita indisponivel"
	if assembly and (not survival_mode or not TOOL_PARTS.ASSEMBLY.has(key)): return "Montagem indisponível"
	ensure_tools(id)
	if key in p.get("owned_weapons",[]):
		equip_gun(id,key)
		return "Arma equipada. R recarrega."
	var r: Dictionary=GEAR[key]
	if int(p.level)<int(r.level) or tool_tier(id)<int(r.tier): return "Requer nivel %d e ferramenta de grau %d" % [int(r.level),int(r.tier)+1]
	if bool(r.bench) and not bench: return "Aproxime-se da bancada de fabricacao (F8)"
	if survival_mode and not BLUEPRINTS.known(p,key): return "Projeto desconhecido. Explore os locais abandonados."
	var cost: Dictionary={}
	if assembly:
		cost=TOOL_PARTS.ASSEMBLY[key]
	else:
		for material in ["wood","stone","iron","steel"]: cost[material]=int(r.get(material,0))
	for material in cost:
		if int(p.get(material,0))<int(cost[material]): return "Componentes insuficientes" if assembly else "Materiais insuficientes"
	if survival_mode and p.has("carry_slots"):
		var trial: Dictionary=p.duplicate(true)
		for material in cost: trial[material]=int(trial.get(material,0))-int(cost[material])
		if not CARRY.room(trial):
			var equipment: Dictionary={"kind":str(r.kind),"tier":int(r.grade),"wear":0} if r.has("kind") else {"kind":"gun","model":key}
			if not drop_output.is_valid() or not bool(drop_output.call({"equipment":equipment})):
				return "Sem espaço para equipamento ou para largá-lo no chão."
			for material in cost: p[material]=int(trial.get(material,0))
			CARRY.sync(p)
			gain(p,15+int(r.iron),0)
			return "%s fabricado! Resultado no chão." % str(r.name)
	for material in cost: p[material]=int(p.get(material,0))-int(cost[material])
	if r.has("kind"):
		add_tool(id,str(r.kind),int(r.grade))
	else:
		p.owned_weapons.append(key)
		equip_gun(id,key)
	if survival_mode and p.has("carry_slots"): CARRY.sync(p)
	gain(p,15+int(r.iron),0)
	return "%s %s!" % [str(r.name),"fabricado" if r.get("kind", "") == "axe" else "fabricada"]


func has_perk(id: String, perk: String) -> bool:
	return perk in players.get(id, {}).get("perks", [])

func max_health(id: String) -> int:
	return 100+15*skill_rank(id,"vitality") if survival_mode else (125 if has_perk(id,"armor") else 100)

func walk_speed(id: String) -> float:
	return 6.0*(1.0+0.08*skill_rank(id,"agility")) if survival_mode else (7.2 if has_perk(id,"runner") else 6.0)

func mining_amount(id: String) -> int:
	return 2+effective_tool_tier(id)*2+skill_rank(id,"mining")*2 if survival_mode else 4 + (2 if has_perk(id,"miner") else 0) + (2 if has_perk(id,"prospector") else 0)

func next_evolution(id: String) -> Array:
	var p := living(id)
	if p.is_empty() or survival_mode: return []
	var stage := int(p.get("evolution_stage",1))+1
	if stage > int(p.level): return []
	return EVOLUTION.get(stage, [])

func mine(id: String, amount: int) -> bool:
	var p := living(id)
	if p.is_empty() or amount <= 0: return false
	p.iron += amount
	gain(p, amount * 2, amount)
	return true

func mine_raw(id: String, amount: int) -> bool:
	var p := living(id)
	if not survival_mode or p.is_empty() or not tool_matches(id,"ore") or effective_tool_tier(id)<1 or amount<=0: return false
	p.raw_iron=int(p.get("raw_iron",0))+amount
	gain(p,amount*2,0)
	return true

func mine_coal(id: String, amount: int) -> bool:
	var p := living(id)
	if not survival_mode or p.is_empty() or not tool_matches(id,"ore") or effective_tool_tier(id)<1 or amount<=0: return false
	p.coal=int(p.get("coal",0))+amount
	gain(p,amount*2,0)
	return true

func mine_copper(id: String, amount: int) -> bool:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not tool_matches(id,"ore") or effective_tool_tier(id)<1 or amount<=0: return false
	p.raw_copper=int(p.get("raw_copper",0))+amount
	gain(p,amount*2,0)
	return true

func start_smelting(id: String, station: Dictionary, recipe: String="iron", fuel: String="wood") -> bool:
	var p := living(id)
	if not survival_mode or p.is_empty() or float(station.get("smelt_left",0))>0 or int(station.get("smelt_output",0))>0: return false
	if not SMELT_RECIPES.has(recipe) or fuel not in ["wood","coal"]: return false
	if recipe=="steel" and (tool_tier(id)<2 or int(p.level)<4 or fuel!="coal"): return false
	var r: Dictionary=SMELT_RECIPES[recipe]
	var material_key: String=r.input
	var fuel_cost: int=2 if fuel=="wood" or recipe=="steel" else 1
	if int(p.get(material_key,0))<int(r.amount) or int(p.get(fuel,0))<fuel_cost: return false
	p[material_key]=int(p[material_key])-int(r.amount)
	p[fuel]=int(p[fuel])-fuel_cost
	station.smelt_left=float(r.seconds)
	station.smelt_output=int(r["yield"])
	station.smelt_kind=str(r.output)
	return true

func collect_smelting(id: String, station: Dictionary) -> bool:
	var p := living(id)
	var amount := int(station.get("smelt_output",0))
	if not survival_mode or p.is_empty() or float(station.get("smelt_left",0))>0 or amount<=0: return false
	var key: String=str(station.get("smelt_kind","iron"))
	if key not in ["iron","steel","copper"]: key="iron"
	if CARRY.space_for(p,key)<amount: return false
	station.smelt_output=0
	p[key]=int(p.get(key,0))+amount
	gain(p,8 if key=="steel" else 5,0)
	return true

func gather_wood(id: String, limit: int=2147483647) -> bool:
	var p := living(id)
	if p.is_empty() or not tool_matches(id,"wood"): return false
	var amount := mini(wood_amount(id),limit)
	if amount<=0: return false
	p.wood += amount
	gain(p,amount*2,amount)
	return true

func pay_wood(id: String, cost: int) -> bool:
	var p := living(id)
	if p.is_empty() or cost<=0 or int(p.wood)<cost: return false
	p.wood -= cost
	return true

func zombie(id: String, food: int, xp: int) -> bool:
	var p := living(id)
	if p.is_empty() or food < 0 or xp < 0: return false
	p.food += food + (1 if food>0 and has_perk(id,"hunter") else 0)
	gain(p, xp, xp)
	return true

func eat(id: String) -> bool:
	var p := living(id)
	if p.is_empty() or p.food < 1 or p.hp >= max_health(id): return false
	p.food -= 1
	p.hp = mini(max_health(id), p.hp + 25 + (10 if has_perk(id,"medic") else 0) + (15 if has_perk(id,"field_medic") else 0))
	return true

func has_legend(id: String) -> bool:
	return holder == id and time < legend_until

func active(id: String) -> String:
	return "legendary" if has_legend(id) else str(players[id].weapon)

func clip_key(id: String) -> String:
	return "legend_clip" if has_legend(id) else "clip"

# Shared read-only validation for the physical workbench and its UI.
func survival_ammo_error(id: String, at_bench: bool=false, allow_drop: bool=false) -> String:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty(): return "Jogador indisponivel"
	if not at_bench: return "Use a bancada de trabalho (F8)"
	if int(p.iron)<SURVIVAL_AMMO_COST: return "Precisa de %d ferro" % SURVIVAL_AMMO_COST
	if p.has("carry_slots"):
		var trial: Dictionary=p.duplicate(true)
		trial.iron-=SURVIVAL_AMMO_COST
		if not allow_drop and CARRY.space_for(trial,"ammo")<SURVIVAL_AMMO_BATCH: return "Sem espaço para a munição. Libere um espaço ou fabrique uma mochila."
	return ""

func craft(id: String, at_bench: bool=false, drop_output: Callable=Callable()) -> bool:
	var p := living(id)
	if p.is_empty(): return false
	if survival_mode:
		if not survival_ammo_error(id,at_bench,drop_output.is_valid()).is_empty(): return false
		var trial: Dictionary=p.duplicate(true)
		trial.iron-=SURVIVAL_AMMO_COST
		var fit: int=mini(SURVIVAL_AMMO_BATCH,CARRY.space_for(trial,"ammo"))
		var excess: int=SURVIVAL_AMMO_BATCH-fit
		if excess>0 and (not drop_output.is_valid() or not bool(drop_output.call({"ammo":excess}))): return false
		p.iron-=SURVIVAL_AMMO_COST
		p.ammo+=fit
		if p.has("carry_slots"): CARRY.sync(p)
		gain(p,3,0)
		return true
	if not gun_owned(id): return false
	var w: Dictionary = WEAPONS[p.weapon]
	var cost := maxi(1,int(w.cost)-(2 if has_perk(id,"recycler") else 0))
	if p.iron < cost: return false
	p.iron -= cost
	p.ammo += w.batch + (8 if has_perk(id,"supplier") else 0)
	return true

func upgrade(id: String, choice: String) -> bool:
	var p := living(id)
	if p.is_empty() or choice not in next_evolution(id): return false
	if choice in ["rifle","heavy"]:
		if has_legend(id): return false
		p.weapon = choice
		p.ammo = 24
		p.clip = WEAPONS[choice].capacity
		p.reload_at = 0.0
	else:
		p.perks.append(choice)
		if choice == "armor": p.hp += 25
	p.evolution_stage += 1
	return true

func magazine_upgraded(id: String, key: String) -> bool:
	return survival_mode and MAG_UPGRADES.has(key) and key in players.get(id,{}).get("mag_upgrades",[])

func magazine_capacity(id: String) -> int:
	var key: String=active(id)
	var base: int=int(WEAPONS[key].capacity)
	return base+int(MAG_UPGRADES[key].bonus) if magazine_upgraded(id,key) else base

func upgrade_magazine(id: String, key: String, bench: bool) -> String:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not MAG_UPGRADES.has(key): return "Melhoria indisponivel"
	if not bench: return "Use a bancada (F8)"
	if key not in p.get("owned_weapons",[]): return "Fabrique a arma primeiro"
	if magazine_upgraded(id,key): return "Melhoria ja instalada"
	var recipe: Dictionary=MAG_UPGRADES[key]
	if int(p.level)<int(recipe.level): return "Requer nivel %d" % int(recipe.level)
	if int(p.iron)<int(recipe.iron): return "Ferro insuficiente"
	p.iron-=int(recipe.iron)
	var upgrades: Array=p.get("mag_upgrades",[]).duplicate()
	upgrades.append(key)
	p.mag_upgrades=upgrades
	gain(p,8,0)
	return "Melhoria instalada! Recarregue para usar a capacidade extra."

func reload(id: String) -> bool:
	var p := living(id)
	if p.is_empty() or not gun_owned(id) and not has_legend(id): return false
	if p.reload_at > 0 or p[clip_key(id)] >= magazine_capacity(id): return false
	if not has_legend(id) and p.ammo <= 0: return false
	p.reload_duration = 1.1*(1.0-0.1*skill_rank(id,"reload")) if survival_mode else (0.8 if has_perk(id,"quick_reload") else 1.1)
	p.reload_at = time + float(p.reload_duration)
	return true

func fire(id: String) -> int:
	var p := living(id)
	if p.is_empty() or not gun_owned(id) and not has_legend(id): return 0
	var w: Dictionary = WEAPONS[active(id)]
	var key := clip_key(id)
	if p.reload_at > 0 or time - p.last_shot + 0.000001 < w.interval or p[key] <= 0: return 0
	p.last_shot = time
	p[key] -= 1
	return roundi(float(w.damage)*(1.0+0.15*skill_rank(id,"combat"))) if survival_mode else int(w.damage)

func end_legend() -> void:
	if players.has(holder):
		players[holder].legend_clip = 0
		players[holder].reload_at = 0.0
	holder = ""
	legend_until = 0.0
	boss_at = time + BOSS_RESPAWN

func boss_kill(id: String) -> bool:
	var p := living(id)
	if p.is_empty() or not boss_alive: return false
	boss_alive = false
	holder = id
	legend_until = time + LEGEND_DURATION
	p.legend_clip = WEAPONS.legendary.capacity
	p.reload_at = 0.0
	gain(p, 70, 150)
	return true

func hurt(id: String, damage: int, killer: String = "", use_armor: bool=true) -> bool:
	var p := living(id)
	if p.is_empty() or damage <= 0: return false
	if survival_mode and use_armor and armor_remaining(id)>0:
		var absorbed: int=mini(armor_remaining(id),mini(damage-1,roundi(float(damage)*float(ARMOR_REDUCTION[armor_tier(id)]))))
		p.armor_wear=int(p.get("armor_wear",0))+absorbed
		damage-=absorbed
	p.hp = maxi(0, p.hp - damage)
	if p.hp > 0: return false
	p.alive = false
	p.reload_at = 0.0
	var k := living(killer)
	if not k.is_empty() and killer != id: gain(k, 25, 50)
	if holder == id:
		p.legend_clip = 0
		if not k.is_empty() and killer != id and time < legend_until:
			holder = killer
			k.legend_clip = WEAPONS.legendary.capacity
			k.reload_at = 0.0
		else: end_legend()
	return true

func tick(dt: float) -> void:
	time += maxf(0, dt)
	if holder != "" and time >= legend_until: end_legend()
	if not boss_alive and holder == "" and time >= boss_at: boss_alive = true
	for id in players:
		var p: Dictionary = players[id]
		if p.alive and p.reload_at > 0 and time >= p.reload_at:
			var key := clip_key(id)
			var capacity: int = magazine_capacity(id)
			var amount := maxi(0, capacity - p[key])
			if not has_legend(id):
				amount = mini(amount, p.ammo)
				p.ammo -= amount
			p[key] += amount
			p.reload_at = 0.0

func snapshot(id: String) -> Dictionary:
	if not players.has(id): return {}
	var p: Dictionary = players[id]
	return {"max_hp":max_health(id),"hp":p.hp,"iron":p.iron,"stone":p.get("stone",0),"raw_iron":p.get("raw_iron",0),"coal":p.get("coal",0),"steel":p.get("steel",0),"raw_copper":p.get("raw_copper",0),"copper":p.get("copper",0),"glass":p.get("glass",0),"tool_tier":effective_tool_tier(id),"equipment_status":equipment_status(id),"gun_owned":gun_owned(id),"survival_mode":survival_mode,"wood":p.get("wood",0),"food":p.food,"xp":p.xp,"level":p.level,"score":p.score,"ammo":p.ammo,"clip":p[clip_key(id)],"capacity":magazine_capacity(id),"weapon":active(id),"alive":p.alive,"legend":has_legend(id),"legend_left":ceili(maxf(0,legend_until-time)) if has_legend(id) else 0,"boss":boss_alive,"reloading":p.reload_at>0,"reload_progress":clampf(1.0-(float(p.reload_at)-time)/maxf(float(p.get("reload_duration",1.1)),0.001),0.0,1.0) if p.reload_at>0 else 0.0}

func leaderboard() -> Array:
	var rows: Array = []
	for id in players:
		var p: Dictionary = players[id]
		if p.alive:
			rows.append({"id":id,"score":p.score,"level":p.level,"legend":has_legend(id)})
	rows.sort_custom(func(a,b):
		if a.score == b.score: return a.id < b.id
		return a.score > b.score)
	return rows

func component_error(id: String,key: String,at_bench: bool=false) -> String:
	var p: Dictionary=living(id)
	if not survival_mode or p.is_empty() or not TOOL_PARTS.PARTS.has(key): return "Componente indisponível"
	var info: Dictionary=TOOL_PARTS.PARTS[key]
	if bool(info.get("bench",false)) and not at_bench: return "Requer bancada de trabalho"
	if int(p.level)<int(info.get("level",1)) or tool_tier(id)<int(info.get("required",0)):
		return "Requer nível %d e ferramenta grau %d" % [int(info.get("level",1)),int(info.get("required",0))+1]
	for raw in info.cost:
		if int(p.get(raw,0))<int(info.cost[raw]): return "Materiais insuficientes"
	return ""

func craft_component(id: String,key: String,drop_output: Callable=Callable(),at_bench: bool=false) -> String:
	var error: String=component_error(id,key,at_bench)
	if not error.is_empty(): return error
	var p: Dictionary=living(id)
	var info: Dictionary=TOOL_PARTS.PARTS[key]
	var changes: Dictionary={}
	for raw in info.cost: changes[raw]=-int(info.cost[raw])
	var trial: Dictionary=p.duplicate(true)
	if not CARRY.try_change(trial,changes): return "Materiais insuficientes"
	if CARRY.space_for(trial,key)>0:
		changes[key]=1
		if not CARRY.try_change(p,changes): return "Fabricação indisponível"
		return str(info.name)+" fabricado | inventário"
	if not drop_output.is_valid() or not bool(drop_output.call({key:1})): return "Sem espaço no inventário ou no chão"
	CARRY.try_change(p,changes)
	return str(info.name)+" fabricado | no chão"
