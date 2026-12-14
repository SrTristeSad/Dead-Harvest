extends RefCounted
## Species relations for offline wildlife. No neutral animal is a prey by default.
enum Relation { NEUTRAL, THREAT, PREY }
const INCUBATION_SECONDS := 35.0
const HUNT_REST_SECONDS := 90.0
const SCAN_SECONDS := 0.35
const CALF_DEFENSE_RADIUS := 5.0

static func wolf_prey(kind: String, young: bool) -> bool:
	return kind in ["deer","alpaca"] or (kind in ["cow","bull"] and young)

static func relation(kind: String, sick: bool, young: bool, other_kind: String, other_sick: bool, other_young: bool, resting: bool=false) -> int:
	if sick:
		return Relation.NEUTRAL if other_sick else Relation.PREY
	if other_sick: return Relation.THREAT
	if other_kind=="wolf" and not other_young and wolf_prey(kind,young):
		return Relation.THREAT
	if kind=="wolf" and not young and not resting and wolf_prey(other_kind,other_young):
		return Relation.PREY
	return Relation.NEUTRAL

static func bite_incubation(current: float, already_infected: bool, infectious: bool) -> float:
	if already_infected or not infectious: return current
	return current if current>0.0 else INCUBATION_SECONDS
