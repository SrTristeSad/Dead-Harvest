extends RefCounted
## Gameplay visibility, independent of rendering quality and Light3D visibility.
const CYCLE=preload("res://game/day_cycle.gd")
const WEATHER=preload("res://game/weather.gd")
const POWER=preload("res://game/power.gd")
const TORCH=preload("res://game/torch_light.gd")
const NIGHT=preload("res://game/night_lighting.gd")
const NIGHT_FACTOR := {"common":0.45,"runner":0.50,"brute":0.40,"hunter":0.65,"boss":0.75}
const TRACKING_MIN: float=0.75
const CLOSE_RANGE: float=3.0
const LAMP_RADIUS: float=9.0

static func ambient_exposure(elapsed: float,seed_value: int) -> float:
	var day: Dictionary=CYCLE.sample(elapsed)
	var weather: Dictionary=WEATHER.sample(seed_value,elapsed)
	var sunlight: float=smoothstep(0.0,0.8,float(day.sun_energy))
	return sunlight*(1.0-clampf(float(weather.cloud),0.0,1.0)*0.18)

static func personal_exposure(flashlight: bool,driving: bool,elapsed: float) -> float:
	# An active carried beam advertises the survivor's presence. The headlight
	# policy mirrors the existing occupied-vehicle night lights.
	if NIGHT.flashlight_on(flashlight,driving): return 1.0
	if driving and NIGHT.headlights_on(elapsed,true): return 1.0
	return 0.0

static func effective_range(base: float,kind: String,exposure: float,tracking: bool=false) -> float:
	var factor: float=lerpf(float(NIGHT_FACTOR.get(kind,NIGHT_FACTOR.common)),1.0,clampf(exposure,0.0,1.0))
	if tracking: factor=maxf(factor,TRACKING_MIN)
	return minf(base,maxf(CLOSE_RANGE,base*factor))

static func light_strength(distance: float,radius: float) -> float:
	if not is_finite(distance) or radius<=0.0 or distance>=radius: return 0.0
	return 1.0-smoothstep(0.0,radius,maxf(0.0,distance))

static func furniture_exposure(target: Vector3,pieces: Array,space: PhysicsDirectSpaceState3D) -> float:
	if not target.is_finite(): return 0.0
	var exposure: float=0.0
	for item in pieces:
		if not item is Dictionary: continue
		var kind: String=str(item.get("kind",""))
		if kind not in ["lamp","torch","floodlight"]: continue
		var at: Vector3=item.get("at",Vector3.INF)
		if not at.is_finite(): continue
		var radius: float=16.0 if kind=="floodlight" else (LAMP_RADIUS if kind=="lamp" else TORCH.LIGHT_RANGE)
		var origin: Vector3=at+Vector3.UP*(2.08 if kind=="lamp" else 1.20)
		# Only nearby sources can affect the target. Prefer the strongest
		# unobstructed source rather than stacking arbitrarily many lamps.
		var strength: float=light_strength(origin.distance_to(target),radius)
		if strength<=exposure: continue
		if kind!="torch" and not POWER.is_powered(item,pieces): continue
		if kind=="torch" and not TORCH.burning(item): continue
		var node: Variant=item.get("node")
		if not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		if kind=="floodlight":
			var light=node.get_node_or_null("ElectricLight")
			if not is_instance_valid(light) or (-light.global_basis.z).dot(light.global_position.direction_to(target))<cos(deg_to_rad(light.spot_angle)): continue
			origin=light.global_position
		var excluded: Array[RID]=[]
		var body: Variant=item.get("body")
		if is_instance_valid(body) and body is CollisionObject3D: excluded.append(body.get_rid())
		if origin.distance_squared_to(target)>0.0001:
			var ray:=PhysicsRayQueryParameters3D.create(origin,target,1,excluded)
			if not space.intersect_ray(ray).is_empty(): continue
		exposure=strength
		if exposure>=0.999: break
	return exposure
