extends RefCounted
## Resource placement policy for new worlds. Independent RNG; no scene mutations.
const LEGACY_LAYOUT := 1
const CURRENT_LAYOUT := 2
const EDGE := 114.0
const STARTER_NATURAL := {"wood":3,"stone":2}
const STARTER_MIN := 10.0
const STARTER_MAX := 28.0
const NATURAL_SPACING := 3.4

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
