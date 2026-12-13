extends RefCounted
## Timestamped authoritative poses. No extrapolation through obstacles.
const MAX_SAMPLES := 12
var samples: Array[Dictionary] = []

func push(time: float, pos: Vector3, yaw: float, spin: float = 0.0, steer: float = 0.0, epoch: int = 0, snap_distance: float = 5.0) -> bool:
	# Return true when the caller should snap instead of blending a teleport.
	if not samples.is_empty():
		var last: Dictionary = samples.back()
		if time <= float(last.time): return false
		if epoch != int(last.epoch) or pos.distance_to(last.pos) > snap_distance:
			samples.clear()
	var reset := samples.is_empty()
	samples.append({"time":time,"pos":pos,"yaw":yaw,"spin":spin,"steer":steer,"epoch":epoch})
	while samples.size() > MAX_SAMPLES: samples.pop_front()
	return reset

func latest() -> Dictionary:
	return {} if samples.is_empty() else samples.back()

func sample(time: float) -> Dictionary:
	if samples.is_empty(): return {}
	while samples.size() > 2 and float(samples[1].time) <= time: samples.pop_front()
	if samples.size() == 1 or time <= float(samples[0].time): return samples[0]
	var a: Dictionary = samples[0]
	var b: Dictionary = samples[1]
	if time >= float(b.time): return b
	var f := clampf((time-float(a.time))/maxf(0.00001,float(b.time)-float(a.time)),0.0,1.0)
	var start: Vector3 = a.pos
	return {"pos":start.lerp(b.pos,f),"yaw":lerp_angle(a.yaw,b.yaw,f),"spin":lerp_angle(a.spin,b.spin,f),"steer":lerpf(a.steer,b.steer,f)}
