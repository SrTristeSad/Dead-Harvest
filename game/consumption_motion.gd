extends RefCounted
## A cosmetic sequence only. No food, health or inventory mutations.
const DURATION := 0.85
const REST := Vector3(0.28,-0.34,-0.60)
const MOUTH := Vector3(0.09,-0.18,-0.28)
const MOUTH_ROTATION := Vector3(0.36,0.06,-0.38)

static func smooth_weight(value: float) -> float:
	var t := clampf(value,0.0,1.0)
	return t*t*(3.0-2.0*t)

static func sample(elapsed: float) -> Dictionary:
	var p := clampf(elapsed/DURATION,0.0,1.0)
	var weight := smooth_weight(p/0.32)*smooth_weight((1.0-p)/0.32)
	var nibble := sin((p-0.32)/0.36*TAU*2.0)*0.012 if p>0.32 and p<0.68 else 0.0
	return {"position":REST.lerp(MOUTH,weight)+Vector3(0,nibble,0),"rotation":MOUTH_ROTATION*weight}
