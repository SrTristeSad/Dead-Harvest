extends RefCounted
## Small offline production loop: fishing, cooking and chickens.
const RULES = preload("res://game/rules.gd")
const EGG_TIME := 75.0
const FISH_TIME := 8.0
const BITE_TIME := 3.0
const FISH_MOTION = preload("res://game/fishing_motion.gd")
const FISH_SPECIES = preload("res://game/fishing_species.gd")
const FISH_BAIT = preload("res://game/fishing_bait.gd")
const RODS = preload("res://game/fishing_rods.gd")
var cast_left: float = 0.0
var reel_left: float = 0.0
var survival
var rod := false
var fish := 0
var eggs := 0
var chickens := 0 # Purchased animals waiting to be placed.
var pens: Array[Dictionary] = []
var fishing := 0.0
var bite := 0.0
var fishing_at := Vector3.ZERO
var fishing_rod := -1
var fishing_rod_tier: int=0
var hook_fish: int = -1
var bite_species: String=""
var selected_bait: String=""
var active_bait: String=""
var reel_fish: int = -1
var reel_fish_at: Vector3 = Vector3.INF
var cast_at: Vector3 = Vector3.INF
var clock := 0.0

func state() -> Dictionary:
	return survival.world.rules.living("local")

# Keep old counters for loading legacy saves and standalone callers.
func product_count(kind: String) -> int:
	if kind not in ["fish","eggs"]: return 0
	var p: Dictionary=survival.production_state() if is_instance_valid(survival) else {}
	if not p.is_empty(): return int(p.get(kind,0))
	return fish if kind=="fish" else eggs

func receive_product(kind: String, amount: int) -> int:
	if kind not in ["fish","eggs"] or amount<=0: return 0
	var p: Dictionary=survival.production_state() if is_instance_valid(survival) else {}
	if not p.is_empty():
		if not p.get("alive",false): return 0
		var count: int=mini(amount,RULES.CARRY.space_for(p,kind))
		if count<=0: return 0
		var change: Dictionary={}
		change[kind]=count
		return count if RULES.CARRY.try_change(p,change) else 0
	if kind=="fish": fish+=amount
	else: eggs+=amount
	return amount

func near_water() -> bool:
	var w = survival.world
	var p: Vector3 = w.player.global_position
	if p.y > w.terrain.WATER_Y + 2.0: return false
	for radius in [0.0, 1.5, 3.0]:
		for i in range(8):
			var v := Vector2(p.x,p.z)+Vector2.from_angle(TAU*i/8.0)*float(radius)
			if w.terrain.water_depth(v.x,v.y)>0.12: return true
	return false

func rod_owned() -> bool:
	var p: Dictionary=state() if is_instance_valid(survival) else {}
	if not p.get("rod_slots",false): return rod
	for item in p.get("tools",[]):
		if item.get("kind","")=="rod": return true
	return false

func equipped_rod() -> int:
	var p := state()
	if p.is_empty(): return -1
	if not p.get("rod_slots",false): return 0 if rod else -1
	var uid: int=RULES.CARRY.selected_rod(p)
	if uid<0 or int(p.get("active_tool",-1))!=uid: return -1
	var player=survival.world.player
	if not player.tool_mode or player.empty_hand or player.build_mode or is_instance_valid(player.car): return -1
	return uid

func cancel_fishing() -> void:
	fishing=0.0
	bite=0.0
	cast_left=0.0
	reel_left=0.0
	fishing_rod=-1
	fishing_rod_tier=0
	hook_fish=-1
	bite_species=""
	active_bait=""
	reel_fish=-1
	reel_fish_at=Vector3.INF
	cast_at=Vector3.INF

func fishing_active() -> bool:
	return maxf(maxf(fishing,bite),maxf(cast_left,reel_left))>0.0

func cycle_bait() -> void:
	var w=survival.world
	if fishing_active():
		w.message("Recolha a linha antes de trocar a isca")
		return
	if equipped_rod()<0 or w.player.swimming or w.player.aquatic.underwater:
		w.message("Equipe a vara na margem para escolher a isca")
		return
	selected_bait=FISH_BAIT.next_available(state(),selected_bait)
	w.message("Isca: "+bait_label())

