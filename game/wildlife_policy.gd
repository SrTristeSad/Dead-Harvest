extends RefCounted
## Pure wildlife behaviour policy; scene and combat integration are separate.
enum Intent { IDLE, FLEE, ATTACK, FOLLOW_MOTHER }

const SPECIES := {
	"deer": {"predator": false, "defensive": false},
	"wolf": {"predator": true, "defensive": false},
	"fox": {"predator": false, "defensive": false},
	"cow": {"predator": false, "defensive": true},
	"bull": {"predator": false, "defensive": true},
	"horse": {"predator": false, "defensive": false},
	"donkey": {"predator": false, "defensive": true},
	"alpaca": {"predator": false, "defensive": false},
	"dog": {"predator": false, "defensive": true}
}

static func decide(species: String, infected: bool, threat_near: bool, attacked: bool, calf_threatened: bool = false, juvenile: bool = false, mother_near: bool = false) -> int:
	if not SPECIES.has(species):
		return Intent.IDLE
	if infected:
		return Intent.ATTACK if threat_near or attacked else Intent.IDLE
	if juvenile:
		if threat_near or attacked:
			return Intent.FLEE
		return Intent.FOLLOW_MOTHER if mother_near else Intent.IDLE
	if species == "cow":
		if calf_threatened:
			return Intent.ATTACK
		return Intent.FLEE if attacked or threat_near else Intent.IDLE
	var spec: Dictionary = SPECIES[species]
	if bool(spec["predator"]) and threat_near:
		return Intent.ATTACK
	if species == "bull" and threat_near:
		return Intent.ATTACK
	if attacked:
		return Intent.ATTACK if bool(spec["defensive"]) or bool(spec["predator"]) else Intent.FLEE
	return Intent.FLEE if threat_near else Intent.IDLE

static func loot_is_edible(infected: bool) -> bool:
	return not infected
