extends Node3D
## Offline wildlife population. No placeholder meshes when original assets are missing.
const ACTOR = preload("res://game/wildlife_actor.gd")
const WILDLIFE_AUDIO = preload("res://game/wildlife_audio.gd")
var wildlife_audio: Node3D
const INFECTED_ART = preload("res://game/wildlife_infected.gd")
var infection_mottling: NoiseTexture2D
const ROOT := "res://assets/wildlife/"
const HARVEST = preload("res://game/wildlife_harvest.gd")
const STATE = preload("res://game/wildlife_state.gd")
const ECOLOGY = preload("res://game/wildlife_ecology.gd")
const BREEDING = preload("res://game/wildlife_breeding.gd")
const DAIRY = preload("res://game/wildlife_dairy.gd")
const CARRY = preload("res://game/carry_slots.gd")
const HUSBANDRY = preload("res://game/wildlife_husbandry.gd")
const PEN = preload("res://game/wildlife_pen.gd")
const NEEDS = preload("res://game/wildlife_needs.gd")
var pen = PEN.new()
const INTERACTION = preload("res://game/interaction_target.gd")
const LOOT = preload("res://game/loot.gd")
const CORPSE_REACH := 3.0
const HERD := [
	["deer","Deer",1.25,false], ["deer","Stag",1.55,false],
	["wolf","Wolf",0.85,false], ["fox","Fox",0.55,false],
	["cow","Cow",1.45,false], ["bull","Bull",1.55,false],
	["horse","Horse",1.65,false], ["horse","Horse_White",1.65,false],
	["donkey","Donkey",1.2,false], ["alpaca","Alpaca",1.35,false],
	["dog","Husky",0.65,false], ["dog","ShibaInu",0.48,false],
	["wolf","Wolf",0.85,true], ["deer","Deer",1.25,true],
	["cow","Cow",1.45,true], ["dog","Husky",0.65,true]
]
var world
var animals: Array[Node3D] = []
var deferred: Array[Dictionary] = []
var next_id: int = 1
var initialized: bool = false
var scan_left: float = 0.0
var breeding_scan_left: float = 0.0
const TRACE_LIMIT := 160
const TRACE_LIFETIME := 90.0
var blood_marks: Array[Dictionary] = []

func initial_population() -> void:
	if initialized: return
	initialized=true
	for entry in HERD:
		var point: Vector3=find_spawn()
		if point==Vector3.INF: continue
		var id: int=next_id
		next_id+=1
		load_animal(STATE.make_record(id,str(entry[1]),bool(entry[3]),point))
		if entry[0]=="cow" and not bool(entry[3]):
			var calf_point: Vector3=point+Vector3(3.0,0.0,0.0)
			if not world.landscape_open(calf_point,0.7) or not world.spawn_is_clear(calf_point,0.7):
				calf_point=point+Vector3(-3.0,0.0,0.0)
			if world.landscape_open(calf_point,0.7) and world.spawn_is_clear(calf_point,0.7):
				load_animal(STATE.make_record(next_id,"Cow",false,world.terrain.grounded(calf_point),true,id))
				next_id+=1
	link_families()

func load_animal(entry: Dictionary) -> void:
	var model: String=str(entry.model)
	var actor: Node3D=spawn_animal(str(STATE.MODELS[model][0]),model,STATE.height_for(model,bool(entry.juvenile)),bool(entry.infected),entry.at,bool(entry.juvenile))
	if not is_instance_valid(actor):
		deferred.append(entry.duplicate(true))
		return
	actor.set("wildlife_id",int(entry.id))
	actor.set("mother_id",int(entry.mother_id))
	actor.rotation.y=float(entry.yaw)
	actor.set("hp",int(entry.hp))
	actor.set("incubation_left",float(entry.get("incubation",0.0)))
	actor.set("hunt_rest",float(entry.get("hunt_rest",0.0)))
	actor.set("growth_age",float(entry.get("growth_age",0.0)))
	actor.set("gestation",float(entry.get("gestation",0.0)))
	actor.set("breed_rest",float(entry.get("breed_rest",0.0)))
	actor.set("milk_rest",float(entry.get("milk_rest",0.0)))
	actor.set("trust",int(entry.get("trust",0)))
	actor.set("feed_rest",float(entry.get("feed_rest",0.0)))
	actor.set("satiety",float(entry.get("satiety",100.0)))
	actor.set("hydration",float(entry.get("hydration",100.0)))
	actor.set("deprivation",float(entry.get("deprivation",0.0)))
	if bool(entry.dead):
		actor.call("set_corpse",entry.remaining,float(entry.corpse_time),true)

