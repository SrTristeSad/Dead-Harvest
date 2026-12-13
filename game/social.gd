extends RefCounted
## Persistent identities and lightweight daily routines, no background simulation.
const PEOPLE := {
	"farm":{"name":"Clara","role":"Agricultora","lines":["Uma boa colheita vale mais que uma arma enferrujada.","Quero plantar um pomar quando tudo estiver mais calmo."],"gift":"tomato"},
	"supply":{"name":"Miguel","role":"Comerciante","lines":["Antes eu consertava motores. Agora negocio o que encontro.","Sinto falta de dirigir sem precisar olhar para tras."],"gift":"fish"},
	"clinic":{"name":"Helena","role":"Medica","lines":["Nao posso salvar todo mundo, mas posso tentar.","Um lugar tranquilo para dormir seria um luxo."],"gift":"carrot"}
}
const REPLACEMENTS := {"farm":["Livia","Rosa","Nina"],"supply":["Rafael","Davi","Lucas"],"clinic":["Sofia","Alice","Marina"]}
const DAY := 720.0
const DATE_SCORE := 20
const MARRY_SCORE := 45
var survival
var residents: Dictionary = {}
var partner := ""
var memorial: Array = []
var home := Vector3.INF
var clock := 0.0

func day_at(t: float) -> int:
	return floori((t+240.0)/DAY)

func fresh(id: String, generation: int=0) -> Dictionary:
	var profile: Dictionary=PEOPLE[id]
	var name_value: String=profile.name
	if generation>0:
		var names: Array=REPLACEMENTS[id]
		name_value=names[(generation-1)%names.size()]
		if generation>names.size(): name_value+=" %d" % generation
	return {"name":name_value,"generation":generation,"hp":100,"bond":0,"relation":"conhecido","talk_day":-1,"gift_day":-1,"dead_at":-1.0,"at_home":false}

func register(id: String, at: Vector3) -> void:
	var entry := fresh(id)
	entry["work"]=at
	residents[id]=entry
	spawn_visual(id)

func spawn_visual(id: String) -> void:
	var r: Dictionary=residents[id]
	if int(r.hp)<=0: return
	var w=survival.world
	var node := Node3D.new()
	node.set_meta("resident_id",id)
	w.add_child(node)
	node.position=(home if bool(r.at_home) and home!=Vector3.INF else r.work)+Vector3(0,0.9,0)
	w.model(node,"res://assets/characters/Characters_Sam.gltf",Vector3(0,-0.9,0),1.75)
	var label := Label3D.new()
	label.position=Vector3(0,1.15,0)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=32
	label.pixel_size=0.007
	node.add_child(label)
	r.node=node
	r.label=label
	update_label(id)

func update_label(id: String) -> void:
	var r: Dictionary=residents[id]
	if is_instance_valid(r.get("label")):
		r.label.text="%s | %s\n%d HP | F7 conversar" % [r.name,PEOPLE[id].role,int(r.hp)]

func alive(id: String) -> bool:
	return residents.has(id) and int(residents[id].hp)>0

func available(id: String) -> bool:
	return alive(id) and not bool(residents[id].at_home)

func targets() -> Array[Node3D]:
	var result: Array[Node3D]=[]
	for id in residents:
		if alive(id) and is_instance_valid(residents[id].get("node")):
			result.append(residents[id].node)
	return result

func nearby() -> String:
	var w=survival.world
	var best := 3.5
	var found := ""
	for node in targets():
		var distance: float=w.player.global_position.distance_to(node.global_position)
		if distance>=best: continue
		var ray := PhysicsRayQueryParameters3D.create(w.player.camera.global_position,node.global_position,1,[w.player.get_rid()])
		if not w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		best=distance
		found=str(node.get_meta("resident_id"))
	return found

func talk(id: String, t: float) -> String:
	if not alive(id): return "Esta pessoa morreu."
	var r: Dictionary=residents[id]
	var day := day_at(t)
	var lines: Array=PEOPLE[id].lines
	if int(r.generation)>0:
		lines=["Cheguei ha pouco. Ainda estou me acostumando com esta cidade.","Quero que o trabalho aqui ajude os sobreviventes a recomeçar."]
	if int(r.talk_day)==day: return "Ja conversamos hoje. Volte amanha."
	r.talk_day=day
	r.bond=mini(100,int(r.bond)+6)
	return str(lines[day%lines.size()])+" (+6 afinidade)"

func gift(id: String, t: float) -> String:
	if not alive(id): return "Esta pessoa morreu."
	var r: Dictionary=residents[id]
	var day := day_at(t)
	if int(r.gift_day)==day: return "Ja recebi um presente hoje."
	var kind: String=PEOPLE[id].gift
	if kind=="fish":
		if survival.homestead.fish<=0: return "%s gosta de peixe. Voce nao tem nenhum." % r.name
		survival.homestead.fish-=1
	else:
		if survival.crop_count(kind)<=0: return "Presente indisponivel: "+str(survival.CROPS[kind].name)
		survival.add_crop(kind,-1)
	r.gift_day=day
	r.bond=mini(100,int(r.bond)+4)
	return "Obrigado pelo presente! (+4 afinidade)"

