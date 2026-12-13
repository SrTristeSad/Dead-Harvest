extends RefCounted
## Fictional torso protection profiles. Stable tier IDs preserve old saves.
const NAMES := ["Sem proteção", "Colete improvisado", "Armadura balística"]
const LIFE := [0,100,220]
const REDUCTION := [0.0,0.25,0.40]
const ICONS := ["armor", "vest_improvised", "vest_ballistic"]
const DESCRIPTIONS := ["Torso sem proteção", "Colete de sobrevivência reforçado", "Colete tático com placas de proteção"]

static func icon(tier: int) -> String:
	return ICONS[clampi(tier,0,2)]

static func condition(tier: int, wear: int) -> String:
	tier=clampi(tier,0,2)
	return "%d/%d" % [maxi(0,int(LIFE[tier])-maxi(0,wear)),LIFE[tier]]

static func description(tier: int) -> String:
	tier=clampi(tier,0,2)
	return "%s | Proteção: %d%%" % [DESCRIPTIONS[tier],roundi(float(REDUCTION[tier])*100.0)]
