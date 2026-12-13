extends RefCounted
## Resource placement policy for new worlds. Independent RNG; no scene mutations.
const LEGACY_LAYOUT := 1
const CURRENT_LAYOUT := 2
const EDGE := 114.0
const MINERAL_COUNTS := {"ore":48,"coal":18,"copper":18}
const STARTER_MINERALS := {"ore":4,"coal":2,"copper":1}
const STARTER_NATURAL := {"wood":3,"stone":2}
const STARTER_MIN := 10.0
const STARTER_MAX := 28.0
const MINERAL_SPACING := 4.0
const NATURAL_SPACING := 3.4
const CLUSTER_SPACING := 14.0
const CLUSTER_SIZE := 3
const FAR_MIN := 32.0

static func layout_from_save(record: Dictionary) -> int:
	if record.is_empty(): return CURRENT_LAYOUT
	return clampi(int(record.get("resource_layout",LEGACY_LAYOUT)),LEGACY_LAYOUT,CURRENT_LAYOUT)

static func point2(at: Vector3) -> Vector2:
	return Vector2(at.x,at.z)

static func separated(p: Vector2, occupied: Array, minimum: float) -> bool:
	for old in occupied:
		if p.distance_to(point2(old))<minimum: return false
	return true

static func suitable(p: Vector2, terrain, clear: Callable, clearance: float) -> bool:
	if absf(p.x)>EDGE or absf(p.y)>EDGE: return false
	if not terrain.dry_area(p,clearance): return false
	var height: float=terrain.height_at(p.x,p.y)
	for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:
		if absf(float(terrain.height_at(p.x+offset.x,p.y+offset.y))-height)>0.55: return false
	return bool(clear.call(Vector3(p.x,height,p.y)))

static func polar(rng: RandomNumberGenerator, center: Vector2, min_radius: float, max_radius: float) -> Vector2:
	return center+Vector2.from_angle(rng.randf_range(0.0,TAU))*rng.randf_range(min_radius,max_radius)

# Add a few local sources only if the original natural generation lacks them.
# The caller reruns this same plan before restoring player structures and resource balances.
static func starter_plan(seed_value: int, terrain, existing: Array, clear: Callable) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ 680911
	var occupied: Array[Vector3]=[]
	var counts := {"wood":0,"stone":0}
	for item in existing:
		var at: Vector3=item.at
		if point2(at).length()>STARTER_MAX+NATURAL_SPACING: continue
		occupied.append(at)
		var kind: String=str(item.kind)
		if counts.has(kind) and point2(at).length()>=STARTER_MIN and point2(at).length()<=STARTER_MAX:
			counts[kind]+=1
	var result: Array[Dictionary]=[]
	for kind in STARTER_NATURAL:
		for attempt in range(120):
			if counts[kind]>=STARTER_NATURAL[kind]: break
			var p: Vector2=polar(rng,Vector2.ZERO,STARTER_MIN,STARTER_MAX)
			if not separated(p,occupied,NATURAL_SPACING) or not suitable(p,terrain,clear,1.5): continue
			var at: Vector3=terrain.grounded(Vector3(p.x,0,p.y))
			var shape: Dictionary={"height":rng.randf_range(3.4,4.9),"pine":rng.randf()<0.5} if kind=="wood" else {"scale":rng.randf_range(0.8,1.1)}
			result.append({"kind":kind,"at":at,"shape":shape})
			occupied.append(at)
			counts[kind]+=1
	return result

static func append_mineral(kind: String,p: Vector2,terrain,clear: Callable,occupied: Array[Vector3],result: Array[Dictionary]) -> bool:
	if not separated(p,occupied,MINERAL_SPACING) or not suitable(p,terrain,clear,1.6): return false
	var at: Vector3=terrain.grounded(Vector3(p.x,0,p.y))
	occupied.append(at)
	result.append({"kind":kind,"at":at})
	return true

static func ordered_lots(lots: Array, kind: String, rng: RandomNumberGenerator) -> Array:
	var preferred: Array=[]
	var fallback: Array=[]
	for lot in lots:
		var biome: String=str(lot.kind)
		var favored: bool=(biome in ["forest","grove"]) if kind=="coal" else (biome in ["grove","meadow"])
		if favored: preferred.append(lot)
		else: fallback.append(lot)
	for group in [preferred,fallback]:
		for i in range(group.size()-1,0,-1):
			var j: int=rng.randi_range(0,i)
			var tmp: Dictionary=group[i]
			group[i]=group[j]
			group[j]=tmp
	return preferred+fallback

static func mineral_plan(seed_value: int,lots: Array,terrain,clear: Callable) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ 681739
	var result: Array[Dictionary]=[]
	var occupied: Array[Vector3]=[]
	var centers: Array[Vector3]=[]
	var counts := {"ore":0,"coal":0,"copper":0}
	# Early exploration: a small number of dispersed deposits within walking distance.
	for kind in MINERAL_COUNTS:
		for attempt in range(120):
			if counts[kind]>=STARTER_MINERALS[kind]: break
			var p: Vector2=polar(rng,Vector2.ZERO,19.0,36.0)
			if append_mineral(kind,p,terrain,clear,occupied,result): counts[kind]+=1
	# Veins share a biome but remain physically separated and avoid paths/structures.
	# All types use the same occupied list, preventing overlapping deposits.
	for kind in MINERAL_COUNTS:
		var ordered: Array=ordered_lots(lots,str(kind),rng)
		for lot in ordered:
			if counts[kind]>=MINERAL_COUNTS[kind]: break
			var rect: Rect2=lot.rect
			for attempt in range(20):
				var center := Vector2(rng.randf_range(rect.position.x+4.0,rect.end.x-4.0),rng.randf_range(rect.position.y+4.0,rect.end.y-4.0))
				if center.length()<FAR_MIN or not separated(center,centers,CLUSTER_SPACING): continue
				if not append_mineral(kind,center,terrain,clear,occupied,result): continue
				counts[kind]+=1
				centers.append(Vector3(center.x,0,center.y))
				var placed: int=1
				for member in range(24):
					if placed>=CLUSTER_SIZE or counts[kind]>=MINERAL_COUNTS[kind]: break
					var p: Vector2=polar(rng,center,4.4,8.5)
					if not rect.has_point(p) or p.length()<FAR_MIN: continue
					if append_mineral(kind,p,terrain,clear,occupied,result):
						placed+=1
						counts[kind]+=1
				break
		# Crowded terrain can leave a vein incomplete. Fill the missing quota
		# with individually spaced deposits, never an unsafe fallback position.
		for attempt in range(600):
			if counts[kind]>=MINERAL_COUNTS[kind]: break
			var p := Vector2(rng.randf_range(-EDGE,EDGE),rng.randf_range(-EDGE,EDGE))
			if p.length()<FAR_MIN: continue
			if append_mineral(kind,p,terrain,clear,occupied,result): counts[kind]+=1
	return result