func link_families() -> void:
	var by_id: Dictionary={}
	for animal in animals:
		if is_instance_valid(animal): by_id[int(animal.get("wildlife_id"))]=animal
	for animal in animals:
		if not is_instance_valid(animal): continue
		var mother: Node3D=by_id.get(int(animal.get("mother_id")))
		animal.set("mother",mother)
		if is_instance_valid(mother): mother.set("calf",animal)

func restore_population(saved: Dictionary) -> void:
	if initialized: return
	initialized=true
	if not STATE.valid(saved):
		push_warning("Invalid wildlife save block; population not regenerated.")
		return
	next_id=int(saved.next_id)
	for entry in saved.animals:
		load_animal(entry)
	link_families()

func record() -> Dictionary:
	var entries: Array=deferred.duplicate(true)
	for animal in animals:
		if not is_instance_valid(animal) or animal.is_queued_for_deletion(): continue
		if bool(animal.get("dead")) and float(animal.get("corpse_time"))<=0.0: continue
		entries.append(animal.call("save_record"))
	STATE.orphan_missing(entries)
	return {"version":1,"next_id":next_id,"animals":entries}

func find_spawn() -> Vector3:
	for attempt in range(12):
		var point: Vector3 = world.zombie_spawn_position()
		if point == Vector3.INF or not world.landscape_open(point,1.6):
			continue
		var clear: bool = true
		for animal in animals:
			if is_instance_valid(animal) and animal.global_position.distance_to(point) < 7.0:
				clear = false
				break
		if clear:
			for entry in deferred:
				var at: Vector3=entry.at
				if at.distance_to(point)<7.0:
					clear=false
					break
		if clear:
			return point
	return Vector3.INF

func spawn_animal(kind: String, file_name: String, height: float, sick: bool, point: Vector3, young: bool = false) -> Node3D:
	var path: String = ROOT + file_name + ".gltf"
	if not ResourceLoader.exists(path):
		return null
	var animal = ACTOR.new()
	animal.species = kind
	animal.model_id = file_name
	animal.terrain = world.terrain
	animal.body_height = height
	animal.infected = sick
	animal.juvenile = young
	animal.hp = STATE.max_health(file_name,young)
	animal.attack_damage = roundi(7.0 + height * 6.0)
	animal.walk_speed = 1.3 if not young else 1.1
	animal.run_speed = 3.2 if young else (5.2 if kind=="wolf" else (4.6 if kind=="deer" else 4.0))
	animal.floor_snap_length = 0.35
	animal.collision_layer = 2
	animal.collision_mask = 1 | 2 | 4 | 8
	add_child(animal)
	animal.global_position = point + Vector3(0,height/2.0,0)
	var art: Node3D = world.model(animal,path,Vector3(0,-height/2.0,0),height)
	if not is_instance_valid(art):
		animal.queue_free()
		return null
	# The original pack's Head bone is ahead of Torso along +Z, while
	# CharacterBody movement uses -Z. Rotate only the imported visual.
	art.rotation.y=PI
	var dimensions: Vector3 = art.get_meta("model_size",Vector3(height*0.6,height,height))
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(0.25,dimensions.x*0.8),height,maxf(0.4,dimensions.z*0.8))
	var collider := CollisionShape3D.new()
	collider.shape = shape
	animal.corpse_size = shape.size
	animal.body_collider = collider
	animal.add_child(collider)
	animal.parked_impact.connect(func(car,source): world.VEHICLE_CONTACT.bull_impact(world,car,source))
	animal.attack_range = maxf(1.7,shape.size.z*0.55+0.85)
	animal.animation = animal.find_animation(art)
	animal.configure_clips({"idle":"Idle","walk":"Walk","run":"Gallop","attack":"Attack" if kind in ["wolf","fox","dog"] else "Attack_Headbutt","death":"Death"})
	animal.play_clip("idle")
	animal.visual_root=art
	if sick:
		tint_infected(art)
	animal.infection_changed.connect(_on_infection)
	animal.attack_requested.connect(_on_attack.bind(animal))
	animal.blood_trace.connect(add_blood_mark)
	animal.wildlife_sound.connect(on_wildlife_sound)
	animals.append(animal)
	return animal

