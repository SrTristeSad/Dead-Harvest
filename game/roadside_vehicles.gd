extends RefCounted
## Seeded parking places beside existing roads, not on the driving corridor.
const LIMIT := 3
const OFFSET := 5.5
const SEPARATION := 18.0
const CLEARANCE := 3.0

static func plan(paths, seed_value: int, clear: Callable, limit: int=LIMIT) -> Array[Dictionary]:
	var candidates: Array[Dictionary]=[]
	var seen: Dictionary={}
	for route in paths.routes:
		for i in range(2,route.size()-2):
			var point: Vector2=route[i]
			var direction: Vector2=(route[i+1]-point).normalized()
			if direction==Vector2.ZERO: continue
			# A straight eight-meter segment keeps cars away from sharp bends.
			if route[i-2]!=point-direction*4.0 or route[i+2]!=point+direction*4.0: continue
			var lateral := Vector2(-direction.y,direction.x)
			for side in [-1,1]:
				var p: Vector2=point+lateral*OFFSET*side
				if p.length()<14.0 or paths.near(p,1.5) or seen.has(p): continue
				seen[p]=true
				candidates.append({"point":p,"yaw":atan2(direction.x,direction.y),"road":point})
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ 586203
	# Explicit shuffle: do not consume the world's random stream.
	for i in range(candidates.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp: Dictionary=candidates[i]
		candidates[i]=candidates[j]
		candidates[j]=temp
	var result: Array[Dictionary]=[]
	for candidate in candidates:
		if result.size()>=clampi(limit,0,LIMIT): break
		var p: Vector2=candidate.point
		if not clear.call(p): continue
		var spaced := true
		for previous in result:
			if p.distance_to(previous.point)<SEPARATION: spaced=false
		if not spaced: continue
		candidate.fuel=float(rng.randi_range(10,25))
		candidate.cargo={"food":1} if result.size()%2==0 else {"iron":2}
		result.append(candidate)
	return result