func bait_label() -> String:
	var label: String=FISH_BAIT.label(selected_bait)
	if selected_bait.is_empty(): return label
	return "%s (%d)" % [label,maxi(0,int(state().get(selected_bait,0)))]

func rod_detail() -> String:
	return "P: pescar | Shift+P: "+bait_label()

func waiting_hint() -> String:
	return "Pescando (%s) | botão direito cancela" % FISH_BAIT.label(active_bait)

# The caller has already checked the shore and unobstructed cast direction.
# Debit exactly one explicitly selected item only after target validation.
func begin_cast(uid: int,point: Vector3,base_wait: float) -> bool:
	var w=survival.world
	if uid<0 or equipped_rod()!=uid or fishing_active() or w.player.swimming or w.player.aquatic.underwater: return false
	if is_instance_valid(w.fish_population):
		if not point.is_finite() or w.terrain.water_depth(point.x,point.z)<w.fish_population.MIN_DEPTH:
			w.message("Mire em água aberta perto da margem")
			return false
		if int(w.fish_population.call("nearest_fish",point))<0:
			w.message("Sem peixes neste trecho. Tente outro local.")
			return false
	if not FISH_BAIT.consume(state(),selected_bait):
		w.message("Sem "+FISH_BAIT.label(selected_bait).to_lower()+" para isca. Shift+P: trocar isca")
		return false
	active_bait=selected_bait
	hook_fish=-1
	bite_species=""
	fishing_rod=uid
	fishing_rod_tier=RODS.equipment_tier(state(),uid)
	cast_at=point
	cast_left=FISH_MOTION.CAST_TIME
	reel_left=0.0
	fishing_at=w.player.global_position
	fishing=RODS.wait_seconds(fishing_rod_tier,FISH_BAIT.wait_seconds(active_bait,base_wait))
	w.message(waiting_hint())
	return true

func fishing_profile() -> Dictionary:
	return FISH_SPECIES.profile(bite_species)

func bite_hint() -> String:
	var profile: Dictionary=fishing_profile()
	var seconds: String=("%.1f" % (ceilf(bite*10.0)/10.0)).replace(".",",")
	return "FISGADA! %s | botão direito (%s s)" % [profile.label,seconds]

func fishing_pose(phase: float) -> Dictionary:
	var profile: Dictionary=fishing_profile()
	return FISH_MOTION.sample(cast_left,fishing,bite,reel_left,phase,float(profile.strength),float(profile.tempo))

func begin_bite() -> bool:
	var w=survival.world
	hook_fish=-1
	bite_species=""
	if is_instance_valid(w.fish_population):
		hook_fish=int(w.fish_population.call("bait_target",cast_at,active_bait))
		if hook_fish<0:
			cancel_fishing()
			w.message("Nenhum peixe mordeu a isca. Tente outro trecho.")
			return false
		bite_species=str(w.fish_population.call("species_at",hook_fish))
	bite=RODS.reaction_seconds(fishing_rod_tier,float(fishing_profile().window))
	w.message(bite_hint())
	return true

func advance_bite(dt: float) -> void:
	if bite<=0.0: return
	bite=maxf(0.0,bite-maxf(0.0,dt))
	if bite<=0.0:
		cancel_fishing()
		survival.world.message("O peixe escapou")

