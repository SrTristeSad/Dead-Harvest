extends RefCounted
## Body coordinates are measured from the center of the collision capsule.
const PICK_BODY_DAMAGE := 12
const HEAD_START := 0.75

static func is_head(local_y: float, body_height: float) -> bool:
	if body_height <= 0.0: return false
	var normalized := (local_y + body_height * 0.5) / body_height
	return normalized >= HEAD_START and normalized <= 1.01

static func pick_damage(local_y: float, body_height: float, current_hp: int, boss: bool) -> int:
	if not boss and is_head(local_y,body_height): return maxi(1,current_hp)
	return PICK_BODY_DAMAGE
