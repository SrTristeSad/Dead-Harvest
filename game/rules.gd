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
	players[id] = p
	return p

func living(id: String) -> Dictionary:
	var p: Dictionary = players.get(id, {})
	return p if p.get("alive", false) else {}

func gain(p: Dictionary, xp: int, score: int) -> void:
	p.xp += xp
	p.score += score
	for i in range(LEVEL_XP.size()):
		if p.xp >= LEVEL_XP[i]: p.level = i + 1

func has_perk(id: String, perk: String) -> bool:
	return perk in players.get(id, {}).get("perks", [])

func max_health(id: String) -> int:
	return 125 if has_perk(id,"armor") else 100

func walk_speed(id: String) -> float:
	return 7.2 if has_perk(id,"runner") else 6.0

func mining_amount(id: String) -> int:
	return 4 + (2 if has_perk(id,"miner") else 0) + (2 if has_perk(id,"prospector") else 0)

func next_evolution(id: String) -> Array:
	var p := living(id)
	if p.is_empty(): return []
	var stage := int(p.get("evolution_stage",1))+1
	if stage > int(p.level): return []
	return EVOLUTION.get(stage, [])

func mine(id: String, amount: int) -> bool:
	var p := living(id)
	if p.is_empty() or amount <= 0: return false
	p.iron += amount
	gain(p, amount * 2, amount)
	return true

func gather_wood(id: String) -> bool:
	var p := living(id)
	if p.is_empty(): return false
	p.wood += WOOD_PER_HIT
	gain(p,WOOD_PER_HIT*2,WOOD_PER_HIT)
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

func craft(id: String) -> bool:
	var p := living(id)
	if p.is_empty(): return false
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

func reload(id: String) -> bool:
	var p := living(id)
	if p.is_empty(): return false
	var w: Dictionary = WEAPONS[active(id)]
	if p.reload_at > 0 or p[clip_key(id)] >= w.capacity: return false
	if not has_legend(id) and p.ammo <= 0: return false
	p.reload_duration = 0.8 if has_perk(id,"quick_reload") else 1.1
	p.reload_at = time + float(p.reload_duration)
	return true

func fire(id: String) -> int:
	var p := living(id)
	if p.is_empty(): return 0
	var w: Dictionary = WEAPONS[active(id)]
	var key := clip_key(id)
	if p.reload_at > 0 or time - p.last_shot + 0.000001 < w.interval or p[key] <= 0: return 0
	p.last_shot = time
	p[key] -= 1
	return w.damage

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

func hurt(id: String, damage: int, killer: String = "") -> bool:
	var p := living(id)
	if p.is_empty() or damage <= 0: return false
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
			var capacity: int = WEAPONS[active(id)].capacity
			var amount := maxi(0, capacity - p[key])
			if not has_legend(id):
				amount = mini(amount, p.ammo)
				p.ammo -= amount
			p[key] += amount
			p.reload_at = 0.0

func snapshot(id: String) -> Dictionary:
	if not players.has(id): return {}
	var p: Dictionary = players[id]
	return {"max_hp":max_health(id),"hp":p.hp,"iron":p.iron,"wood":p.get("wood",0),"food":p.food,"xp":p.xp,"level":p.level,"score":p.score,"ammo":p.ammo,"clip":p[clip_key(id)],"weapon":active(id),"alive":p.alive,"legend":has_legend(id),"legend_left":ceili(maxf(0,legend_until-time)) if has_legend(id) else 0,"boss":boss_alive,"reloading":p.reload_at>0,"reload_progress":clampf(1.0-(float(p.reload_at)-time)/maxf(float(p.get("reload_duration",1.1)),0.001),0.0,1.0) if p.reload_at>0 else 0.0}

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