func start_fishing() -> void:
	var w = survival.world
	var uid: int=equipped_rod()
	if w.player.swimming or w.player.aquatic.underwater:
		cancel_fishing()
		w.message("Pesque a partir da margem")
		return
	if uid<0 or ((fishing>0.0 or bite>0.0 or reel_left>0.0) and uid!=fishing_rod):
		cancel_fishing()
		w.message("Equipe uma vara de pesca na barra rápida (N: fabricar)")
		return
	if reel_left>0.0: return
	if bite>0.0:
		bite=0.0
		if w.player.global_position.distance_to(fishing_at)<=0.9:
			reel_left=FISH_MOTION.REEL_TIME
			cast_left=0.0
			if is_instance_valid(w.fish_population) and not bool(w.fish_population.call("catchable",hook_fish,cast_at)):
				hook_fish=-1
				w.message("O peixe escapou")
				return
			if receive_product("fish",1)==0:
				hook_fish=-1
				w.message("Sem espaço para o peixe. Ele escapou.")
				return
			if is_instance_valid(w.fish_population):
				var catch_at: Vector3=w.fish_population.call("position_for",hook_fish)
				if bool(w.fish_population.call("catch_fish",hook_fish,cast_at)):
					reel_fish=hook_fish
					reel_fish_at=catch_at
			hook_fish=-1
			w.message("+1 peixe. Cozinhe na fogueira.")
			var p := state()
			if not p.is_empty(): w.rules.gain(p,5,0)
		else:
			cancel_fishing()
			w.message("Peixe escapou")
		return
	if fishing>0.0:
		w.message("Pescaria cancelada")
		cancel_fishing()
		return
	if not near_water():
		w.message("Aproxime-se da margem do rio ou lago")
		return
	var point: Vector3=Vector3.INF
	if is_instance_valid(w.fish_population): point=w.fish_population.call("cast_point")
	begin_cast(uid,point,randf_range(FISH_TIME-2.0,FISH_TIME+2.0))

func near_camp() -> bool:
	for camp in survival.camps:
		if is_instance_valid(camp) and camp.position.distance_to(survival.world.player.position)<3.0: return true
	return false

# Transaction: consume ingredients only if the result fits or is placed on the ground.
func cook_output(p: Dictionary, inputs: Dictionary, drop_output: Callable) -> bool:
	var changes: Dictionary=inputs.duplicate()
	changes.food=1
	if RULES.CARRY.try_change(p,changes): return true
	var trial: Dictionary=p.duplicate(true)
	if not RULES.CARRY.try_change(trial,inputs): return false
	if not drop_output.is_valid() or not bool(drop_output.call({"food":1})): return false
	p.merge(trial,true)
	return true

func craft(kind: String, drop_output: Callable=Callable(),at_bench: bool=false) -> String:
	var p := state()
	if p.is_empty(): return "Jogador indisponivel"
	var tier: int=RODS.tier_for(kind)
	if tier>=0:
		var profile: Dictionary=RODS.profile(tier)
		if bool(profile.bench) and (not at_bench or not survival.bench_access()): return "Requer bancada de trabalho"
		if tier>0 and not p.get("rod_slots",false): return "Atualize o inventário antes de fabricar"
		var trial: Dictionary=p.duplicate(true)
		if not RULES.CARRY.try_change(trial,RODS.debit(tier)): return "Materiais insuficientes para "+str(profile.name)
		if p.get("rod_slots",false):
			if not RULES.CARRY.craft_rod(p,tier):
				if not drop_output.is_valid() or not bool(drop_output.call({"equipment":{"kind":"rod","tier":tier,"wear":0}})): return "Sem espaço para a vara de pesca"
				p.merge(trial,true)
				survival.world.rules.gain(p,8,0)
				return str(profile.name)+" fabricada! Resultado no chão."
		else:
			if rod: return "Voce ja possui uma vara"
			p.merge(trial,true)
			rod=true
		survival.world.rules.gain(p,8,0)
		return str(profile.name)+" fabricada. Equipe na barra rápida e use P na margem."
	match kind:
		"cook_greens", "cook_tomato", "cook_carrot":
			if not near_camp(): return "Cozinhe perto de uma fogueira"
			var crop := kind.trim_prefix("cook_")
			if survival.crop_count(crop)<2: return "Precisa de 2 vegetais"
			var changes: Dictionary={}
			changes[crop]=-2
			if not cook_output(p,changes,drop_output): return "Sem espaço para a refeição ou materiais insuficientes"
			survival.world.rules.gain(p,2,0)
			return "Refeicao preparada. F para comer."
		"cook_milk":
			if not near_camp(): return "Ferva o leite perto de uma fogueira"
			if int(p.get("milk",0))<=0: return "Sem leite cru"
			if not cook_output(p,{"milk":-1},drop_output): return "Sem espaço para o alimento"
			survival.world.rules.gain(p,2,0)
			return "Leite fervido. Equipe a refeição e use o botão direito."
		"cook_raw_meat":
			if not near_camp(): return "Cozinhe perto de uma fogueira"
			if int(p.get("raw_meat",0))<=0: return "Sem carne crua"
			if not cook_output(p,{"raw_meat":-1},drop_output): return "Sem espaço para a refeição"
			survival.world.rules.gain(p,2,0)
			return "Carne cozida. Equipe a refeição e use o botão direito."
		"cook_fish", "cook_egg":
			if not near_camp(): return "Cozinhe perto de uma fogueira"
			var product: String="fish" if kind=="cook_fish" else "eggs"
			if product_count(product)<=0: return "Sem peixe" if product=="fish" else "Sem ovos"
			if p.get("homestead_slots",false):
				var change: Dictionary={}
				change[product]=-1
				if not cook_output(p,change,drop_output): return "Sem espaço para a refeição ou materiais insuficientes"
			else:
				if product=="fish": fish-=1
				else: eggs-=1
				p.food+=1
			survival.world.rules.gain(p,2,0)
			return "Refeicao preparada. F para comer."
		"ammo":
			var reason: String=survival.world.rules.survival_ammo_error("local",survival.bench_access(),drop_output.is_valid())
			if not reason.is_empty(): return reason
			return "%d balas fabricadas" % RULES.SURVIVAL_AMMO_BATCH if survival.world.rules.craft("local",true,drop_output) else "Munição não fabricada"
	return "Receita desconhecida"

