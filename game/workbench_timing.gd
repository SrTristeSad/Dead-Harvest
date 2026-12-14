extends RefCounted
## A short, bounded presentation interval. The real recipe is executed only
## after completion, by the existing authoritative fabrication transaction.
const MIN_DURATION := 0.85
const MAX_DURATION := 1.65
const RESULT_AT := 0.78

static func duration(cost: Dictionary,quantity: int) -> float:
	return clampf(0.70+0.11*float(cost.size())+0.10*sqrt(float(clampi(quantity,1,100))),MIN_DURATION,MAX_DURATION)

static func smooth(value: float) -> float:
	var t: float=clampf(value,0.0,1.0)
	return t*t*(3.0-2.0*t)

static func convergence(progress: float,index: int,count: int) -> float:
	var delay: float=0.18*float(index)/float(maxi(count-1,1))
	return smooth((progress-delay)/maxf(0.05,RESULT_AT-delay))

# Both the tool motion and the sound use the same contact times.
const CONTACTS := [0.32,0.61]

static func contact_crossed(before: float,after: float) -> bool:
	for contact in CONTACTS:
		if before<float(contact) and after>=float(contact): return true
	return false

static func contact_strength(progress: float) -> float:
	var result: float=0.0
	for contact in CONTACTS:
		result=maxf(result,1.0-clampf(absf(progress-float(contact))/0.12,0.0,1.0))
	return result
