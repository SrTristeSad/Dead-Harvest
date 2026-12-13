extends RefCounted
## Balance values for offline survival. Boss remains the legacy special enemy.
const TYPES := {
	"common": {"label":"Comum", "hp":60, "speed":2.4, "damage":9, "barrier":9, "sight":18.0, "memory":4.0, "chase":14.0, "windup":0.32, "recovery":0.9, "stagger":0.18, "xp":12, "color":"69bf63"},
	"runner": {"label":"Corredor", "hp":44, "speed":4.2, "damage":7, "barrier":7, "sight":19.0, "memory":4.0, "chase":14.0, "windup":0.26, "recovery":0.65, "stagger":0.22, "xp":16, "color":"f6cf61"},
	"brute": {"label":"Bruto", "hp":145, "speed":1.65, "damage":17, "barrier":27, "sight":16.0, "memory":5.0, "chase":16.0, "windup":0.65, "recovery":1.2, "stagger":0.08, "xp":30, "color":"e57859"},
	"hunter": {"label":"Perseguidor", "hp":75, "speed":2.8, "damage":11, "barrier":10, "sight":29.0, "memory":8.0, "chase":22.0, "windup":0.40, "recovery":0.85, "stagger":0.16, "xp":22, "color":"b991ed"},
	"boss": {"label":"Chefe", "hp":650, "speed":2.4, "damage":24, "barrier":24, "sight":42.0, "memory":6.0, "chase":24.0, "windup":0.48, "recovery":0.75, "stagger":0.0, "xp":150, "color":"f2a748"}
}

static func profile(kind: String) -> Dictionary:
	return TYPES.get(kind,TYPES.common).duplicate()

## Roll is injected for deterministic tests. Early enemies remain mostly common.
static func choose(level: int, roll: float, raid_slot: int = -1) -> String:
	if raid_slot==1 and level>=2: return "runner"
	if raid_slot==2 and level>=3: return "brute"
	var r: float=clampf(roll,0.0,1.0)
	if level>=4 and r<0.15: return "hunter"
	if level>=3 and r<0.30: return "brute"
	if r<(0.50 if level>=2 else 0.15): return "runner"
	return "common"
