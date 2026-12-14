extends RefCounted
## Non-solid pickup bounds are ray-tested without adding physics blockers.
const CRATE_BOUNDS := AABB(Vector3(-0.40,0,-0.36),Vector3(0.80,0.64,0.72))
const DROP_BOUNDS := AABB(Vector3(-0.45,0,-0.45),Vector3(0.90,0.32,0.90))

static func pickup_bounds(loose: bool) -> AABB:
	return DROP_BOUNDS if loose else CRATE_BOUNDS

static func segment_distance(bounds: AABB, origin: Vector3, direction: Vector3, reach: float) -> float:
	if reach<=0.0 or direction.length_squared()<0.0001: return INF
	if bounds.has_point(origin): return 0.0
	var point: Variant=bounds.intersects_segment(origin,origin+direction.normalized()*reach)
	return INF if point==null else origin.distance_to(point)
