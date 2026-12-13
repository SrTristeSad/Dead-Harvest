extends RefCounted
## Cosmetic lighting only; the server does not need Light3D nodes.
const CYCLE = preload("res://game/day_cycle.gd")
const REMOTE_RANGE := 44.0
const REMOTE_LIMIT := 2
const CAR_LIMIT := 2

static func headlights_on(elapsed: float, occupied: bool) -> bool:
	var hour := CYCLE.hour_at(elapsed)
	return occupied and (hour >= 18.0 or hour < 6.0)

static func flashlight_on(enabled: bool, driving: bool) -> bool:
	return enabled and not driving

static func nearby(candidates: Array, origin: Vector3, limit: int) -> Array:
	var sorted: Array = []
	for node in candidates:
		if is_instance_valid(node) and node.global_position.distance_squared_to(origin) <= REMOTE_RANGE * REMOTE_RANGE:
			sorted.append(node)
	sorted.sort_custom(func(a, b): return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin))
	return sorted.slice(0, mini(limit, sorted.size()))

static func spotlight(parent: Node3D, offset: Vector3, reach: float, angle: float, energy: float, tint: Color) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.spot_range = reach
	light.spot_angle = angle
	light.spot_attenuation = 1.0
	light.spot_angle_attenuation = 1.3
	light.light_energy = energy
	light.light_color = tint
	light.shadow_enabled = false
	light.visible = false
	parent.add_child(light)
	light.position = offset
	return light
