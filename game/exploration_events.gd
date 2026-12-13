extends RefCounted
## Finite exploration encounters, independent of terrain layout and site rewards.
const LOOT = preload("res://game/loot.gd")
const ZOMBIES = preload("res://game/zombie_types.gd")
const META := "exploration_event_id"
const LIMIT := 3
const RADIUS := 24.0
const COOLDOWN := 45.0
const PROBE_SECONDS := 2.0
const MOB_LIMIT := 18
const GUARD_COUNT := 2
const SEPARATION := 4.5

var entries: Array[Dictionary]=[]
var activated: Array[int]=[]
var pending_guards: Array[Dictionary]=[]
var next_at: float=0.0
var probe_left: float=0.0
var seed_value: int=0

static func plan(sites: Array, world_seed: int) -> Array[Dictionary]:
	var candidates: Array[Dictionary]=[]
	for site in sites:
		candidates.append({"id":int(site.id),"at":site.at})
	var rng := RandomNumberGenerator.new()
	rng.seed=world_seed ^ 671827
	for i in range(candidates.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp: Dictionary=candidates[i]
		candidates[i]=candidates[j]
		candidates[j]=temp
	var result: Array[Dictionary]=[]
	for i in range(mini(LIMIT,candidates.size())):
		var item: Dictionary=candidates[i]
		item.kind="guarded" if i==1 else "cache"
		result.append(item)
	return result

func configure(sites: Array, world_seed: int) -> void:
	seed_value=world_seed
	entries=plan(sites,world_seed)
	activated.clear()
	pending_guards.clear()
	next_at=0.0
	probe_left=0.0

func entry_for(id: int) -> Dictionary:
	for item in entries:
		if int(item.id)==id: return item
	return {}

static func distance_xz(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func nearby(at: Vector3) -> Dictionary:
	var best := RADIUS
	var chosen: Dictionary={}
	for item in entries:
		if int(item.id) in activated: continue
		var distance := distance_xz(at,item.at)
		if distance<best:
			best=distance
			chosen=item
	return chosen

static func supplies(kind: String) -> Dictionary:
	if kind=="guarded": return {"food":3,"iron":5,"fuel":2}
	if kind=="cache": return {"food":2,"wood":4,"seed_greens":2}
	return {}

# Search a bounded set of candidates, with independent seeded randomness.
static func find_slot(center: Vector3, player_at: Vector3, salt: int, radii: Array, minimum: float, maximum: float, clear: Callable, reserved: Array) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed=salt
	var start := rng.randf_range(0.0,TAU)
	for radius in radii:
		for i in range(16):
			var angle := start+float(i)*TAU/16.0
			var p := Vector3(center.x+cos(angle)*float(radius),0,center.z+sin(angle)*float(radius))
			var distance := distance_xz(p,player_at)
			if distance<minimum or distance>maximum: continue
			var spaced := true
			for prior in reserved:
				if distance_xz(p,prior)<SEPARATION: spaced=false
			if spaced and bool(clear.call(p)): return p
	return Vector3.INF

func clear_position(world, at: Vector3, guard: bool) -> bool:
	if at.length()<30.0 or not world.resource_site_clear(at,1.2): return false
	if not guard and world.rural_paths.near(Vector2(at.x,at.z),0.4): return false
	# Do not create encounters inside a player-built property or on steep banks.
	for piece in world.build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion() and distance_xz(at,piece.position)<8.0: return false
	for camp in world.survival.camps:
		if is_instance_valid(camp) and distance_xz(at,camp.position)<8.0: return false
	for crate in world.loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion() and distance_xz(at,crate.position)<2.5: return false
	var h: float=world.terrain.height_at(at.x,at.z)
	for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:
		if absf(world.terrain.height_at(at.x+offset.x,at.z+offset.y)-h)>0.35: return false
	return true

func mark_crate(crate: Node3D, id: int) -> void:
	crate.set_meta(META,id)
	for child in crate.get_children():
		if child is Label3D: child.text="ESCONDERIJO"

func spawn_guard(world, at: Vector3, kind: String, id: int, hp: int=0) -> void:
	world.spawn_mob(world.terrain.grounded(at),false,kind)
	var guard=world.mobs.back()
	guard.set_meta(META,id)
	if hp>0:
		guard.hp=clampi(hp,1,int(guard.max_hp))
		if is_instance_valid(guard.hp_bar): guard.hp_bar.scale.x=maxf(0.001,float(guard.hp)/float(guard.max_hp))

func has_cache(world, id: int) -> bool:
	for crate in world.loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion() and int(crate.get_meta(META,-1))==id: return true
	return false

static func restore_slot(preferred: Vector3, center: Vector3, player_at: Vector3, salt: int, clear: Callable) -> Vector3:
	# Reuse the original guard home when it is safe; otherwise search a new nearby slot.
	if preferred.is_finite() and distance_xz(preferred,player_at)>=14.0 and bool(clear.call(preferred)):
		return preferred
	return find_slot(center,player_at,salt,[10.0,13.0,16.0],14.0,INF,clear,[])

func restore_pending(world, player_at: Vector3) -> void:
	# Deferred until the player is at a safe distance; killed guards never respawn.
	for i in range(pending_guards.size()-1,-1,-1):
		var item: Dictionary=pending_guards[i]
		if not has_cache(world,int(item.id)):
			pending_guards.remove_at(i)
			continue
		if world.mobs.size()+world.pending.size()>=MOB_LIMIT: return
		var entry := entry_for(int(item.id))
		if entry.is_empty():
			pending_guards.remove_at(i)
			continue
		var center: Vector3=entry.at
		var clear: Callable=func(p: Vector3) -> bool: return clear_position(world,p,true)
		var at: Vector3=restore_slot(item.at,center,player_at,seed_value ^ int(item.id) ^ (i+127),clear)
		if at==Vector3.INF: continue
		spawn_guard(world,at,str(item.kind),int(item.id),int(item.hp))
		pending_guards.remove_at(i)

func tick(world, dt: float) -> void:
	probe_left-=dt
	if probe_left>0.0: return
	probe_left=PROBE_SECONDS
	if not is_instance_valid(world.player) or world.safe>0.0 or world.gameplay_ui_open(): return
	if is_instance_valid(world.player.car) or world.rules.living("local").is_empty(): return
	var here: Vector3=world.player.position
	restore_pending(world,here)
	if float(world.rules.time)<next_at or world.loot_crates.size()>=LOOT.MAX_CRATES: return
	var entry := nearby(here)
	if entry.is_empty(): return
	var id: int=int(entry.id)
	var center: Vector3=entry.at
	var salt: int=seed_value ^ (id*1091+677)
	var clear_cache: Callable=func(p: Vector3) -> bool: return clear_position(world,p,false)
	var at := find_slot(center,here,salt,[9.0,12.0,15.0],9.0,30.0,clear_cache,[])
	if at==Vector3.INF: return
	var guards: Array[Vector3]=[]
	if str(entry.kind)=="guarded":
		if world.mobs.size()+world.pending.size()+GUARD_COUNT>MOB_LIMIT: return
		var clear_guard: Callable=func(p: Vector3) -> bool: return clear_position(world,p,true)
		var reserved: Array[Vector3]=[at]
		for i in range(GUARD_COUNT):
			var point := find_slot(at,here,salt+i+1,[5.0,7.0,9.0],14.0,32.0,clear_guard,reserved)
			if point==Vector3.INF: return
			guards.append(point)
			reserved.append(point)
	var crate: Node3D=world.spawn_loot_crate(world.terrain.grounded(at),supplies(str(entry.kind)),0.0,true)
	mark_crate(crate,id)
	for i in range(guards.size()):
		var level: int=int(world.rules.players.get("local",{}).get("level",1))
		var kind: String="runner" if i==1 and level>=2 else "common"
		spawn_guard(world,guards[i],kind,id)
	activated.append(id)
	next_at=float(world.rules.time)+COOLDOWN
	world.message("Esconderijo nas proximidades — zumbis na area!" if not guards.is_empty() else "Esconderijo de suprimentos nas proximidades!")

func record(world) -> Dictionary:
	var guards: Array[Dictionary]=pending_guards.duplicate(true)
	for mob in world.mobs:
		if not is_instance_valid(mob) or mob.is_queued_for_deletion() or mob.dead or not mob.has_meta(META): continue
		var id: int=int(mob.get_meta(META))
		if not has_cache(world,id): continue
		var at: Vector3=mob.home
		at.y=0.0
		guards.append({"id":id,"at":at,"kind":str(mob.zombie_kind),"hp":int(mob.hp)})
	return {"activated":activated.duplicate(),"next_at":next_at,"guards":guards}

func restore_state(raw: Variant, now: float) -> void:
	activated.clear()
	pending_guards.clear()
	next_at=now
	if not raw is Dictionary: return
	if raw.get("activated",[]) is Array:
		for id in raw.get("activated",[]):
			if not id is int: continue
			if not entry_for(id).is_empty() and id not in activated: activated.append(id)
	var saved_next: float=float(raw.get("next_at",now))
	if is_finite(saved_next): next_at=clampf(saved_next,now,now+COOLDOWN)
	if not raw.get("guards",[]) is Array: return
	for item in raw.get("guards",[]):
		if not item is Dictionary or pending_guards.size()>=GUARD_COUNT: continue
		var id: int=int(item.get("id",-1))
		if id not in activated or entry_for(id).get("kind","")!="guarded": continue
		var point: Variant=item.get("at",Vector3.INF)
		var kind: String=str(item.get("kind",""))
		var hp: int=int(item.get("hp",0))
		if not point is Vector3 or not point.is_finite() or kind not in ["common","runner"] or hp<=0: continue
		if distance_xz(point,entry_for(id).at)>40.0: continue
		pending_guards.append({"id":id,"at":Vector3(point.x,0,point.z),"kind":kind,"hp":mini(hp,int(ZOMBIES.profile(kind).hp))})