func oval(parent: Node3D, at: Vector3, scale_value: Vector3, tint: Color) -> void:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments=12
	mesh.rings=6
	m.mesh=mesh
	m.material_override=survival.world.color_mat(tint)
	parent.add_child(m)
	m.position=at
	m.scale=scale_value

func add_pen(at: Vector3, fed: float=0.0, stock: int=0, hp: int=100) -> void:
	var w = survival.world
	var node := Node3D.new()
	w.add_child(node)
	node.position=at
	w.box(node,Vector3(0,0.035,0),Vector3(1.4,0.07,1.4),Color("8e7956"))
	w.box(node,Vector3(0.38,0.14,0.38),Vector3(0.48,0.22,0.48),Color("c3a36b"))
	var bird := Node3D.new()
	node.add_child(bird)
	oval(bird,Vector3(0,0.34,0),Vector3(0.48,0.40,0.64),Color("eee6d0"))
	oval(bird,Vector3(0,0.58,-0.22),Vector3(0.25,0.31,0.27),Color("f7eed9"))
	oval(bird,Vector3(0,0.75,-0.20),Vector3(0.10,0.13,0.14),Color("bf3b32"))
	oval(bird,Vector3(0,0.57,-0.36),Vector3(0.13,0.09,0.15),Color("e6a536"))
	for x in [-0.10,0.10]:
		oval(bird,Vector3(x,0.62,-0.26),Vector3(0.055,0.055,0.055),Color("262221"))
		oval(bird,Vector3(x,0.10,0),Vector3(0.065,0.22,0.065),Color("e6a536"))
	var label := Label3D.new()
	label.position=Vector3(0,1.15,0)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=30
	label.pixel_size=0.005
	node.add_child(label)
	pens.append({"pos":at,"node":node,"bird":bird,"label":label,"fed":fed,"stock":stock,"hp":hp})
	update_label(pens.back())

func update_label(pen: Dictionary) -> void:
	var remaining := maxf(0.0,float(pen.fed)-survival.world.rules.time)
	pen.label.text="Galinha | %d HP\n%d ovos | %s" % [int(pen.hp),int(pen.stock),"alimentada" if remaining>0 else "com fome"]

func near_pen(at: Vector3, distance: float) -> Dictionary:
	var nearest: Dictionary={}
	var best := distance
	for pen in pens:
		var d: float=at.distance_to(pen.pos)
		if d<best:
			nearest=pen
			best=d
	return nearest