func date_person(id: String) -> String:
	if not alive(id): return "Pessoa indisponivel."
	var r: Dictionary=residents[id]
	if not partner.is_empty(): return "Voce ja tem um relacionamento."
	if int(r.bond)<DATE_SCORE: return "Ainda precisamos nos conhecer melhor (20 afinidade)."
	partner=id
	r.relation="namoro"
	return "Aceito! Estamos namorando."

func marry(id: String) -> String:
	if not alive(id): return "Pessoa indisponivel."
	var r: Dictionary=residents[id]
	if partner!=id or r.relation!="namoro": return "Precisamos estar namorando primeiro."
	if int(r.bond)<MARRY_SCORE: return "Ainda nao estou pronto para casar (45 afinidade)."
	r.relation="casamento"
	return "Vamos construir uma vida juntos. F8: marcar o lar na fazenda."

func set_home() -> void:
	if not alive(partner) or residents[partner].relation!="casamento":
		survival.world.message("Case primeiro para marcar um lar compartilhado")
		return
	if bool(residents[partner].at_home):
		survival.world.message("Marque outro lar enquanto seu par estiver trabalhando na cidade")
		return
	var at: Vector3=survival.ground_target()
	if not survival.free_spot(at):
		survival.world.message("Mire em solo plano e livre, fora da cidade")
		return
	home=at
	survival.world.message("Lar marcado. Proteja este local; seu par volta a noite.")

func care(id: String) -> String:
	if not alive(id): return "Pessoa indisponivel."
	var r: Dictionary=residents[id]
	if int(r.hp)>=100: return "Nao preciso de cuidados agora."
	var p: Dictionary=survival.world.rules.living("local")
	if p.is_empty() or int(p.food)<=0: return "Voce precisa de uma unidade de comida."
	p.food-=1
	r.hp=mini(100,int(r.hp)+20)
	update_label(id)
	return "Obrigado por cuidar de mim. (+20 vida)"

func damage(id: String, amount: int, t: float) -> bool:
	if not alive(id) or amount<=0: return false
	var r: Dictionary=residents[id]
	r.hp=maxi(0,int(r.hp)-amount)
	if int(r.hp)>0:
		update_label(id)
		return false
	r.dead_at=t
	memorial.append({"name":r.name,"role":PEOPLE[id].role,"relation":r.relation,"day":day_at(t)})
	if partner==id: partner=""
	if is_instance_valid(r.get("node")): r.node.queue_free()
	r.erase("node")
	r.erase("label")
	return true

func hurt(id: String, amount: int) -> void:
	if damage(id,amount,survival.world.rules.time):
		survival.world.message("%s morreu. O servico ficara indisponivel por dois dias." % residents[id].name)
		if survival.market_open and (survival.active_shop==id or survival.social_id==id): survival.close_market()
		survival.save_world(false)

func replace_due(id: String, t: float) -> bool:
	var r: Dictionary=residents[id]
	if int(r.hp)>0 or t-float(r.dead_at)<2.0*DAY: return false
	var replacement := fresh(id,int(r.generation)+1)
	replacement["work"]=r.work
	residents[id]=replacement
	return true

func tick(dt: float) -> void:
	clock+=dt
	if clock<1.0: return
	clock=0.0
	var w=survival.world
	var t: float=w.rules.time
	var hour: float=w.DAY_CYCLE.hour_at(t)
	for id in residents.keys():
		if not alive(id):
			if replace_due(id,t):
				spawn_visual(id)
				w.message("%s chegou a cidade e assumiu o comercio." % residents[id].name)
			continue
		var r: Dictionary=residents[id]
		var wants_home: bool=id==partner and r.relation=="casamento" and home!=Vector3.INF and (hour>=18.0 or hour<8.0)
		if wants_home==bool(r.at_home): continue
		# Do not teleport out of an ongoing encounter or conversation.
		if survival.market_open and (survival.active_shop==id or survival.social_id==id): continue
		var threatened := false
		for mob in w.mobs:
			if is_instance_valid(mob) and not mob.dead and mob.global_position.distance_to(r.node.global_position)<10.0:
				threatened=true
				break
		if threatened: continue
		r.at_home=wants_home
		r.node.position=(home if wants_home else r.work)+Vector3(0,0.9,0)

func record() -> Dictionary:
	var saved := {}
	for id in residents:
		var r: Dictionary=residents[id]
		var data := {}
		for key in ["name","generation","hp","bond","relation","talk_day","gift_day","dead_at","at_home"]: data[key]=r[key]
		saved[id]=data
	return {"residents":saved,"partner":partner,"home":home,"memorial":memorial.duplicate(true)}

func restore(data: Dictionary) -> void:
	home=data.get("home",Vector3.INF)
	partner=str(data.get("partner",""))
	memorial=data.get("memorial",[]).duplicate(true)
	for id in residents:
		var r: Dictionary=residents[id]
		var old: Dictionary=data.get("residents",{}).get(id,{})
		if old.is_empty(): continue
		if is_instance_valid(r.get("node")): r.node.queue_free()
		r.erase("node")
		r.erase("label")
		for key in ["name","generation","hp","bond","relation","talk_day","gift_day","dead_at","at_home"]:
			if old.has(key): r[key]=old[key]
		spawn_visual(id)
	if not alive(partner): partner=""