func tint_infected(art: Node3D) -> void:
	# Apply once, including infections that happen during play.
	if art.has_meta("infection_visual_applied"): return
	if infection_mottling==null: infection_mottling=INFECTED_ART.lesion_texture()
	for node in art.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=node as MeshInstance3D
		if mesh.mesh==null: continue
		for i in range(mesh.mesh.get_surface_count()):
			var original: Material=mesh.get_active_material(i)
			if original is BaseMaterial3D:
				mesh.set_surface_override_material(i,INFECTED_ART.material_for(original,infection_mottling))
	art.set_meta("infection_visual_applied",true)

func _on_infection(animal: Node3D) -> void:
	var art: Node3D=animal.get("visual_root")
	if is_instance_valid(art): tint_infected(art)

func living_animal(animal: Node3D) -> bool:
	return is_instance_valid(animal) and not animal.is_queued_for_deletion() and not bool(animal.get("dead"))

func living_zombie(other: Node3D) -> bool:
	return is_instance_valid(other) and other.is_in_group("zombie_human") and not other.is_queued_for_deletion() and not bool(other.get("dead")) and not bool(other.get("boss"))

func relation_between(animal: Node3D, other: Node3D) -> int:
	return ECOLOGY.relation(str(animal.get("species")),bool(animal.get("infected")),bool(animal.get("juvenile")),str(other.get("species")),bool(other.get("infected")),bool(other.get("juvenile")),float(animal.get("hunt_rest"))>0.0)

func _physics_process(delta: float) -> void:
	tick_blood_marks(delta)
	for i in range(animals.size()-1,-1,-1):
		if not is_instance_valid(animals[i]) or animals[i].is_queued_for_deletion(): animals.remove_at(i)
	if not is_instance_valid(world) or not is_instance_valid(world.player): return
	breeding_scan_left-=delta
	if breeding_scan_left<=0.0:
		breeding_scan_left=2.0
		update_breeding()
	scan_left-=delta
	if scan_left>0.0: return
	scan_left=ECOLOGY.SCAN_SECONDS
	var player_target: Node3D=world.player if not world.rules.living("local").is_empty() else null
	pen.update(world.build_pieces)
	for animal in animals:
		if living_animal(animal):
			animal.set("pen_cells",pen.region(PEN.cell_at(animal.global_position)))
			choose_target(animal,player_target)
			update_guide(animal,player_target)
			update_supply(animal)

# Count deferred living records too; missing assets cannot bypass the caps.
func population_counts() -> Vector2i:
	var counts:=Vector2i.ZERO
	for entry in record().animals:
		if bool(entry.dead): continue
		counts.y+=1
		if entry.model in ["Cow","Bull"]: counts.x+=1
	return counts

func has_dependent(id: int) -> bool:
	for animal in animals:
		if is_instance_valid(animal) and not animal.is_queued_for_deletion() and int(animal.get("mother_id"))==id: return true
	for entry in deferred:
		if int(entry.mother_id)==id: return true
	return false

func healthy_for_breeding(animal: Node3D) -> bool:
	return living_animal(animal) and not bool(animal.get("infected")) and float(animal.get("incubation_left"))<=0.0