func tend() -> void:
	var w = survival.world
	var at: Vector3=survival.ground_target()
	var pen := near_pen(at,1.5) if at!=Vector3.INF else {}
	if not pen.is_empty():
		if int(pen.stock)>0:
			var count: int=receive_product("eggs",int(pen.stock))
			pen.stock-=count
			w.message("+%d ovos | %d no ninho" % [count,int(pen.stock)] if count>0 else "Sem espaço para ovos. Permanecem no ninho.")
		elif float(pen.fed)>w.rules.time:
			w.message("Galinha alimentada: aguarde os ovos")
		elif survival.crop_count("greens")>0:
			survival.add_crop("greens",-1)
			pen.fed=w.rules.time+EGG_TIME
			w.message("Galinha alimentada. Ovo em 75 segundos.")
		else: w.message("Precisa de 1 hortalica para alimentar")
		update_label(pen)
		return
	if chickens<=0:
		w.message("Procure galinhas selvagens ao vasculhar o solo (M)")
		return
	if pens.size()>=8 or not survival.free_spot(at):
		w.message("Mire no solo livre (limite de 8 galinhas)")
		return
	if not w.rules.pay_wood("local",4):
		w.message("Ninho: 4 madeira")
		return
	chickens-=1
	add_pen(at)
	w.message("Galinha instalada. Y alimenta e recolhe ovos.")

func tick(dt: float) -> void:
	var w = survival.world
	if fishing>0.0 or bite>0.0 or cast_left>0.0 or reel_left>0.0:
		if equipped_rod()!=fishing_rod or w.player.global_position.distance_to(fishing_at)>0.9 or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or w.player.build_mode or w.player.swimming or w.player.aquatic.underwater or is_instance_valid(w.player.car):
			cancel_fishing()
			w.message("Pescaria interrompida")
		elif bite>0.0:
			advance_bite(dt)
		elif fishing>0.0:
			fishing=maxf(0.0,fishing-dt)
			if fishing==0.0 and not begin_bite(): return
	cast_left=maxf(0.0,cast_left-dt)
	reel_left=maxf(0.0,reel_left-dt)
	if fishing<=0.0 and bite<=0.0 and cast_left<=0.0 and reel_left<=0.0 and fishing_rod>=0: cancel_fishing()
	clock+=dt
	if clock<1.0: return
	clock=0.0
	for pen in pens.duplicate():
		if float(pen.fed)>0.0 and w.rules.time>=float(pen.fed):
			pen.stock=mini(3,int(pen.stock)+1)
			pen.fed=0.0
		for mob in w.mobs:
			if is_instance_valid(mob) and not mob.dead and mob.global_position.distance_to(pen.pos+Vector3(0,0.5,0))<1.3:
				var ray_start: Vector3=mob.global_position+Vector3(0,0.25,0)
				var ray_end: Vector3=pen.pos+Vector3(0,0.5,0)
				var ray := PhysicsRayQueryParameters3D.create(ray_start,ray_end,1,[mob.get_rid()])
				if not w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
				pen.hp=maxi(0,int(pen.hp)-15)
				break
		if int(pen.hp)<=0:
			pen.node.queue_free()
			pens.erase(pen)
			w.message("Uma galinha foi morta por zumbis!")
		else:
			pen.bird.rotation.y+=0.35
			update_label(pen)

func record() -> Dictionary:
	var saved: Array=[]
	for pen in pens: saved.append([pen.pos,pen.fed,pen.stock,pen.hp])
	return {"rod":rod_owned(),"fish":product_count("fish"),"eggs":product_count("eggs"),"chickens":chickens,"pens":saved}

func restore(data: Dictionary) -> void:
	cancel_fishing()
	selected_bait=""
	rod=bool(data.get("rod",false))
	fish=maxi(0,int(data.get("fish",0)))
	eggs=maxi(0,int(data.get("eggs",0)))
	chickens=maxi(0,int(data.get("chickens",0)))
	for pen in data.get("pens",[]):
		if pen.size()==4 and int(pen[3])>0: add_pen(pen[0],float(pen[1]),int(pen[2]),int(pen[3]))
