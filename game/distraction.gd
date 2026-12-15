extends RefCounted
## Temporary, non-damaging survival distraction. Never serialized.
const CARRY=preload("res://game/carry_slots.gd")
const MAX_ACTIVE: int=8
const COOLDOWN: float=0.7
const FLIGHT_LIMIT: float=2.8
const SPEED: float=12.0
const LIFT: float=3.5
const GRAVITY:=Vector3(0,-18.0,0)
const NOISE_RADIUS: float=12.0

static func selected_key(own: Dictionary) -> String:
	if CARRY.selected_stack_kind(own)!="stone": return ""
	return str(own.carry_slots[int(own.carry_selected)])

static func consume(own: Dictionary,key: String) -> bool:
	if key.is_empty() or selected_key(own)!=key: return false
	var stack: Dictionary=CARRY.stack(own,key)
	# Deduct from the selected physical stack, not an unrelated later stack.
	stack.count=int(stack.count)-1
	own.stone=int(own.stone)-1
	CARRY.sync(own)
	return true

static func launch(origin: Vector3,forward: Vector3,excluded: RID) -> Dictionary:
	if not origin.is_finite() or not forward.is_finite() or forward.length_squared()<0.00001: return {}
	return {"at":origin,"velocity":forward.normalized()*SPEED+Vector3.UP*LIFT,"age":0.0,"exclude":excluded}

# Swept collision at each physics step prevents a stone from passing through
# thin walls or doors. Characters may stop the stone, but are never damaged.
static func step(flight: Dictionary,space: PhysicsDirectSpaceState3D,dt: float) -> Dictionary:
	var elapsed: float=clampf(dt,0.0,FLIGHT_LIMIT-float(flight.age))
	if elapsed<=0.0: return {"done":float(flight.age)>=FLIGHT_LIMIT,"hit":false}
	var start: Vector3=flight.at
	var velocity: Vector3=flight.velocity
	var finish: Vector3=start+velocity*elapsed+GRAVITY*elapsed*elapsed*0.5
	var query:=PhysicsRayQueryParameters3D.create(start,finish,15,[flight.exclude])
	query.hit_from_inside=true
	var contact: Dictionary=space.intersect_ray(query)
	flight.age=float(flight.age)+elapsed
	if not contact.is_empty():
		flight.at=contact.position
		return {"done":true,"hit":true,"point":Vector3(contact.position)+Vector3(contact.normal)*0.12}
	flight.at=finish
	flight.velocity=velocity+GRAVITY*elapsed
	return {"done":float(flight.age)>=FLIGHT_LIMIT,"hit":false}