func update_breeding() -> void:
	for animal in animals.duplicate():
		if not healthy_for_breeding(animal) or not bool(animal.call("nutrition_ready")): continue
		if bool(animal.get("juvenile")) and float(animal.get("growth_age"))>=BREEDING.MATURITY_SECONDS:
			try_mature(animal)
	var counts: Vector2i=population_counts()
	for cow in animals.duplicate():
		if not healthy_for_breeding(cow) or not bool(cow.call("nutrition_ready")) or bool(cow.get("juvenile")) or str(cow.get("model_id"))!="Cow": continue
		if has_dependent(int(cow.get("wildlife_id"))): continue
		if counts.x>=BREEDING.MAX_CATTLE or counts.y>=BREEDING.MAX_LIVING or animals.size()+deferred.size()>=STATE.MAX_ANIMALS: continue
		var progress: float=float(cow.get("gestation"))
		if progress>=BREEDING.GESTATION_SECONDS:
			if try_birth(cow):
				counts+=Vector2i.ONE
			continue
		if progress>0.0 or float(cow.get("breed_rest"))>0.0 or is_instance_valid(cow.get("target")): continue
		var cow_record: Dictionary=cow.call("save_record")
		for bull in animals:
			if bull==cow or not healthy_for_breeding(bull) or str(bull.get("model_id"))!="Bull" or bool(bull.get("juvenile")) or is_instance_valid(bull.get("target")): continue
			var bull_record: Dictionary=bull.call("save_record")
			if BREEDING.can_conceive(cow_record,bull_record,false,cow.global_position.distance_to(bull.global_position),counts.x,counts.y) and world.clear_shot(cow,bull):
				cow.set("gestation",0.01)
				break

