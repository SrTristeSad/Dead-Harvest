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

# Medical props stay below eye level; do not use the eating pose.
static func medical_sample(progress: float,kind: String="bandage") -> Dictionary:
	var p: float=clampf(progress,0.0,1.0)
	var weight: float=smooth_weight(p/0.22)*smooth_weight((1.0-p)/0.22)
	var action: float=smooth_weight((p-0.22)/0.12)*smooth_weight((0.78-p)/0.12)
	if kind=="medkit":
		var reach: float=sin(p*TAU*2.0)*action
		return {"position":REST.lerp(Vector3(0.02,-0.32,-0.48),weight),"rotation":Vector3(0.35,0.08,-0.10)*weight,"left_offset":Vector3(0.05*reach,0.07*absf(reach),-0.04*action)}
	var wrap: float=(p-0.22)*TAU*4.0
	return {"position":REST.lerp(Vector3(0.01,-0.29,-0.42),weight)+Vector3(0.035*sin(wrap)*action,0.012*cos(wrap)*action,0),"rotation":Vector3(0.12,0.22*sin(wrap)*action,-0.25)*weight,"left_offset":Vector3(0.035*cos(wrap),0.04*sin(wrap),-0.025)*action}
