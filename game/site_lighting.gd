extends RefCounted
## Indoor adaptation from the actual roof and aperture collision. No lights
## are added to abandoned buildings; the same shelter sample informs sight.
const PROBE_INTERVAL: float=0.18
const PROBE_MOVE: float=0.40
const SKY_RAYS: int=8
const BLEND_RATE: float=5.0

static func footprint(id: int,layout: int) -> Rect2:
	if id==4: return Rect2()
	if id in [9,10] and layout>=7: return Rect2(-4.10,-3.80,8.20,7.60)
	if id in [11,12] and layout>=8: return Rect2(-4.28,-3.95,8.56,7.90)
	if id in [0,1,2,3,5,6,7,8]: return Rect2(-2.90,-2.50,5.80,5.00)
	return Rect2()

static func room_at(sites: Array,layout: int,eye: Vector3) -> Dictionary:
	if not eye.is_finite(): return {}
	for site in sites:
		var at: Vector3=site.at
		var local: Vector3=eye-at
		if local.y<0.08 or local.y>2.70: continue
		var rect: Rect2=footprint(int(site.id),layout)
		if rect.has_point(Vector2(local.x,local.z)):
			return {"id":int(site.id),"at":at,"rect":rect}
	return {}

static func exit_distance(rect: Rect2,at: Vector2,direction: Vector2) -> float:
	var distance: float=INF
	if absf(direction.x)>0.0001:
		distance=minf(distance,((rect.end.x if direction.x>0.0 else rect.position.x)-at.x)/direction.x)
	if absf(direction.y)>0.0001:
		distance=minf(distance,((rect.end.y if direction.y>0.0 else rect.position.y)-at.y)/direction.y)
	return maxf(0.0,distance)

static func enclosure(roof: bool,blocked: int) -> float:
	if not roof: return 0.0
	return 0.20+0.80*clampf(float(blocked)/float(SKY_RAYS),0.0,1.0)

static func sample(room: Dictionary,eye: Vector3,space: PhysicsDirectSpaceState3D,excluded: Array[RID]=[]) -> float:
	if room.is_empty() or not eye.is_finite(): return 0.0
	var roof:=PhysicsRayQueryParameters3D.create(eye,eye+Vector3.UP*4.0,1,excluded)
	if space.intersect_ray(roof).is_empty(): return 0.0
	var local: Vector3=eye-Vector3(room.at)
	var rect: Rect2=room.rect
	var blocked: int=0
	for i in range(SKY_RAYS):
		var angle: float=TAU*float(i)/float(SKY_RAYS)
		var direction:=Vector2(cos(angle),sin(angle))
		# Stop just outside the authored wall. Nearby trees and hills do not
		# count as walls; genuine windows and moving door leaves do.
		var length: float=exit_distance(rect,Vector2(local.x,local.z),direction)+0.20
		var endpoint: Vector3=eye+Vector3(direction.x,0.10,direction.y)*length
		var ray:=PhysicsRayQueryParameters3D.create(eye,endpoint,1,excluded)
		if not space.intersect_ray(ray).is_empty(): blocked+=1
	return enclosure(true,blocked)

static func ambient_factor(shelter: float,sun_energy: float) -> float:
	var daylight: float=smoothstep(0.0,0.80,maxf(0.0,sun_energy))
	return lerpf(1.0,lerpf(0.26,0.60,daylight),clampf(shelter,0.0,1.0))

static func sight_factor(shelter: float) -> float:
	return lerpf(1.0,0.35,clampf(shelter,0.0,1.0))

static func blend(previous: float,target: float,dt: float) -> float:
	return lerpf(previous,target,1.0-exp(-BLEND_RATE*maxf(0.0,dt)))

# Reuse the exterior sky and fog exactly. Only camera-local ambient fill is
# reduced. Direct sun, portable lights and furniture lamps remain unchanged.
static func apply(environment: Environment,exterior: Environment,shelter: float,sun_energy: float) -> void:
	environment.background_mode=exterior.background_mode
	environment.sky=exterior.sky
	environment.fog_enabled=exterior.fog_enabled
	environment.fog_density=exterior.fog_density
	environment.fog_light_color=exterior.fog_light_color
	environment.fog_sun_scatter=exterior.fog_sun_scatter
	environment.ambient_light_source=exterior.ambient_light_source
	environment.ambient_light_sky_contribution=exterior.ambient_light_sky_contribution
	environment.ambient_light_color=exterior.ambient_light_color
	environment.ambient_light_energy=exterior.ambient_light_energy*ambient_factor(shelter,sun_energy)
	environment.reflected_light_source=exterior.reflected_light_source