func try_mature(animal: Node3D) -> bool:
	var model: String=str(animal.get("model_id"))
	var height: float=STATE.height_for(model,false)
	var old_height: float=float(animal.get("body_height"))
	if old_height<=0.0 or height<=old_height: return false
	# Check room for the larger body before changing the existing actor.
	var size: Vector3=animal.get("corpse_size")
	var shape:=BoxShape3D.new()
	shape.size=size*(height/old_height)
	shape.size.y=maxf(0.1,shape.size.y-0.25)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(animal.global_basis,animal.global_position+Vector3.UP*((height-old_height)*0.5+0.1))
	query.collision_mask=1|2|4|8
	query.exclude=[animal.get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return false
	return bool(animal.call("mature",height,STATE.max_health(model,false)))

func try_birth(cow: Node3D) -> bool:
	# Birth only on dry, unobstructed ground near the mother, never through a wall.
	if is_instance_valid(cow.get("target")): return false
	for i in range(8):
		var angle: float=float(i)*TAU/8.0
		var point: Vector3=cow.global_position+Vector3(cos(angle)*3.0,0.0,sin(angle)*3.0)
		point=world.terrain.grounded(point)
		if not world.landscape_open(point,0.7) or not world.spawn_is_clear(point,0.7): continue
		var clear: bool=true
		for other in animals:
			if is_instance_valid(other) and other.global_position.distance_to(point)<1.8:
				clear=false
				break
		if not clear: continue
		var enclosure: Dictionary=cow.get("pen_cells")
		if not enclosure.is_empty() and not enclosure.has(PEN.cell_at(point)): continue
		var origin: Vector3=cow.global_position
		var query:=PhysicsRayQueryParameters3D.create(origin,point+Vector3.UP*0.6,1|4|8,[cow.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): continue
		var id: int=next_id
		next_id+=1
		load_animal(STATE.make_record(id,BREEDING.calf_model(id),false,point,true,int(cow.get("wildlife_id"))))
		cow.set("gestation",0.0)
		cow.set("breed_rest",BREEDING.REST_SECONDS)
		link_families()
		return true
	return false

func choose_target(animal: Node3D, player_target: Node3D) -> void:
	var radius: float=float(animal.get("detection_radius"))
	var best: float=INF
	var selected: Node3D
	animal.set("defend_calf",false)
	var calf: Node3D=animal.get("calf")
	var protect: bool=not bool(animal.get("infected")) and living_animal(calf) and not bool(calf.get("infected"))
	var candidates: Array[Node3D]=animals.duplicate()
	if not bool(animal.get("infected")):
		for mob in world.mobs:
			if living_zombie(mob): candidates.append(mob)
	if is_instance_valid(player_target): candidates.append(player_target)
	var memory: Node3D=animal.get("attacker_memory")
	for other in candidates:
		if other==animal or not is_instance_valid(other) or other.is_queued_for_deletion(): continue
		var is_player: bool=other==player_target
		var is_zombie: bool=other.is_in_group("zombie_human")
		if is_zombie and (not living_zombie(other) or bool(animal.get("infected"))): continue
		if not is_player and not is_zombie and not living_animal(other): continue
		if not is_player and not is_zombie and bool(animal.get("infected")) and bool(other.get("infected")): continue
		var distance: float=animal.global_position.distance_to(other.global_position)
		var provoked: bool=other==memory and float(animal.get("provoked"))>0.0
		var relation: int=ECOLOGY.Relation.THREAT if is_player or is_zombie else relation_between(animal,other)
		# Untamed bulls still defend themselves; selected vegetables allow a calm approach.
		var calm_bull: bool=str(animal.get("species"))=="bull" and (int(animal.get("trust"))>=HUSBANDRY.TRUST_MAX or bool(animal.get("following")) or CARRY.selected_stack_kind(world.rules.living("local")) in HUSBANDRY.FEED_KEYS)
		if is_player and not provoked and not bool(animal.get("infected")) and (str(animal.get("species"))=="cow" or bool(animal.get("juvenile")) or calm_bull):
			relation=ECOLOGY.Relation.NEUTRAL
		var calf_threat: bool=false
		if protect:
			var danger_to_calf: bool=is_zombie
			if is_player:
				danger_to_calf=provoked or (calf.get("attacker_memory")==other and float(calf.get("provoked"))>0.0)
			elif not is_zombie:
				danger_to_calf=relation_between(calf,other)==ECOLOGY.Relation.THREAT
			calf_threat=danger_to_calf and calf.global_position.distance_to(other.global_position)<=ECOLOGY.CALF_DEFENSE_RADIUS and animal.global_position.distance_to(calf.global_position)<=radius
		if not calf_threat and distance>radius*(1.3 if provoked else 1.0): continue
		if not calf_threat and not provoked and relation==ECOLOGY.Relation.NEUTRAL: continue
		if not world.clear_shot(animal,other): continue
		# Maternal defense outranks normal fear, then actual attackers and predators.
		var score: float=distance
		if calf_threat: score-=100.0
		elif provoked: score-=50.0
		elif relation==ECOLOGY.Relation.THREAT and not is_player: score-=25.0
		if score<best:
			best=score
			selected=other
			animal.set("defend_calf",calf_threat)
	animal.set("target",selected)

func _on_attack(target: Node3D, damage: int, source: Node3D) -> void:
	if not living_animal(source) or not is_instance_valid(target) or target.is_queued_for_deletion(): return
	var offset: Vector3=target.global_position-source.global_position
	var driving: bool=target==world.player and is_instance_valid(world.player.car)
	var distance: float=world.VEHICLE_CONTACT.gap(world.player.car,source.global_position) if driving else Vector2(offset.x,offset.z).length()
	if distance>float(source.get("attack_range"))+0.15 or absf(offset.y)>=1.5: return
	if not world.clear_shot(source,target): return
	if target==world.player:
		if driving: world.VEHICLE_CONTACT.bull_impact(world,world.player.car,source)
		world.hurt_player(damage,"",true,"melee")
		return
	if target.is_in_group("zombie_human"):
		# A defensive kill is not a player kill and does not award XP.
		if living_zombie(target) and not bool(source.get("infected")):
			target.call("hit",damage,"",source)
		return
	if not living_animal(target) or target not in animals: return
	var sick: bool=bool(source.get("infected"))
	if sick and bool(target.get("infected")): return
	target.call("receive_damage",damage,source,sick)
	if bool(target.get("dead")) and not sick and str(source.get("species"))=="wolf":
		source.set("hunt_rest",ECOLOGY.HUNT_REST_SECONDS)
		source.set("target",null)
		source.set("provoked",0.0)

# Virtual body bounds stay non-solid after death and obey the world ray's first hit.
func aimed_corpse(origin: Vector3, direction: Vector3, reach: float, best: float) -> Dictionary:
	var selected: Dictionary = {}
	for animal in animals:
		if not is_instance_valid(animal) or animal.is_queued_for_deletion() or not bool(animal.get("dead")): continue
		var ground: Vector3 = animal.get("corpse_ground")
		if world.player.global_position.distance_to(ground) > CORPSE_REACH: continue
		var size: Vector3 = animal.get("corpse_size")
		var radius: float = maxf(size.x,size.z)*0.5
		var height: float = maxf(0.45,size.y*0.5)
		var bounds := AABB(ground-Vector3(radius,0.05,radius),Vector3(radius*2.0,height,radius*2.0))
		var distance: float = INTERACTION.segment_distance(bounds,origin,direction,reach)
		if distance < best:
			best = distance
			selected = {"kind":"animal_corpse","node":animal,"distance":distance,"hit":{}}
	return selected

func corpse_hint(animal: Node3D) -> String:
	var name: String = str(HARVEST.LABELS.get(animal.get("species"),"Animal"))
	if bool(animal.get("juvenile")): name = "Filhote de " + name.to_lower()
	if bool(animal.get("infected")): return name + " infectado | Carne contaminada"
	var remaining: Dictionary = animal.get("harvest_remaining")
	if remaining.is_empty(): return name + " morto | Sem recursos"
	return name + " morto\nBotão direito: coletar | " + LOOT.describe(remaining)

func harvest_corpse(animal: Node3D) -> String:
	if not is_instance_valid(animal) or animal.is_queued_for_deletion() or not bool(animal.get("dead")) or animal not in animals: return "Cadáver indisponível"
	if world.player.global_position.distance_to(animal.get("corpse_ground")) > CORPSE_REACH: return "Aproxime-se do animal"
	if bool(animal.get("infected")): return "Carne contaminada. Não pode ser aproveitada."
	var remaining: Dictionary = animal.get("harvest_remaining")
	if remaining.is_empty(): return "Animal já aproveitado"
	var state: Dictionary = world.rules.living("local")
	var taken: Dictionary = HARVEST.take(state,remaining)
	if taken.is_empty(): return "Sem espaço para recolher"
	animal.set("harvest_remaining",remaining)
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	return "+ " + LOOT.describe(taken) + (" | Restante no cadáver" if not remaining.is_empty() else "")

# These interactions use the same camera ray and authority as existing loot.
func milk_error(cow: Node3D) -> String:
	if not living_animal(cow) or cow not in animals: return "Animal indisponível"
	if world.player.swimming or world.player.aquatic.underwater: return "Volte à margem"
	if world.player.global_position.distance_to(cow.global_position)>DAIRY.REACH: return "Aproxime-se da vaca"
	if not bool(cow.call("nutrition_ready")): return "Vaca precisa de alimento e água"
	var calf: Node3D=cow.get("calf")
	if not living_animal(calf) or not DAIRY.eligible(cow.call("save_record"),calf.call("save_record")): return "Vaca sem leite disponível"
	if float(cow.get("provoked"))>0.0 or bool(cow.get("defend_calf")) or is_instance_valid(cow.get("target")): return "A vaca está assustada"
	if float(cow.get("milk_rest"))>0.0: return "Leite em produção: %d s" % ceili(float(cow.get("milk_rest")))
	if not world.clear_shot(cow,world.player): return "Aproxime-se sem obstáculos"
	return ""

func milk_hint(cow: Node3D) -> String:
	var reason: String=milk_error(cow)
	return "Vaca | Botão direito: coletar leite" if reason.is_empty() else "Vaca | "+reason

func milk_cow(cow: Node3D) -> String:
	var reason: String=milk_error(cow)
	if not reason.is_empty(): return reason
	var calf: Node3D=cow.get("calf")
	var mother_record: Dictionary=cow.call("save_record")
	var state: Dictionary=world.rules.living("local")
	if not DAIRY.collect(state,mother_record,calf.call("save_record")): return "Sem espaço para o leite"
	cow.set("milk_rest",float(mother_record.milk_rest))
	if is_instance_valid(world.inventory): world.inventory.apply_selected()
	return "+ 1 leite cru | Ferva na fogueira"

func update_guide(animal: Node3D,player_target: Node3D) -> void:
	animal.set("guide_direction",Vector3.ZERO)
	if not bool(animal.get("following")): return
	if not healthy_for_breeding(animal) or not is_instance_valid(player_target) or is_instance_valid(world.player.car):
		animal.set("following",false)
		return
	var enclosure: Dictionary=animal.get("pen_cells")
	if not enclosure.is_empty() and not enclosure.has(PEN.cell_at(player_target.global_position)):
		animal.set("following",false)
		animal.set("guide_left",0.0)
		return
	if is_instance_valid(animal.get("target")): return
	var offset: Vector3=player_target.global_position-animal.global_position
	offset.y=0.0
	var distance: float=offset.length()
	if distance>HUSBANDRY.GUIDE_RANGE:
		animal.set("following",false)
		return
	if distance<2.6: return
	var direction: Vector3=offset.normalized()
	if not world.navigation.segment_clear(animal.global_position,player_target.global_position):
		var route: PackedVector3Array=world.navigation.route(animal.global_position,player_target.global_position)
		direction=Vector3.ZERO
		for point in route:
			var step: Vector3=point-animal.global_position
			step.y=0.0
			if step.length()>0.65:
				direction=step.normalized()
				break
	animal.set("guide_direction",direction)

func care_error(animal: Node3D) -> String:
	if not living_animal(animal) or animal not in animals: return "Animal indisponível"
	if not HUSBANDRY.eligible(animal.call("save_record")): return "Animal não pode ser conduzido"
	if world.player.swimming or world.player.aquatic.underwater: return "Volte à margem"
	if world.player.global_position.distance_to(animal.global_position)>HUSBANDRY.REACH: return "Aproxime-se do animal"
	if float(animal.get("provoked"))>0.0 or bool(animal.get("defend_calf")): return "Animal assustado"
	var danger: Node3D=animal.get("target")
	if is_instance_valid(danger) and danger!=world.player: return "Afaste o perigo primeiro"
	if not world.clear_shot(animal,world.player): return "Aproxime-se sem obstáculos"
	return ""

func feed_or_guide(animal: Node3D) -> String:
	var reason: String=care_error(animal)
	if not reason.is_empty(): return reason
	var entry: Dictionary=animal.call("save_record")
	var state: Dictionary=world.rules.living("local")
	var food: String=CARRY.selected_stack_kind(state)
	if food in HUSBANDRY.FEED_KEYS:
		if float(animal.get("feed_rest"))>0.0: return "Animal alimentado recentemente"
		if not HUSBANDRY.feed(state,entry,food): return "Alimento indisponível"
		animal.set("trust",int(entry.trust))
		animal.set("feed_rest",float(entry.feed_rest))
		animal.set("satiety",float(entry.satiety))
		animal.set("guide_left",HUSBANDRY.GUIDE_SECONDS)
		animal.set("following",true)
		animal.set("target",null)
		if is_instance_valid(world.inventory): world.inventory.apply_selected()
		return "Animal seguindo | Confiança %d/%d" % [entry.trust,HUSBANDRY.TRUST_MAX]
	if not HUSBANDRY.tame(entry): return "Equipe hortaliças, cenoura ou tomate para alimentar"
	var follow: bool=not bool(animal.get("following"))
	animal.set("following",follow)
	return "Animal seguindo" if follow else "Animal permanece aqui"

func care_hint(animal: Node3D) -> String:
	var title: String=str(HARVEST.LABELS.get(animal.get("species"),"Animal"))
	var enclosure: Dictionary=animal.get("pen_cells")
	var status: String=" | Curral fechado" if not enclosure.is_empty() else " | Área aberta"
	if bool(animal.get("following")): status+=" | Seguindo"
	var trust: int=int(animal.get("trust"))
	var text: String=title+status+" | Confiança %d/%d" % [trust,HUSBANDRY.TRUST_MAX]
	text+="\nAlimentação %d%% | Hidratação %d%%" % [roundi(float(animal.get("satiety"))),roundi(float(animal.get("hydration")))]
	text+="\nShift + botão direito: alimentar / conduzir"
	if str(animal.get("model_id"))=="Cow":
		text+="\n"+milk_hint(animal)
	return text

func update_supply(animal: Node3D) -> void:
	animal.set("seeking_supply",false)
	animal.set("supply_direction",Vector3.ZERO)
	if not healthy_for_breeding(animal) or not NEEDS.cattle(str(animal.get("model_id"))) or bool(animal.get("following")) or is_instance_valid(animal.get("target")): return
	var enclosure: Dictionary=animal.get("pen_cells")
	if enclosure.is_empty() or not is_instance_valid(world.survival): return
	var food: float=float(animal.get("satiety"))
	var water: float=float(animal.get("hydration"))
	if food>=NEEDS.SEEK_AT and water>=NEEDS.SEEK_AT: return
	var best: float=INF
	var selected: Dictionary={}
	for item in world.survival.furniture.pieces:
		if item.kind not in ["trough_feed","trough_water"] or not is_instance_valid(item.node) or item.node.is_queued_for_deletion(): continue
		var point: Vector3=item.at
		if not enclosure.has(PEN.cell_at(point)) or absf(point.y-(animal.global_position.y-float(animal.get("body_height"))*0.5))>1.0: continue
		if NEEDS.supply_key(item.kind,item.stock).is_empty(): continue
		var need: float=water if item.kind=="trough_water" else food
		if need>=NEEDS.SEEK_AT: continue
		var score: float=animal.global_position.distance_to(point)+need*0.3
		if score<best:
			best=score
			selected=item
	if selected.is_empty(): return
	var at: Vector3=selected.at
	var offset: Vector3=at-animal.global_position
	offset.y=0.0
	if offset.length()<=2.2 and world.clear_shot(animal,selected.body):
		if NEEDS.consume(selected.kind,selected.stock):
			if selected.kind=="trough_water": animal.set("hydration",minf(100.0,water+NEEDS.WATER_GAIN))
			else: animal.set("satiety",minf(100.0,food+NEEDS.FEED_GAIN))
			world.survival.furniture.update_trough(selected)
			animal.set("seeking_supply",true)
		return
	var route: PackedVector3Array=world.navigation.route(animal.global_position,at)
	for point in route:
		if not enclosure.has(PEN.cell_at(point)): return
	for point in route:
		var step: Vector3=point-animal.global_position
		step.y=0.0
		if step.length()>0.65:
			animal.set("seeking_supply",true)
			animal.set("supply_direction",step.normalized())
			return

# Short-lived world-space clues, deliberately excluded from save data.
func add_blood_mark(point: Vector3, contaminated: bool) -> void:
	if not point.is_finite() or not is_instance_valid(world): return
	var surface: float=world.terrain.surface_height_at(point.x,point.z)
	if absf(surface-point.y)>0.45: return
	while blood_marks.size()>=TRACE_LIMIT:
		var old: Dictionary=blood_marks.pop_front()
		if is_instance_valid(old.node): old.node.queue_free()
	var mark:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=0.13
	shape.bottom_radius=0.13
	shape.height=0.012
	shape.radial_segments=7
	mark.mesh=shape
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(0.20,0.24,0.08) if contaminated else Color(0.34,0.035,0.025)
	material.roughness=1.0
	mark.material_override=material
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.global_position=Vector3(point.x,surface+0.018,point.z)
	mark.rotation.y=randf()*TAU
	mark.scale=Vector3(1.0,1.0,1.45)
	blood_marks.append({"node":mark,"left":TRACE_LIFETIME})

func tick_blood_marks(delta: float) -> void:
	for i in range(blood_marks.size()-1,-1,-1):
		var entry: Dictionary=blood_marks[i]
		entry.left=float(entry.left)-delta
		if float(entry.left)<=0.0 or not is_instance_valid(entry.node):
			if is_instance_valid(entry.node): entry.node.queue_free()
			blood_marks.remove_at(i)

func on_wildlife_sound(event: String, animal: Node3D) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player): return
	if not is_instance_valid(wildlife_audio):
		wildlife_audio=WILDLIFE_AUDIO.new()
		add_child(wildlife_audio)
	wildlife_audio.call("emit_sound",event,str(animal.get("species")),bool(animal.get("infected")),animal.global_position,world.player.global_position)
