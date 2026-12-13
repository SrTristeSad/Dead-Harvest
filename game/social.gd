extends RefCounted
## Persistent identities and lightweight daily routines, no background simulation.
const PEOPLE := {
	"farm":{"name":"Clara","role":"Agricultora","lines":["Uma boa colheita vale mais que uma arma enferrujada.","Quero plantar um pomar quando tudo estiver mais calmo."],"gift":"tomato"},
	"supply":{"name":"Miguel","role":"Comerciante","lines":["Antes eu consertava motores. Agora negocio o que encontro.","Sinto falta de dirigir sem precisar olhar para tras."],"gift":"fish"},
	"clinic":{"name":"Helena","role":"Medica","lines":["Nao posso salvar todo mundo, mas posso tentar.","Um lugar tranquilo para dormir seria um luxo."],"gift":"carrot"}
}
const REPLACEMENTS := {"farm":["Livia","Rosa","Nina"],"supply":["Rafael","Davi","Lucas"],"clinic":["Sofia","Alice","Marina"]}
const RESIDENT = preload("res://game/resident.gd")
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
	return {"name":name_value,"generation":generation,"hp":100,"bond":0,"relation":"conhecido","talk_day":-1,"gift_day":-1,"dead_at":-1.0,"at_home":false,"help_farm":false}

func register(id: String, at: Vector3) -> void:
	var entry := fresh(id)
	entry["work"]=at
	residents[id]=entry
	spawn_visual(id)

func spawn_visual(id: String) -> void:
	var r: Dictionary=residents[id]
	if int(r.hp)<=0: return
	var w=survival.world
	var node=RESIDENT.new()
	node.world=w
	node.collision_layer=8
	node.collision_mask=1 | 2 | 4 | 8
	node.floor_snap_length=0.45
	var shape := CapsuleShape3D.new()
	shape.height=1.8
	shape.radius=0.38
	var collider := CollisionShape3D.new()
	collider.shape=shape
	node.add_child(collider)
	node.set_meta("resident_id",id)
	w.add_child(node)
	var start: Vector3=r.get("position",(home if bool(r.at_home) and home!=Vector3.INF else r.work)+Vector3(0,0.9,0))
	node.position=start
	var art: Node3D=w.model(node,"res://assets/characters/Characters_Sam.gltf",Vector3(0,-0.9,0),1.75)
	if is_instance_valid(art):
		var anims := art.find_children("*","AnimationPlayer",true,false)
		if not anims.is_empty():
			node.animation=anims[0]
			for key in node.animation.get_animation_list():
				if str(key).get_file() in ["Idle","Walk","Run"]: node.animation.get_animation(key).loop_mode=Animation.LOOP_LINEAR
			node.play_anim("Idle")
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
		r.label.text="%s | %s\n%d HP | %s" % [r.name,PEOPLE[id].role,int(r.hp),r.node.mode]

func alive(id: String) -> bool:
	return residents.has(id) and int(residents[id].hp)>0

func available(id: String) -> bool:
	if not alive(id): return false
	var r: Dictionary=residents[id]
	if bool(r.at_home): return false
	if not is_instance_valid(r.get("node")): return true # state-only tests
	return r.node.mode=="trabalho" and RESIDENT.flat(r.node.global_position,r.work).length()<1.5

func targets() -> Array[Node3D]:
	var result: Array[Node3D]=[]
	for id in residents:
		if alive(id) and is_instance_valid(residents[id].get("node")) and not residents[id].node.is_queued_for_deletion():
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
	if is_instance_valid(r.get("node")):
		r.node.set_deferred("collision_layer",0)
		r.node.set_deferred("collision_mask",0)
		r.node.queue_free()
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

func toggle_help(id: String) -> String:
	if not alive(id) or partner!=id or residents[id].relation!="casamento": return "Apenas seu conjuge pode ajudar na fazenda."
	var r: Dictionary=residents[id]
	r.help_farm=not bool(r.help_farm)
	return "Vou colher quando estiver em casa e em seguranca." if r.help_farm else "Deixo a colheita por sua conta."

func tick(dt: float) -> void:
	clock+=dt
	var refresh_labels := clock>=1.0
	if refresh_labels: clock=0.0
	var w=survival.world
	var t: float=w.rules.time
	var hour: float=w.DAY_CYCLE.hour_at(t)
	for id in residents.keys():
		if not alive(id):
			if refresh_labels and replace_due(id,t):
				spawn_visual(id)
				w.message("%s chegou a cidade e assumiu o comercio." % residents[id].name)
			continue
		var r: Dictionary=residents[id]
		var node=r.get("node")
		if not is_instance_valid(node): continue
		var wants_home: bool=id==partner and r.relation=="casamento" and home!=Vector3.INF and (hour>=18.0 or hour<8.0)
		var goal: Vector3=home if wants_home else r.work
		var interacting: bool=survival.market_open and (survival.active_shop==id or survival.social_id==id)
		node.perceive(dt)
		if node.panic>0.0:
			if interacting:
				survival.close_market()
				w.message("%s percebeu perigo e interrompeu o atendimento!" % r.name)
			goal=node.flee_goal(goal)
			var defending: bool=node.defend(dt)
			node.mode="defendendo" if defending or node.defend_cooldown>0.75 else "fugindo"
			node.move_to(goal,dt,true,defending or node.defend_cooldown>0.85)
		else:
			var reached: bool=RESIDENT.flat(node.global_position,goal).length()<0.85
			if reached: r.at_home=wants_home
			elif not wants_home: r.at_home=false
			var help_plot: Dictionary={}
			if wants_home and bool(r.at_home) and bool(r.help_farm) and not interacting and node.help_cooldown<=0:
				help_plot=survival.resident_harvest_target(home,node.global_position)
			if not help_plot.is_empty():
				node.mode="colhendo"
				goal=help_plot.pos
				if RESIDENT.flat(node.global_position,goal).length()<1.25 and absf(node.global_position.y-goal.y)<1.8:
					var ray := PhysicsRayQueryParameters3D.create(node.global_position,goal+Vector3(0,0.3,0),1,[node.get_rid()])
					if w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
						survival.harvest_plot(help_plot,str(r.name))
						node.help_cooldown=3.0
			else:
				node.mode=("em casa" if wants_home else "trabalho") if reached else ("indo para casa" if wants_home else "indo trabalhar")
			node.move_to(goal,dt,false,interacting)
		if refresh_labels: update_label(id)

func record() -> Dictionary:
	var saved := {}
	for id in residents:
		var r: Dictionary=residents[id]
		var data := {}
		for key in ["name","generation","hp","bond","relation","talk_day","gift_day","dead_at","at_home","help_farm"]: data[key]=r[key]
		if is_instance_valid(r.get("node")): data["position"]=r.node.global_position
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
		if is_instance_valid(r.get("node")):
			r.node.set_deferred("collision_layer",0)
			r.node.set_deferred("collision_mask",0)
			r.node.queue_free()
		r.erase("node")
		r.erase("label")
		for key in ["name","generation","hp","bond","relation","talk_day","gift_day","dead_at","at_home","help_farm"]:
			if old.has(key): r[key]=old[key]
		if old.has("position"): r.position=old.position
		spawn_visual(id)
	if not alive(partner): partner=""
